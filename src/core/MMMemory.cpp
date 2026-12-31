//
//  MMMemory.cpp - Sparse 64-bit big-endian paged virtual memory for TAOCP MMIX.
//

#include "MMTypes.h"
#include "MMMemory.h"
MMMemory::MMMemory()
    : m_pageCount(0),
      m_maxPages(kDefaultMaxPages),
      m_pageLimitHit(false),
      m_lastWriteAddr(0),
      m_lastWriteLen(0),
      m_undoFn(nullptr),
      m_undoUd(nullptr),
      m_watchCount(0),
      m_watchHit(false),
      m_watchHitAddr(0)
{
    std::memset(m_buckets, 0, sizeof(m_buckets));
    m_cacheBase[0] = ~0ULL;
    m_cacheBase[1] = ~0ULL;
    m_cachePage[0] = nullptr;
    m_cachePage[1] = nullptr;
}

MMMemory::~MMMemory()
{
    Clear();
}

void MMMemory::Clear()
{
    m_cacheBase[0] = ~0ULL;
    m_cacheBase[1] = ~0ULL;
    m_cachePage[0] = nullptr;
    m_cachePage[1] = nullptr;
    for (uint32_t i = 0; i < kHashBuckets; ++i)
    {
        PageNode* cur = m_buckets[i];
        while (cur)
        {
            PageNode* next = cur->next;
            delete cur;
            cur = next;
        }
        m_buckets[i] = nullptr;
    }
    m_pageCount = 0;
    m_pageLimitHit = false;
    m_lastWriteAddr = 0;
    m_lastWriteLen = 0;
    m_watchHit = false;
    m_watchHitAddr = 0;
}

void MMMemory::SetMaxPages(uint32_t maxPages)
{
    if (maxPages < 16U) maxPages = 16U;
    if (maxPages > 65536U) maxPages = 65536U;
    m_maxPages = maxPages;
}

uint32_t MMMemory::_Hash(uint64_t pageBase)
{
    uint64_t x = pageBase >> kPageShift;
    x ^= x >> 33;
    x *= 0xFF51AFD7ED558CCDULL;
    x ^= x >> 33;
    return (uint32_t)(x & (kHashBuckets - 1U));
}

const MMMemory::PageNode* MMMemory::_FindPage(uint64_t pageBase) const
{
    if (m_cacheBase[0] == pageBase) return m_cachePage[0];
    if (m_cacheBase[1] == pageBase) return m_cachePage[1];
    uint32_t b = _Hash(pageBase);
    PageNode* cur = m_buckets[b];
    while (cur)
    {
        if (cur->pageBase == pageBase)
        {
            m_cacheBase[1] = m_cacheBase[0];
            m_cachePage[1] = m_cachePage[0];
            m_cacheBase[0] = pageBase;
            m_cachePage[0] = cur;
            return cur;
        }
        cur = cur->next;
    }
    return nullptr;
}

MMMemory::PageNode* MMMemory::_FindOrAllocPage(uint64_t pageBase)
{
    if (m_cacheBase[0] == pageBase) return m_cachePage[0];
    if (m_cacheBase[1] == pageBase) return m_cachePage[1];
    uint32_t b = _Hash(pageBase);
    PageNode* cur = m_buckets[b];
    while (cur)
    {
        if (cur->pageBase == pageBase)
        {
            m_cacheBase[1] = m_cacheBase[0];
            m_cachePage[1] = m_cachePage[0];
            m_cacheBase[0] = pageBase;
            m_cachePage[0] = cur;
            return cur;
        }
        cur = cur->next;
    }
    if (m_pageCount >= m_maxPages)
    {
        m_pageLimitHit = true;
        return nullptr;
    }
    PageNode* node = ::new (std::nothrow) PageNode();
    if (!node)
    {
        m_pageLimitHit = true;
        return nullptr;
    }
    node->pageBase = pageBase;
    std::memset(node->data, 0, kPageSize);
    node->next = m_buckets[b];
    m_buckets[b] = node;
    ++m_pageCount;
    m_cacheBase[1] = m_cacheBase[0];
    m_cachePage[1] = m_cachePage[0];
    m_cacheBase[0] = pageBase;
    m_cachePage[0] = node;
    return node;
}

