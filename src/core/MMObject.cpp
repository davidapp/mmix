//
//  MMObject.cpp - Standard Donald E. Knuth MMIX Object (.mmo) binary reader & writer.
//

#include "MMTypes.h"
#include "MMObject.h"
#include "MMMemory.h"
#include "MMOpcodes.h"

namespace
{

enum MmoLopCode : uint8_t
{
    LOP_QUOTE = 0x00,
    LOP_LOC = 0x01,
    LOP_SKIP = 0x02,
    LOP_FIXO = 0x03,
    LOP_FIXR = 0x04,
    LOP_FIXRX = 0x05,
    LOP_FILE = 0x06,
    LOP_LINE = 0x07,
    LOP_SPEC = 0x08,
    LOP_PRE = 0x09,
    LOP_POST = 0x0A,
    LOP_STAB = 0x0B,
    LOP_END = 0x0C
};

struct TetraWriter
{
    uint32_t* data;
    int32_t count;
    int32_t cap;
    bool oom;

    TetraWriter() : data(nullptr), count(0), cap(0), oom(false) {}
    ~TetraWriter()
    {
        delete[] data;
    }

    bool Push(uint32_t t)
    {
        if (oom) return false;
        if (count >= cap)
        {
            if (cap >= 1048576)
            {
                oom = true;
                return false;
            }
            int32_t nextCap = (cap == 0) ? 256 : (cap * 2);
            uint32_t* next = ::new (std::nothrow) uint32_t[(size_t)nextCap];
            if (!next)
            {
                oom = true;
                return false;
            }
            if (count > 0) std::memcpy(next, data, (size_t)count * sizeof(uint32_t));
            delete[] data;
            data = next;
            cap = nextCap;
        }
        data[count++] = t;
        return true;
    }

    bool PushLop(MmoLopCode op, uint8_t y, uint8_t z)
    {
        return Push(((uint32_t)MMObject::kMmoLop << 24) | ((uint32_t)op << 16) | ((uint32_t)y << 8) | (uint32_t)z);
    }

    bool PushDataTetra(uint32_t t)
    {
        if (((t >> 24) & 0xFFU) == MMObject::kMmoLop)
        {
            if (!PushLop(LOP_QUOTE, 0, 1)) return false;
        }
        return Push(t);
    }

    bool PushLoc(uint64_t addr)
    {
        uint32_t hi = (uint32_t)(addr >> 32);
        uint32_t lo = (uint32_t)(addr & 0xFFFFFFFFULL);
        if ((hi & 0x00FFFFFFU) == 0)
        {
            uint8_t segByte = (uint8_t)((hi >> 24) & 0xFFU);
            return PushLop(LOP_LOC, 1, segByte) && Push(lo);
        }
        return PushLop(LOP_LOC, 2, 0) && Push(hi) && Push(lo);
    }
};

static uint32_t _ReadBE32(const uint8_t* p)
{
    return ((uint32_t)p[0] << 24) | ((uint32_t)p[1] << 16) | ((uint32_t)p[2] << 8) | (uint32_t)p[3];
}

static void _WriteBE32(uint8_t* p, uint32_t v)
{
    p[0] = (uint8_t)((v >> 24) & 0xFFU);
    p[1] = (uint8_t)((v >> 16) & 0xFFU);
    p[2] = (uint8_t)((v >> 8) & 0xFFU);
    p[3] = (uint8_t)(v & 0xFFU);
}

// =========================================================================
//  Knuth mmix-mmo.w Ternary Search Trie (lop_stab / lop_end) Codec
// =========================================================================
struct StabNode
{
    uint16_t ch;
    int32_t left;
    int32_t mid;
    int32_t right;
    bool hasSym;
    bool isReg;
    uint64_t value;
    uint32_t serial;
};

struct StabTrieBuilder
{
    static const int32_t kMaxNodes = 65536;
    static const int32_t kMaxDepth = 128;

    StabNode* nodes;
    int32_t count;
    int32_t cap;
    int32_t root;
    bool oom;

