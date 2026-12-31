#pragma once
#include "MMTypes.h"
//
//  MMMemory.h - Sparse 64-bit big-endian paged virtual memory for TAOCP MMIX.
//
//  Features:
//    - Full 64-bit byte-addressable virtual space across Text/Data/Pool/Stack segments
//    - Big-endian Byte / Wyde (M2) / Tetra (M4) / Octa (M8) with TAOCP natural alignment
//    - Bounded 4KB page pool (DoS / OOM safe via ::new (std::nothrow))
//    - Recent write tracking for live debugger memory highlight
//

static const uint64_t MM_TEXT_SEGMENT = 0x0000000000000000ULL;
static const uint64_t MM_DATA_SEGMENT = 0x2000000000000000ULL;
static const uint64_t MM_POOL_SEGMENT = 0x4000000000000000ULL;
static const uint64_t MM_STACK_SEGMENT = 0x6000000000000000ULL;

typedef void (*MMMemUndoFn)(uint64_t addr, uint8_t oldVal, void* ud);

class MMMemory
{
public:
    static const uint32_t kPageShift = 12;
    static const uint32_t kPageSize = 1U << kPageShift;  // 4096 bytes
    static const uint64_t kPageMask = (uint64_t)(kPageSize - 1U);
    static const uint32_t kHashBuckets = 1024;
    static const uint32_t kDefaultMaxPages = 4096;  // 16 MiB cap

    struct PageNode
    {
        uint64_t pageBase;
        uint8_t data[kPageSize];
        PageNode* next;
    };

    MMMemory();
    ~MMMemory();

    void Clear();
    void SetMaxPages(uint32_t maxPages);
    uint32_t GetPageCount() const
    {
        return m_pageCount;
    }
    uint32_t GetMaxPages() const
    {
        return m_maxPages;
    }
    bool HadOverflow() const
    {
        return m_pageLimitHit;
    }

    // Raw reads (missing pages read as 0)
    uint8_t ReadByte(uint64_t addr) const;
    uint16_t ReadWyde(uint64_t addr) const;   // M2[addr & ~1] big-endian
    uint32_t ReadTetra(uint64_t addr) const;  // M4[addr & ~3] big-endian
    uint64_t ReadOcta(uint64_t addr) const;   // M8[addr & ~7] big-endian

    // Writes (allocate sparse 4KB page on demand; return false if page cap / OOM hit)
    bool WriteByte(uint64_t addr, uint8_t val);
    bool WriteWyde(uint64_t addr, uint16_t val);   // M2[addr & ~1] big-endian
    bool WriteTetra(uint64_t addr, uint32_t val);  // M4[addr & ~3] big-endian
    bool WriteOcta(uint64_t addr, uint64_t val);   // M8[addr & ~7] big-endian

    // Bulk helpers for TRAP I/O & assembler
    bool WriteBytes(uint64_t addr, const uint8_t* src, size_t len);
    void ReadBytes(uint64_t addr, uint8_t* dst, size_t len) const;

    // Recent write tracking for debugger highlighting
    void ClearLastWrite();
    void SetUndoHook(MMMemUndoFn fn, void* ud);
    bool HasLastWrite() const
    {
        return m_lastWriteLen > 0;
    }
    uint64_t LastWriteAddr() const
    {
        return m_lastWriteAddr;
    }
    uint32_t LastWriteLen() const
    {
        return m_lastWriteLen;
    }

    // Check if any page exists near address (useful for segment listing)
    bool IsPageAllocated(uint64_t addr) const;

    // Memory watchpoints (break on write overlapping [addr, addr + len))
    static const int32_t kMaxWatchpoints = 16;
    struct Watchpoint
    {
        uint64_t addr;
        uint32_t len;
    };

    void ClearWatchpoints();
    bool AddWatchpoint(uint64_t addr, uint32_t len = 8U);
    bool RemoveWatchpoint(uint64_t addr);
    int32_t GetWatchpointCount() const
    {
        return m_watchCount;
    }
    const Watchpoint* GetWatchpoint(int32_t idx) const
    {
        return (idx >= 0 && idx < m_watchCount) ? &m_watches[idx] : nullptr;
    }
    void ClearWatchHit()
    {
        m_watchHit = false;
        m_watchHitAddr = 0ULL;
    }
    bool WatchHit() const
    {
        return m_watchHit;
    }
    uint64_t WatchHitAddr() const
    {
        return m_watchHitAddr;
    }

    // Export hex dump JSON for [baseAddr, baseAddr + len)
    MMString ExportDumpJson(uint64_t baseAddr, uint32_t len) const;

private:
    MM_DISALLOW_COPY_AND_ASSIGN(MMMemory);

    static uint32_t _Hash(uint64_t pageBase);
    const PageNode* _FindPage(uint64_t pageBase) const;
    PageNode* _FindOrAllocPage(uint64_t pageBase);
    void _CheckWatchWrite(uint64_t addr, uint64_t len);

    PageNode* m_buckets[kHashBuckets];
    mutable uint64_t m_cacheBase[2];
    mutable PageNode* m_cachePage[2];
    uint32_t m_pageCount;
    uint32_t m_maxPages;
    bool m_pageLimitHit;

    uint64_t m_lastWriteAddr;
    uint32_t m_lastWriteLen;
    MMMemUndoFn m_undoFn;
    void* m_undoUd;
    Watchpoint m_watches[kMaxWatchpoints];
    int32_t m_watchCount;
    bool m_watchHit;
    uint64_t m_watchHitAddr;
};