void MMMemory::ClearWatchpoints()
{
    m_watchCount = 0;
    m_watchHit = false;
    m_watchHitAddr = 0ULL;
}

bool MMMemory::AddWatchpoint(uint64_t addr, uint32_t len)
{
    if (len == 0U) len = 1U;
    if (len > 64U) len = 64U;
    for (int32_t i = 0; i < m_watchCount; ++i)
    {
        if (m_watches[i].addr == addr)
        {
            m_watches[i].len = len;
            return true;
        }
    }
    if (m_watchCount >= kMaxWatchpoints) return false;
    m_watches[m_watchCount].addr = addr;
    m_watches[m_watchCount].len = len;
    ++m_watchCount;
    return true;
}

bool MMMemory::RemoveWatchpoint(uint64_t addr)
{
    for (int32_t i = 0; i < m_watchCount; ++i)
    {
        if (m_watches[i].addr == addr)
        {
            for (int32_t j = i; j + 1 < m_watchCount; ++j)
            {
                m_watches[j] = m_watches[j + 1];
            }
            --m_watchCount;
            return true;
        }
    }
    return false;
}

void MMMemory::_CheckWatchWrite(uint64_t addr, uint64_t len)
{
    if (m_watchCount <= 0 || len == 0ULL) return;
    uint64_t aEnd = (addr <= ~0ULL - len) ? (addr + len) : ~0ULL;
    for (int32_t i = 0; i < m_watchCount; ++i)
    {
        uint64_t wStart = m_watches[i].addr;
        uint64_t wLen = (uint64_t)m_watches[i].len;
        uint64_t wEnd = (wStart <= ~0ULL - wLen) ? (wStart + wLen) : ~0ULL;
        if (addr < wEnd && aEnd > wStart)
        {
            m_watchHit = true;
            m_watchHitAddr = wStart;
            return;
        }
    }
}

uint8_t MMMemory::ReadByte(uint64_t addr) const
{
    uint64_t pageBase = addr & ~kPageMask;
    const PageNode* p = _FindPage(pageBase);
    if (!p) return 0;
    return p->data[addr & kPageMask];
}

uint16_t MMMemory::ReadWyde(uint64_t addr) const
{
    uint64_t aligned = addr & ~1ULL;
    uint64_t pageBase = aligned & ~kPageMask;
    const PageNode* p = _FindPage(pageBase);
    if (!p) return 0;
    uint32_t off = (uint32_t)(aligned & kPageMask);
    return (uint16_t)(((uint16_t)p->data[off] << 8) | (uint16_t)p->data[off + 1U]);
}

uint32_t MMMemory::ReadTetra(uint64_t addr) const
{
    uint64_t aligned = addr & ~3ULL;
    uint64_t pageBase = aligned & ~kPageMask;
    const PageNode* p = _FindPage(pageBase);
    if (!p) return 0;
    uint32_t off = (uint32_t)(aligned & kPageMask);
    return ((uint32_t)p->data[off] << 24) | ((uint32_t)p->data[off + 1U] << 16) | ((uint32_t)p->data[off + 2U] << 8) |
           (uint32_t)p->data[off + 3U];
}

uint64_t MMMemory::ReadOcta(uint64_t addr) const
{
    uint64_t aligned = addr & ~7ULL;
    uint64_t pageBase = aligned & ~kPageMask;
    const PageNode* p = _FindPage(pageBase);
    if (!p) return 0;
    uint32_t off = (uint32_t)(aligned & kPageMask);
    uint64_t hi = ((uint64_t)p->data[off] << 24) | ((uint64_t)p->data[off + 1U] << 16) |
                 ((uint64_t)p->data[off + 2U] << 8) | (uint64_t)p->data[off + 3U];
    uint64_t lo = ((uint64_t)p->data[off + 4U] << 24) | ((uint64_t)p->data[off + 5U] << 16) |
                 ((uint64_t)p->data[off + 6U] << 8) | (uint64_t)p->data[off + 7U];
    return (hi << 32) | lo;
}