    StabTrieBuilder() : nodes(nullptr), count(0), cap(0), root(-1), oom(false) {}
    ~StabTrieBuilder()
    {
        delete[] nodes;
    }

    int32_t AllocNode(uint16_t ch)
    {
        if (oom || count >= kMaxNodes)
        {
            oom = true;
            return -1;
        }
        if (count >= cap)
        {
            int32_t nextCap = (cap == 0) ? 256 : (cap * 2);
            if (nextCap > kMaxNodes) nextCap = kMaxNodes;
            StabNode* next = ::new (std::nothrow) StabNode[(size_t)nextCap];
            if (!next)
            {
                oom = true;
                return -1;
            }
            if (count > 0) std::memcpy(next, nodes, (size_t)count * sizeof(StabNode));
            delete[] nodes;
            nodes = next;
            cap = nextCap;
        }
        int32_t idx = count++;
        nodes[idx].ch = ch;
        nodes[idx].left = -1;
        nodes[idx].mid = -1;
        nodes[idx].right = -1;
        nodes[idx].hasSym = false;
        nodes[idx].isReg = false;
        nodes[idx].value = 0ULL;
        nodes[idx].serial = 0U;
        return idx;
    }

    bool Insert(const char* name, uint64_t val, bool isReg, uint32_t serial)
    {
        if (!name || !name[0] || oom) return false;
        size_t len = std::strlen(name);
        if (len == 0 || len >= (size_t)kMaxDepth) return false;

        int32_t* cur = &root;
        size_t pos = 0;
        int32_t steps = 0;
        while (pos < len)
        {
            if (++steps > 4096) return false;
            uint16_t c = (uint16_t)(uint8_t)name[pos];
            if (*cur < 0)
            {
                int32_t n = AllocNode(c);
                if (n < 0) return false;
                *cur = n;
            }
            StabNode& node = nodes[*cur];
            if (c < node.ch)
            {
                cur = &node.left;
            }
            else if (c > node.ch)
            {
                cur = &node.right;
            }
            else
            {
                ++pos;
                if (pos == len)
                {
                    node.hasSym = true;
                    node.isReg = isReg;
                    node.value = val;
                    node.serial = serial;
                    return true;
                }
                cur = &node.mid;
            }
        }
        return false;
    }
};

struct StabByteWriter
{
    static const int32_t kMaxBytes = 262140;  // <= 65535 tetras (lop_end YZ limit)
    uint8_t* data;
    int32_t count;
    int32_t cap;
    bool oom;

    StabByteWriter() : data(nullptr), count(0), cap(0), oom(false) {}
    ~StabByteWriter()
    {
        delete[] data;
    }

    bool Push(uint8_t b)
    {
        if (oom || count >= kMaxBytes)
        {
            oom = true;
            return false;
        }
        if (count >= cap)
        {
            int32_t nextCap = (cap == 0) ? 512 : (cap * 2);
            if (nextCap > kMaxBytes) nextCap = kMaxBytes;
            uint8_t* next = ::new (std::nothrow) uint8_t[(size_t)nextCap];
            if (!next)
            {
                oom = true;
                return false;
            }
            if (count > 0) std::memcpy(next, data, (size_t)count);
            delete[] data;
            data = next;
            cap = nextCap;
        }
        data[count++] = b;
        return true;
    }