bool MMMemory::WriteByte(uint64_t addr, uint8_t val)
{
    uint64_t pageBase = addr & ~kPageMask;
    PageNode* p = _FindOrAllocPage(pageBase);
    if (!p) return false;
    uint32_t off = (uint32_t)(addr & kPageMask);
    if (m_undoFn) m_undoFn(addr, p->data[off], m_undoUd);
    p->data[off] = val;
    m_lastWriteAddr = addr;
    m_lastWriteLen = 1U;
    if (m_watchCount > 0) _CheckWatchWrite(addr, 1ULL);
    return true;
}

bool MMMemory::WriteWyde(uint64_t addr, uint16_t val)
{
    uint64_t aligned = addr & ~1ULL;
    uint64_t pageBase = aligned & ~kPageMask;
    PageNode* p = _FindOrAllocPage(pageBase);
    if (!p) return false;
    uint32_t off = (uint32_t)(aligned & kPageMask);
    if (m_undoFn)
    {
        m_undoFn(aligned, p->data[off], m_undoUd);
        m_undoFn(aligned + 1ULL, p->data[off + 1U], m_undoUd);
    }
    p->data[off] = (uint8_t)((val >> 8) & 0xFFU);
    p->data[off + 1U] = (uint8_t)(val & 0xFFU);
    m_lastWriteAddr = aligned;
    m_lastWriteLen = 2U;
    if (m_watchCount > 0) _CheckWatchWrite(aligned, 2ULL);
    return true;
}

bool MMMemory::WriteTetra(uint64_t addr, uint32_t val)
{
    uint64_t aligned = addr & ~3ULL;
    uint64_t pageBase = aligned & ~kPageMask;
    PageNode* p = _FindOrAllocPage(pageBase);
    if (!p) return false;
    uint32_t off = (uint32_t)(aligned & kPageMask);
    if (m_undoFn)
    {
        for (uint32_t i = 0; i < 4U; ++i)
            m_undoFn(aligned + (uint64_t)i, p->data[off + i], m_undoUd);
    }
    p->data[off] = (uint8_t)((val >> 24) & 0xFFU);
    p->data[off + 1U] = (uint8_t)((val >> 16) & 0xFFU);
    p->data[off + 2U] = (uint8_t)((val >> 8) & 0xFFU);
    p->data[off + 3U] = (uint8_t)(val & 0xFFU);
    m_lastWriteAddr = aligned;
    m_lastWriteLen = 4U;
    if (m_watchCount > 0) _CheckWatchWrite(aligned, 4ULL);
    return true;
}

bool MMMemory::WriteOcta(uint64_t addr, uint64_t val)
{
    uint64_t aligned = addr & ~7ULL;
    uint64_t pageBase = aligned & ~kPageMask;
    PageNode* p = _FindOrAllocPage(pageBase);
    if (!p) return false;
    uint32_t off = (uint32_t)(aligned & kPageMask);
    if (m_undoFn)
    {
        for (uint32_t i = 0; i < 8U; ++i)
            m_undoFn(aligned + (uint64_t)i, p->data[off + i], m_undoUd);
    }
    for (uint32_t i = 0; i < 8U; ++i)
    {
        p->data[off + i] = (uint8_t)((val >> (56U - i * 8U)) & 0xFFU);
    }
    m_lastWriteAddr = aligned;
    m_lastWriteLen = 8U;
    if (m_watchCount > 0) _CheckWatchWrite(aligned, 8ULL);
    return true;
}