    bool PushSerial(uint32_t serial)
    {
        // Knuth mmix-mmo.w base-128 big-endian varint with 0x80 terminator on final byte
        uint8_t tmp[6];
        int32_t n = 0;
        uint32_t s = serial;
        do
        {
            tmp[n++] = (uint8_t)(s & 0x7FU);
            s >>= 7;
        } while (s != 0 && n < 6);
        for (int32_t i = n - 1; i >= 0; --i)
        {
            uint8_t b = tmp[i];
            if (i == 0) b |= 0x80U;
            if (!Push(b)) return false;
        }
        return true;
    }
};

static bool _EncodeStabNode(const StabTrieBuilder& trie, int32_t idx, StabByteWriter& out, int32_t depth)
{
    if (idx < 0) return true;
    if (depth >= StabTrieBuilder::kMaxDepth) return false;
    const StabNode& n = trie.nodes[idx];

    uint8_t m = 0U;
    if (n.left >= 0) m |= 0x40U;
    if (n.mid >= 0) m |= 0x20U;
    if (n.right >= 0) m |= 0x10U;
    if (n.ch > 0xFFU) m |= 0x80U;

    uint8_t valCode = 0U;
    int32_t valBytes = 0;
    uint64_t encVal = n.value;
    if (n.hasSym)
    {
        if (n.isReg && n.value <= 255ULL)
        {
            valCode = 15U;
            valBytes = 1;
        }
        else if (n.value >= MM_DATA_SEGMENT && (n.value - MM_DATA_SEGMENT) < (1ULL << 48))
        {
            encVal = n.value - MM_DATA_SEGMENT;
            valBytes = 1;
            uint64_t tmp = encVal >> 8;
            while (tmp != 0ULL && valBytes < 6)
            {
                ++valBytes;
                tmp >>= 8;
            }
            valCode = (uint8_t)(8 + valBytes);  // 9..14 => Data_Segment + (valCode - 8) bytes
        }
        else
        {
            valBytes = 1;
            uint64_t tmp = encVal >> 8;
            while (tmp != 0ULL && valBytes < 8)
            {
                ++valBytes;
                tmp >>= 8;
            }
            valCode = (uint8_t)valBytes;  // 1..8
        }
        m |= (valCode & 0x0FU);
    }

    if (!out.Push(m)) return false;
    if (n.left >= 0)
    {
        if (!_EncodeStabNode(trie, n.left, out, depth + 1)) return false;
    }
    if ((m & 0x2FU) != 0U)
    {
        if (m & 0x80U)
        {
            if (!out.Push((uint8_t)((n.ch >> 8) & 0xFFU))) return false;
        }
        if (!out.Push((uint8_t)(n.ch & 0xFFU))) return false;
        if (valCode != 0U)
        {
            for (int32_t b = valBytes - 1; b >= 0; --b)
            {
                if (!out.Push((uint8_t)((encVal >> (b * 8)) & 0xFFU))) return false;
            }
            if (!out.PushSerial(n.serial)) return false;
        }
        if (n.mid >= 0)
        {
            if (!_EncodeStabNode(trie, n.mid, out, depth + 1)) return false;
        }
    }
    if (n.right >= 0)
    {
        if (!_EncodeStabNode(trie, n.right, out, depth + 1)) return false;
    }
    return true;
}

struct StabDecoder
{
    static const int32_t kMaxDepth = 128;
    static const int32_t kMaxSymbols = 8192;

    const uint8_t* buf;
    size_t len;
    size_t pos;
    char nameBuf[256];
    int32_t nameLen;
    int32_t symCount;
    MMAsmResult* outRes;

    bool ReadByte(uint8_t& b)
    {
        if (pos >= len) return false;
        b = buf[pos++];
        return true;
    }