bool MMMemory::WriteBytes(uint64_t addr, const uint8_t* src, size_t len)
{
    if (!src || len == 0) return true;
    size_t done = 0;
    while (done < len)
    {
        uint64_t cur = addr + (uint64_t)done;
        uint64_t pageBase = cur & ~kPageMask;
        uint32_t off = (uint32_t)(cur & kPageMask);
        size_t chunk = (size_t)(kPageSize - off);
        if (chunk > len - done) chunk = len - done;
        PageNode* p = _FindOrAllocPage(pageBase);
        if (!p) return false;
        if (m_undoFn)
        {
            for (size_t k = 0; k < chunk; ++k)
                m_undoFn(cur + (uint64_t)k, p->data[off + k], m_undoUd);
        }
        std::memcpy(p->data + off, src + done, chunk);
        done += chunk;
    }
    m_lastWriteAddr = addr;
    m_lastWriteLen = (len > 0xFFFFFFFFU) ? 0xFFFFFFFFU : (uint32_t)len;
    if (m_watchCount > 0) _CheckWatchWrite(addr, (uint64_t)len);
    return true;
}

void MMMemory::ReadBytes(uint64_t addr, uint8_t* dst, size_t len) const
{
    if (!dst || len == 0) return;
    size_t done = 0;
    while (done < len)
    {
        uint64_t cur = addr + (uint64_t)done;
        uint64_t pageBase = cur & ~kPageMask;
        uint32_t off = (uint32_t)(cur & kPageMask);
        size_t chunk = (size_t)(kPageSize - off);
        if (chunk > len - done) chunk = len - done;
        const PageNode* p = _FindPage(pageBase);
        if (p)
            std::memcpy(dst + done, p->data + off, chunk);
        else
            std::memset(dst + done, 0, chunk);
        done += chunk;
    }
}

void MMMemory::ClearLastWrite()
{
    m_lastWriteAddr = 0;
    m_lastWriteLen = 0;
}

void MMMemory::SetUndoHook(MMMemUndoFn fn, void* ud)
{
    m_undoFn = fn;
    m_undoUd = ud;
}

bool MMMemory::IsPageAllocated(uint64_t addr) const
{
    return _FindPage(addr & ~kPageMask) != nullptr;
}

MMString MMMemory::ExportDumpJson(uint64_t baseAddr, uint32_t len) const
{
    if (len == 0) len = 256U;
    if (len > 2048U) len = 2048U;
    uint64_t alignedBase = baseAddr & ~15ULL;

    char hexBuf[24];
    std::snprintf(hexBuf, sizeof(hexBuf), "%016llx", (unsigned long long)alignedBase);

    MMString j("{\"base\":\"");
    j.Append(hexBuf);
    j.Append("\",\"len\":");
    j.Append(MMJson::Num((int32_t)len));
    j.Append(",\"pages\":");
    j.Append(MMJson::Num((int32_t)m_pageCount));
    j.Append(",\"lastWriteAddr\":\"");
    std::snprintf(hexBuf, sizeof(hexBuf), "%016llx", (unsigned long long)m_lastWriteAddr);
    j.Append(hexBuf);
    j.Append("\",\"lastWriteLen\":");
    j.Append(MMJson::Num((int32_t)m_lastWriteLen));
    j.Append(",\"rows\":[");

    uint32_t rows = (len + 15U) / 16U;
    for (uint32_t r = 0; r < rows; ++r)
    {
        uint64_t rowAddr = alignedBase + (uint64_t)r * 16ULL;
        if (r > 0) j.Append(",");
        std::snprintf(hexBuf, sizeof(hexBuf), "%016llx", (unsigned long long)rowAddr);
        j.Append("{\"addr\":\"");
        j.Append(hexBuf);
        j.Append("\",\"bytes\":\"");
        uint8_t rowBytes[16];
        ReadBytes(rowAddr, rowBytes, 16);
        char bHex[3];
        for (uint32_t c = 0; c < 16U; ++c)
        {
            std::snprintf(bHex, sizeof(bHex), "%02x", (unsigned)rowBytes[c]);
            j.Append(bHex);
        }
        j.Append("\",\"ascii\":\"");
        char asc[17];
        for (uint32_t c = 0; c < 16U; ++c)
        {
            uint8_t ch = rowBytes[c];
            asc[c] = (ch >= 32 && ch < 127) ? (char)ch : '.';
        }
        asc[16] = 0;
        j.Append(MMJson::Esc(asc));
        j.Append("\"}");
    }
    j.Append("]}");
    return j;
}