    bool DecodeNode(int32_t depth)
    {
        if (depth >= kMaxDepth || symCount >= kMaxSymbols) return false;
        uint8_t m = 0U;
        if (!ReadByte(m)) return false;

        if (m & 0x40U)
        {
            if (!DecodeNode(depth + 1)) return false;
        }

        if ((m & 0x2FU) != 0U)
        {
            uint16_t ch = 0U;
            if (m & 0x80U)
            {
                uint8_t hi = 0U, lo = 0U;
                if (!ReadByte(hi) || !ReadByte(lo)) return false;
                ch = (uint16_t)(((uint16_t)hi << 8) | (uint16_t)lo);
            }
            else
            {
                uint8_t lo = 0U;
                if (!ReadByte(lo)) return false;
                ch = (uint16_t)lo;
            }
            if (nameLen + 2 >= (int32_t)sizeof(nameBuf)) return false;
            nameBuf[nameLen++] = (ch <= 0x7FU && ch >= 0x20U) ? (char)ch : '?';

            uint8_t j = (uint8_t)(m & 0x0FU);
            if (j != 0U)
            {
                bool isReg = false;
                bool isUndef = false;
                uint64_t val = 0ULL;
                if (j == 15U)
                {
                    uint8_t reg = 0U;
                    if (!ReadByte(reg)) return false;
                    isReg = true;
                    val = (uint64_t)reg;
                }
                else if (j >= 9U && j <= 14U)
                {
                    int32_t nBytes = (int32_t)(j - 8U);
                    uint64_t off = 0ULL;
                    for (int32_t i = 0; i < nBytes; ++i)
                    {
                        uint8_t vb = 0U;
                        if (!ReadByte(vb)) return false;
                        off = (off << 8) | (uint64_t)vb;
                    }
                    val = MM_DATA_SEGMENT + off;
                }
                else
                {
                    int32_t nBytes = (int32_t)j;
                    for (int32_t i = 0; i < nBytes; ++i)
                    {
                        uint8_t vb = 0U;
                        if (!ReadByte(vb)) return false;
                        val = (val << 8) | (uint64_t)vb;
                    }
                    if (j == 2U && val == 0ULL) isUndef = true;
                }

                // Read base-128 serial number terminated by byte with bit 7 set
                int32_t serBytes = 0;
                while (true)
                {
                    uint8_t sb = 0U;
                    if (!ReadByte(sb) || ++serBytes > 8) return false;
                    if (sb & 0x80U) break;
                }

                if (!isUndef && nameLen > 0)
                {
                    nameBuf[nameLen] = '\0';
                    MMString fullName;
                    if (nameBuf[0] == ':')
                    {
                        fullName = nameBuf;
                    }
                    else
                    {
                        fullName = ":";
                        fullName.Append(nameBuf);
                    }
                    if (outRes)
                    {
                        outRes->AddSymbol(fullName.GetStr(), val, isReg, false, 0);
                    }
                    ++symCount;
                }
            }

            if (m & 0x20U)
            {
                if (!DecodeNode(depth + 1)) return false;
            }
            --nameLen;
        }

        if (m & 0x10U)
        {
            if (!DecodeNode(depth + 1)) return false;
        }
        return true;
    }
};

}  // namespace

bool MMObject::IsMmoBinary(const uint8_t* data, size_t len)
{
    if (!data || len < 12 || (len & 3U) != 0) return false;
    return data[0] == kMmoLop && data[1] == (uint8_t)LOP_PRE && data[2] == 0x01U;
}

bool MMObject::WriteMmo(const MMAsmResult& asmRes, MMBuffer& outBuf)
{
    if (!asmRes.ok) return false;

    TetraWriter w;
    // 1. Preamble: version 1, 1 timestamp tetra
    if (!w.PushLop(LOP_PRE, 1, 1) || !w.Push(0U)) return false;

    // 2. Source filename #0 ("program.mms" padded to 3 tetras = 12 bytes)
    if (!w.PushLop(LOP_FILE, 0, 3)) return false;
    w.Push(0x70726F67U);  // "prog"
    w.Push(0x72616D2EU);  // "ram."
    w.Push(0x6D6D7300U);  // "mms\0"

    // 3. Emit all segments aligned to 4-byte tetras with lop_line debug records
    int32_t lastLine = -1;
    for (int32_t s = 0; s < asmRes.SegmentCount(); ++s)
    {
        const MMAsmSegment* seg = asmRes.SegmentAt(s);
        if (!seg || seg->bytes.GetSize() == 0) continue;

        uint64_t startAddr = seg->addr & ~3ULL;
        uint64_t endAddr = (seg->addr + (uint64_t)seg->bytes.GetSize() + 3ULL) & ~3ULL;
        size_t totalBytes = (size_t)(endAddr - startAddr);
        if (totalBytes > 16 * 1024 * 1024) return false;

        MMBuffer padded((uint32_t)totalBytes);
        if (padded.GetSize() != totalBytes) return false;
        std::memset(padded.GetBuf(), 0, totalBytes);
        size_t leadOff = (size_t)(seg->addr - startAddr);
        std::memcpy(padded.GetBuf() + leadOff, seg->bytes.GetBuf(), seg->bytes.GetSize());

        if (!w.PushLoc(startAddr)) return false;
        for (size_t off = 0; off < totalBytes; off += 4)
        {
            uint64_t curAddr = startAddr + (uint64_t)off;
            int32_t ln = asmRes.LineForAddr(curAddr);
            if (ln > 0 && ln <= 65535 && ln != lastLine)
            {
                if (!w.PushLop(LOP_LINE, (uint8_t)((ln >> 8) & 0xFF), (uint8_t)(ln & 0xFF))) return false;
                lastLine = ln;
            }
            uint32_t t = _ReadBE32(padded.GetBuf() + off);
            if (!w.PushDataTetra(t)) return false;
        }
    }

    // 4. Postamble: rG global threshold + (256 - rG) initial global register octabytes ($rG..$255)
    uint8_t rG = asmRes.globalThreshold;
    if (rG < 32) rG = 32;
    uint64_t globals[256];
    std::memset(globals, 0, sizeof(globals));
    for (int32_t g = 0; g < asmRes.GregCount(); ++g)
    {
        const MMAsmGregInit* gi = asmRes.GregAt(g);
        if (gi) globals[gi->regNum] = gi->value;
    }
    globals[255] = asmRes.entryPoint;  // Knuth .mmo convention: $255 holds Main entry address!

    if (!w.PushLop(LOP_POST, 0, rG)) return false;
    for (int32_t k = (int32_t)rG; k <= 255; ++k)
    {
        if (!w.Push((uint32_t)(globals[k] >> 32)) || !w.Push((uint32_t)(globals[k] & 0xFFFFFFFFULL))) return false;
    }

    // 5. Knuth mmix-mmo.w Ternary Search Trie Symbol Table (lop_stab .. lop_end)
    StabTrieBuilder trie;
    uint32_t serial = 1U;
    bool hasMainSym = false;
    for (int32_t i = 0; i < asmRes.SymbolCount(); ++i)
    {
        const MMAsmSymbol* sym = asmRes.SymbolAt(i);
        if (!sym || sym->isPredefined || sym->name.IsEmpty()) continue;
        MMString canon;
        if (sym->name.GetStr()[0] == ':')
        {
            canon = sym->name;
        }
        else
        {
            canon = ":";
            canon.Append(sym->name);
        }
        if (std::strcmp(canon.GetStr(), ":Main") == 0) hasMainSym = true;
        trie.Insert(canon.GetStr(), sym->value, sym->isReg, serial++);
    }
    if (!hasMainSym)
    {
        trie.Insert(":Main", asmRes.entryPoint, false, serial++);
    }

    StabByteWriter stabBytes;
    bool stabOk = (!trie.oom && trie.root >= 0 && _EncodeStabNode(trie, trie.root, stabBytes, 0) && !stabBytes.oom);
    if (!w.PushLop(LOP_STAB, 0, 0)) return false;
    uint32_t stabTetras = 0U;
    if (stabOk && stabBytes.count > 0)
    {
        while ((stabBytes.count & 3) != 0)
        {
            if (!stabBytes.Push(0U))
            {
                stabOk = false;
                break;
            }
        }
        if (stabOk)
        {
            stabTetras = (uint32_t)(stabBytes.count / 4);
            if (stabTetras <= 65535U)
            {
                for (uint32_t ti = 0; ti < stabTetras; ++ti)
                {
                    uint32_t tv = _ReadBE32(stabBytes.data + (size_t)ti * 4U);
                    if (!w.Push(tv)) return false;
                }
            }
            else
            {
                stabTetras = 0U;
            }
        }
    }
    if (!w.PushLop(LOP_END, (uint8_t)((stabTetras >> 8) & 0xFFU), (uint8_t)(stabTetras & 0xFFU))) return false;
    if (w.oom) return false;

    size_t byteLen = (size_t)w.count * 4U;
    MMBuffer out((uint32_t)byteLen);
    if (out.GetSize() != byteLen) return false;
    for (int32_t i = 0; i < w.count; ++i)
    {
        _WriteBE32(out.GetBuf() + (size_t)i * 4U, w.data[i]);
    }
    outBuf = out;
    return true;
}

bool MMObject::LoadMmo(const uint8_t* data, size_t len, MMAsmResult& outResult)
{
    outResult.Clear();
    if (!IsMmoBinary(data, len))
    {
        outResult.AddError(1, "Invalid .mmo header (expected lop_pre v1 and 4-byte multiple length)");
        return false;
    }

    size_t nTetras = len / 4U;
    size_t idx = 0;

    // Validate preamble
    uint32_t pre = _ReadBE32(data);
    uint8_t preZ = (uint8_t)(pre & 0xFFU);
    idx = 1U + (size_t)preZ;
    if (idx > nTetras)
    {
        outResult.AddError(1, "Truncated .mmo preamble");
        return false;
    }

    // Temporary memory image so fixups (lop_fixo/fixr/fixrx) work cleanly!
    MMMemory img;
    struct RecTetra
    {
        uint64_t addr;
        int32_t line;
    };
    RecTetra* recs = nullptr;
    int32_t recCount = 0;
    int32_t recCap = 0;

    uint64_t curLoc = 0ULL;
    int32_t curLine = 0;
    bool sawPost = false;
    bool inSpec = false;

    auto _EmitWord = [&](uint64_t addr, uint32_t val, int32_t ln) -> bool
    {
        if (!img.WriteTetra(addr, val)) return false;
        if (recCount >= recCap)
        {
            if (recCap >= 262144) return false;
            int32_t nc = (recCap == 0) ? 256 : (recCap * 2);
            RecTetra* nr = ::new (std::nothrow) RecTetra[(size_t)nc];
            if (!nr) return false;
            if (recCount > 0) std::memcpy(nr, recs, (size_t)recCount * sizeof(RecTetra));
            delete[] recs;
            recs = nr;
            recCap = nc;
        }
        recs[recCount].addr = addr & ~3ULL;
        recs[recCount].line = ln;
        ++recCount;
        return true;
    };

    while (idx < nTetras)
    {
        uint32_t t = _ReadBE32(data + idx * 4U);
        ++idx;
        uint8_t b0 = (uint8_t)((t >> 24) & 0xFFU);
        if (b0 != kMmoLop)
        {
            if (!inSpec)
            {
                curLoc &= ~3ULL;
                if (!_EmitWord(curLoc, t, curLine))
                {
                    delete[] recs;
                    outResult.AddError(1, "Memory limit exceeded loading .mmo");
                    return false;
                }
                curLoc += 4ULL;
            }
            continue;
        }

        uint8_t op = (uint8_t)((t >> 16) & 0xFFU);
        uint8_t y = (uint8_t)((t >> 8) & 0xFFU);
        uint8_t z = (uint8_t)(t & 0xFFU);
        uint16_t yz = (uint16_t)(t & 0xFFFFU);

        if (op == LOP_QUOTE)
        {
            if (y != 0 || z != 1 || idx >= nTetras)
            {
                delete[] recs;
                outResult.AddError(1, "Malformed lop_quote in .mmo");
                return false;
            }
            uint32_t lit = _ReadBE32(data + idx * 4U);
            ++idx;
            if (!inSpec)
            {
                curLoc &= ~3ULL;
                if (!_EmitWord(curLoc, lit, curLine))
                {
                    delete[] recs;
                    outResult.AddError(1, "Memory limit exceeded loading .mmo");
                    return false;
                }
                curLoc += 4ULL;
            }
            continue;
        }

        inSpec = false;

        if (op == LOP_LOC)
        {
            if (y == 1)
            {
                if (idx >= nTetras)
                {
                    delete[] recs;
                    outResult.AddError(1, "Truncated lop_loc");
                    return false;
                }
                uint32_t lo = _ReadBE32(data + idx * 4U);
                ++idx;
                curLoc = ((uint64_t)z << 56) | (uint64_t)lo;
            }
            else if (y == 2)
            {
                if (idx + 1U >= nTetras)
                {
                    delete[] recs;
                    outResult.AddError(1, "Truncated lop_loc (64-bit)");
                    return false;
                }
                uint32_t hi = _ReadBE32(data + idx * 4U);
                uint32_t lo = _ReadBE32(data + (idx + 1U) * 4U);
                idx += 2U;
                curLoc = ((uint64_t)hi << 32) | (uint64_t)lo;
            }
            else
            {
                delete[] recs;
                outResult.AddError(1, "Invalid lop_loc Y count in .mmo");
                return false;
            }
        }
        else if (op == LOP_SKIP)
        {
            curLoc += (uint64_t)yz;
        }
        else if (op == LOP_FIXO)
        {
            uint64_t target = 0ULL;
            if (y == 1)
            {
                if (idx >= nTetras)
                {
                    delete[] recs;
                    outResult.AddError(1, "Truncated lop_fixo");
                    return false;
                }
                target = ((uint64_t)z << 56) | (uint64_t)_ReadBE32(data + idx * 4U);
                ++idx;
            }
            else if (y == 2)
            {
                if (idx + 1U >= nTetras)
                {
                    delete[] recs;
                    outResult.AddError(1, "Truncated lop_fixo");
                    return false;
                }
                uint32_t hi = _ReadBE32(data + idx * 4U);
                uint32_t lo = _ReadBE32(data + (idx + 1U) * 4U);
                idx += 2U;
                target = ((uint64_t)hi << 32) | (uint64_t)lo;
            }
            else
            {
                delete[] recs;
                outResult.AddError(1, "Invalid lop_fixo Y count");
                return false;
            }
            img.WriteOcta(target, curLoc);
        }
        else if (op == LOP_FIXR)
        {
            uint64_t patchAddr = curLoc - (uint64_t)yz * 4ULL;
            uint32_t orig = img.ReadTetra(patchAddr);
            img.WriteTetra(patchAddr, (orig & 0xFFFF0000U) | (uint32_t)yz);
        }
        else if (op == LOP_FIXRX)
        {
            if ((y != 16 && y != 24) || idx >= nTetras)
            {
                delete[] recs;
                outResult.AddError(1, "Malformed lop_fixrx in .mmo");
                return false;
            }
            uint32_t delta = _ReadBE32(data + idx * 4U);
            ++idx;
            if (delta & 0xFF000000U)
            {
                // Backward relative fixup
                uint32_t back = delta & 0x00FFFFFFU;
                uint64_t patchAddr = curLoc - (uint64_t)back * 4ULL;
                uint32_t orig = img.ReadTetra(patchAddr);
                if (y == 16)
                    img.WriteTetra(patchAddr, ((orig | 0x01000000U) & 0xFFFF0000U) | ((65536U - back) & 0xFFFFU));
                else
                    img.WriteTetra(patchAddr, ((orig | 0x01000000U) & 0xFF000000U) | (((1U << 24) - back) & 0xFFFFFFU));
            }
            else
            {
                uint64_t patchAddr = curLoc - (uint64_t)delta * 4ULL;
                uint32_t orig = img.ReadTetra(patchAddr);
                if (y == 16)
                    img.WriteTetra(patchAddr, (orig & 0xFFFF0000U) | (delta & 0xFFFFU));
                else
                    img.WriteTetra(patchAddr, (orig & 0xFF000000U) | (delta & 0xFFFFFFU));
            }
        }
        else if (op == LOP_FILE)
        {
            if (idx + (size_t)z > nTetras)
            {
                delete[] recs;
                outResult.AddError(1, "Truncated lop_file in .mmo");
                return false;
            }
            idx += (size_t)z;
        }
        else if (op == LOP_LINE)
        {
            curLine = (int32_t)yz;
        }
        else if (op == LOP_SPEC)
        {
            inSpec = true;
        }
        else if (op == LOP_POST)
        {
            if (y != 0 || z < 32)
            {
                delete[] recs;
                outResult.AddError(1, "Invalid lop_post (rG must be 32..255)");
                return false;
            }
            size_t nGlobals = (size_t)(256U - (uint32_t)z);
            if (idx + nGlobals * 2U > nTetras)
            {
                delete[] recs;
                outResult.AddError(1, "Truncated lop_post globals table in .mmo");
                return false;
            }
            outResult.globalThreshold = z;
            for (size_t g = 0; g < nGlobals; ++g)
            {
                uint32_t hi = _ReadBE32(data + (idx + g * 2U) * 4U);
                uint32_t lo = _ReadBE32(data + (idx + g * 2U + 1U) * 4U);
                uint64_t val = ((uint64_t)hi << 32) | (uint64_t)lo;
                uint8_t regNum = (uint8_t)((size_t)z + g);
                if (regNum == 255)
                {
                    outResult.entryPoint = val;
                }
                else
                {
                    outResult.AddGreg(regNum, val, 0);
                }
            }
            idx += nGlobals * 2U;
            sawPost = true;
            break;  // Remaining tetras are lop_stab / lop_end
        }
        else if (op == LOP_STAB || op == LOP_END)
        {
            break;
        }
        else
        {
            delete[] recs;
            outResult.AddError(1, "Unknown lop code in .mmo");
            return false;
        }
    }

    if (!sawPost)
    {
        delete[] recs;
        outResult.AddError(1, "Missing lop_post postamble in .mmo");
        return false;
    }

    // Emit finalized memory tetras (with fixups applied!) into MMAsmResult segments & disassembly
    for (int32_t i = 0; i < recCount; ++i)
    {
        uint64_t a = recs[i].addr;
        uint32_t finalT = img.ReadTetra(a);
        uint8_t b[4];
        _WriteBE32(b, finalT);
        if (!outResult.EmitBytes(a, b, 4))
        {
            delete[] recs;
            outResult.AddError(1, "Failed to materialize .mmo segment");
            return false;
        }
        if (a < MM_DATA_SEGMENT)
        {
            MMString dis = MMOpcodes::Disassemble(a, finalT);
            outResult.AddInstr(a, finalT, recs[i].line, dis.GetStr());
        }
    }
    delete[] recs;

    // Decode Knuth lop_stab ternary search trie symbol table if present before lop_end
    if (idx < nTetras)
    {
        uint32_t stabHdr = _ReadBE32(data + idx * 4U);
        if (stabHdr == (((uint32_t)kMmoLop << 24) | ((uint32_t)LOP_STAB << 16)))
        {
            ++idx;
            uint32_t endT = _ReadBE32(data + (nTetras - 1U) * 4U);
            uint8_t endB0 = (uint8_t)((endT >> 24) & 0xFFU);
            uint8_t endOp = (uint8_t)((endT >> 16) & 0xFFU);
            size_t stabTetras = 0U;
            if (endB0 == kMmoLop && endOp == LOP_END)
            {
                uint16_t yz = (uint16_t)(endT & 0xFFFFU);
                size_t avail = (nTetras - 1U >= idx) ? (nTetras - 1U - idx) : 0U;
                stabTetras = ((size_t)yz <= avail) ? (size_t)yz : avail;
            }
            if (stabTetras > 0U)
            {
                StabDecoder dec;
                dec.buf = data + idx * 4U;
                dec.len = stabTetras * 4U;
                dec.pos = 0U;
                dec.nameLen = 0;
                dec.symCount = 0;
                dec.outRes = &outResult;
                (void)dec.DecodeNode(0);
            }
        }
    }

    if (!outResult.FindSymbol(":Main", nullptr, nullptr))
    {
        outResult.AddSymbol(":Main", outResult.entryPoint, false, false, 1);
    }
    outResult.ok = true;
    return true;
}
