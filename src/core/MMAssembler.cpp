//
//  MMAssembler.cpp - Complete two-pass TAOCP MMIXAL Assembler implementation.
//

#include "MMTypes.h"
#include "MMAssembler.h"
#include "MMArith.h"
#include "MMOpcodes.h"
namespace
{
static const int32_t kMaxErrors = 256;
static const int32_t kMaxSymbols = 8192;
static const int32_t kMaxInstrs = 32768;
static const int32_t kMaxSegs = 4096;
static const int32_t kMaxLines = 32768;
static const int32_t kMaxLocalDef = 4096;

template <typename T>
static bool _GrowArray(T** arr, int32_t* cap, int32_t count, int32_t maxLimit)
{
    if (count < *cap) return true;
    if (*cap >= maxLimit) return false;
    int32_t newCap = (*cap == 0) ? 32 : (*cap * 2);
    if (newCap > maxLimit) newCap = maxLimit;
    T* next = ::new (std::nothrow) T[(size_t)newCap];
    if (!next) return false;
    for (int32_t i = 0; i < count; ++i)
    {
        next[i] = (*arr)[i];
    }
    delete[] *arr;
    *arr = next;
    *cap = newCap;
    return true;
}

static bool _SymLookupCb(uint64_t addr, MMString* outName, void* ud)
{
    const MMAsmResult* res = (const MMAsmResult*)ud;
    if (!res) return false;
    return res->FindSymbolByAddr(addr, outName);
}

}  // namespace

MMAsmResult::MMAsmResult()
    : ok(false),
      entryPoint(0x100ULL),
      globalThreshold(255),
      m_errors(nullptr),
      m_errCount(0),
      m_errCap(0),
      m_symbols(nullptr),
      m_symCount(0),
      m_symCap(0),
      m_instrs(nullptr),
      m_instrCount(0),
      m_instrCap(0),
      m_gregs(nullptr),
      m_gregCount(0),
      m_gregCap(0),
      m_segs(nullptr),
      m_segCount(0),
      m_segCap(0)
{
}

MMAsmResult::~MMAsmResult()
{
    Clear();
}

void MMAsmResult::Clear()
{
    ok = false;
    entryPoint = 0x100ULL;
    globalThreshold = 255;

    delete[] m_errors;
    m_errors = nullptr;
    m_errCount = 0;
    m_errCap = 0;
    delete[] m_symbols;
    m_symbols = nullptr;
    m_symCount = 0;
    m_symCap = 0;
    delete[] m_instrs;
    m_instrs = nullptr;
    m_instrCount = 0;
    m_instrCap = 0;
    delete[] m_gregs;
    m_gregs = nullptr;
    m_gregCount = 0;
    m_gregCap = 0;
    delete[] m_segs;
    m_segs = nullptr;
    m_segCount = 0;
    m_segCap = 0;
}

bool MMAsmResult::AddError(int32_t line, const char* msg)
{
    if (!_GrowArray(&m_errors, &m_errCap, m_errCount, kMaxErrors)) return false;
    m_errors[m_errCount].line = line;
    m_errors[m_errCount].message = msg ? msg : "Assembly error";
    ++m_errCount;
    return true;
}

bool MMAsmResult::AddSymbol(const char* name, uint64_t val, bool isReg, bool isPredefined, int32_t defLine)
{
    if (!name || name[0] == 0) return false;
    for (int32_t i = 0; i < m_symCount; ++i)
    {
        if (std::strcmp(m_symbols[i].name.GetStr(), name) == 0)
        {
            m_symbols[i].value = val;
            m_symbols[i].isReg = isReg;
            m_symbols[i].isPredefined = isPredefined;
            m_symbols[i].defLine = defLine;
            return true;
        }
    }
    if (!_GrowArray(&m_symbols, &m_symCap, m_symCount, kMaxSymbols)) return false;
    m_symbols[m_symCount].name = name;
    m_symbols[m_symCount].value = val;
    m_symbols[m_symCount].isReg = isReg;
    m_symbols[m_symCount].isPredefined = isPredefined;
    m_symbols[m_symCount].defLine = defLine;
    ++m_symCount;
    return true;
}

bool MMAsmResult::AddInstr(uint64_t addr, uint32_t tetra, int32_t line, const char* disasm)
{
    if (!_GrowArray(&m_instrs, &m_instrCap, m_instrCount, kMaxInstrs)) return false;
    m_instrs[m_instrCount].addr = addr;
    m_instrs[m_instrCount].tetra = tetra;
    m_instrs[m_instrCount].line = line;
    m_instrs[m_instrCount].disasm = disasm ? disasm : "";
    ++m_instrCount;
    return true;
}

bool MMAsmResult::AddGreg(uint8_t regNum, uint64_t val, int32_t line)
{
    if (!_GrowArray(&m_gregs, &m_gregCap, m_gregCount, 256)) return false;
    m_gregs[m_gregCount].regNum = regNum;
    m_gregs[m_gregCount].value = val;
    m_gregs[m_gregCount].line = line;
    ++m_gregCount;
    return true;
}

bool MMAsmResult::EmitBytes(uint64_t addr, const uint8_t* data, size_t len)
{
    if (!data || len == 0) return true;
    // Merge with previous contiguous segment if within 64KB chunk
    if (m_segCount > 0)
    {
        MMAsmSegment& prev = m_segs[m_segCount - 1];
        size_t prevLen = prev.bytes.GetSize();
        if (prev.addr + (uint64_t)prevLen == addr && prevLen + len <= 65536)
        {
            MMBuffer grown((uint32_t)(prevLen + len));
            if (grown.GetSize() != prevLen + len) return false;
            if (prevLen > 0) std::memcpy(grown.GetBuf(), prev.bytes.GetBuf(), prevLen);
            std::memcpy(grown.GetBuf() + prevLen, data, len);
            prev.bytes = grown;
            return true;
        }
    }
    if (!_GrowArray(&m_segs, &m_segCap, m_segCount, kMaxSegs)) return false;
    MMBuffer buf((uint32_t)len);
    if (buf.GetSize() != len) return false;
    std::memcpy(buf.GetBuf(), data, len);
    m_segs[m_segCount].addr = addr;
    m_segs[m_segCount].bytes = buf;
    ++m_segCount;
    return true;
}

int32_t MMAsmResult::LineForAddr(uint64_t addr) const
{
    uint64_t aligned = addr & ~3ULL;
    for (int32_t i = 0; i < m_instrCount; ++i)
    {
        if (m_instrs[i].addr == aligned) return m_instrs[i].line;
    }
    return -1;
}

bool MMAsmResult::AddrForLine(int32_t line, uint64_t* outAddr) const
{
    for (int32_t i = 0; i < m_instrCount; ++i)
    {
        if (m_instrs[i].line == line)
        {
            if (outAddr) *outAddr = m_instrs[i].addr;
            return true;
        }
    }
    return false;
}

bool MMAsmResult::FindSymbol(const char* name, uint64_t* outVal, bool* outIsReg) const
{
    if (!name) return false;
    for (int32_t i = 0; i < m_symCount; ++i)
    {
        if (std::strcmp(m_symbols[i].name.GetStr(), name) == 0)
        {
            if (outVal) *outVal = m_symbols[i].value;
            if (outIsReg) *outIsReg = m_symbols[i].isReg;
            return true;
        }
    }
    return false;
}

bool MMAsmResult::FindSymbolByAddr(uint64_t addr, MMString* outName) const
{
    for (int32_t i = 0; i < m_symCount; ++i)
    {
        if (!m_symbols[i].isPredefined && !m_symbols[i].isReg && m_symbols[i].value == addr)
        {
            if (outName)
            {
                const char* s = m_symbols[i].name.GetStr();
                *outName = (s[0] == ':') ? MMString(s + 1) : m_symbols[i].name;
            }
            return true;
        }
    }
    return false;
}

bool MMAsmResult::LoadInto(MMMachine& vm, bool keepBreakpoints) const
{
    if (!ok) return false;
    vm.Reset(keepBreakpoints);
    vm.SetSpecialInit(MM_rG, (uint64_t)globalThreshold);

    for (int32_t i = 0; i < m_segCount; ++i)
    {
        const MMAsmSegment& seg = m_segs[i];
        if (!vm.Memory().WriteBytes(seg.addr, seg.bytes.GetBuf(), seg.bytes.GetSize()))
        {
            return false;
        }
    }
    for (int32_t i = 0; i < m_gregCount; ++i)
    {
        vm.WriteGlobalInit(m_gregs[i].regNum, m_gregs[i].value);
    }
    vm.SetPC(entryPoint);
    vm.Memory().ClearLastWrite();
    return true;
}

MMString MMAsmResult::ExportJson() const
{
    MMString j("{\"ok\":");
    j.Append(MMJson::Bool(ok));
    j.Append(",\"entry\":\"");
    j.Append(MMOpcodes::FormatHex64(entryPoint));
    j.Append("\",\"rG\":");
    j.Append(MMJson::Num((int32_t)globalThreshold));

    j.Append(",\"errors\":[");
    for (int32_t i = 0; i < m_errCount; ++i)
    {
        if (i > 0) j.Append(",");
        j.Append("{\"line\":");
        j.Append(MMJson::Num(m_errors[i].line));
        j.Append(",\"msg\":\"");
        j.Append(MMJson::Esc(m_errors[i].message));
        j.Append("\"}");
    }

    j.Append("],\"symbols\":[");
    bool firstSym = true;
    for (int32_t i = 0; i < m_symCount; ++i)
    {
        if (m_symbols[i].isPredefined) continue;
        if (!firstSym) j.Append(",");
        firstSym = false;
        const char* raw = m_symbols[i].name.GetStr();
        const char* display = (raw[0] == ':') ? (raw + 1) : raw;
        j.Append("{\"name\":\"");
        j.Append(MMJson::Esc(display));
        j.Append("\",\"hex\":\"");
        j.Append(MMOpcodes::FormatHex64(m_symbols[i].value));
        j.Append("\",\"isReg\":");
        j.Append(MMJson::Bool(m_symbols[i].isReg));
        j.Append(",\"line\":");
        j.Append(MMJson::Num(m_symbols[i].defLine));
        j.Append("}");
    }

    j.Append("],\"instrs\":[");
    for (int32_t i = 0; i < m_instrCount; ++i)
    {
        if (i > 0) j.Append(",");
        j.Append("{\"addr\":\"");
        j.Append(MMOpcodes::FormatHex64(m_instrs[i].addr));
        j.Append("\",\"tetra\":\"");
        j.Append(MMOpcodes::FormatHex32(m_instrs[i].tetra));
        j.Append("\",\"line\":");
        j.Append(MMJson::Num(m_instrs[i].line));
        j.Append(",\"asm\":\"");
        j.Append(MMJson::Esc(m_instrs[i].disasm));
        j.Append("\"}");
    }
    j.Append("]}");
    return j;
}

// ============================================================================
//  Internal Two-Pass MMIXAL Parser & Code Generator
// ============================================================================
namespace
{

enum MnemonicKind : int32_t
{
    MK_UNKNOWN = 0,
    MK_LOC,
    MK_IS,
    MK_GREG,
    MK_LOCAL,
    MK_BYTE,
    MK_WYDE,
    MK_TETRA,
    MK_OCTA,
    MK_PREFIX,
    MK_BSPEC,
    MK_ESPEC,
    MK_SET,
    MK_LDA,
    MK_OPCODE
};

struct ParsedLine
{
    int32_t lineNum;     // 1-based
    MMString label;     // empty if none
    MMString op;        // empty if comment/blank
    MMString operands;  // raw operand field (trimmed before comment)
    MMString prefix;    // active PREFIX at this line
    uint64_t addr;       // assigned location in Pass 1
    MnemonicKind kind;
    uint8_t opcode;     // base opcode if MK_OPCODE
    int32_t gregIndex;  // index into greg table if MK_GREG, else -1
    bool inBspec;
};

struct LocalDef
{
    int32_t lineIdx;
    uint64_t addr;
};

struct ExprVal
{
    uint64_t val;
    bool isReg;
    bool ok;
    MMString err;
};

struct AsmCtx
{
    MMAsmResult* out;
    ParsedLine* lines;
    int32_t lineCount;
    int32_t lineCap;

    LocalDef* localDefs[10];
    int32_t localCount[10];
    int32_t localCap[10];

    struct GregEntry
    {
        uint8_t regNum;
        int32_t lineIdx;
        uint64_t baseVal;
        bool resolved;
    };
    GregEntry gregs[256];
    int32_t gregCount;
    uint8_t nextGreg;

    int32_t curLineIdx;
    uint64_t curLoc;
    MMString curPrefix;
    bool pass2;

    AsmCtx(MMAsmResult* res)
        : out(res),
          lines(nullptr),
          lineCount(0),
          lineCap(0),
          gregCount(0),
          nextGreg(255),
          curLineIdx(0),
          curLoc(0x100ULL),
          curPrefix(":"),
          pass2(false)
    {
        for (int32_t d = 0; d < 10; ++d)
        {
            localDefs[d] = nullptr;
            localCount[d] = 0;
            localCap[d] = 0;
        }
    }

    ~AsmCtx()
    {
        delete[] lines;
        for (int32_t d = 0; d < 10; ++d)
        {
            delete[] localDefs[d];
        }
    }

    void SeedPredefined()
    {
        // Special registers rB..rZZ
        for (int32_t i = 0; i < 32; ++i)
        {
            out->AddSymbol(MMOpcodes::SpecialRegName((uint8_t)i), (uint64_t)i, false, true, 0);
        }
        // Rounding modes
        out->AddSymbol("ROUND_CURRENT", 0, false, true, 0);
        out->AddSymbol("ROUND_OFF", 1, false, true, 0);
        out->AddSymbol("ROUND_UP", 2, false, true, 0);
        out->AddSymbol("ROUND_DOWN", 3, false, true, 0);
        out->AddSymbol("ROUND_NEAR", 4, false, true, 0);
        // Segments
        out->AddSymbol("Text_Segment", MM_TEXT_SEGMENT, false, true, 0);
        out->AddSymbol("Data_Segment", MM_DATA_SEGMENT, false, true, 0);
        out->AddSymbol("Pool_Segment", MM_POOL_SEGMENT, false, true, 0);
        out->AddSymbol("Stack_Segment", MM_STACK_SEGMENT, false, true, 0);
        // Traps & I/O
        out->AddSymbol("Halt", 0, false, true, 0);
        out->AddSymbol("Fopen", 1, false, true, 0);
        out->AddSymbol("Fclose", 2, false, true, 0);
        out->AddSymbol("Fread", 3, false, true, 0);
        out->AddSymbol("Fgets", 4, false, true, 0);
        out->AddSymbol("Fgetws", 5, false, true, 0);
        out->AddSymbol("Fwrite", 6, false, true, 0);
        out->AddSymbol("Fputs", 7, false, true, 0);
        out->AddSymbol("Fputws", 8, false, true, 0);
        out->AddSymbol("Fseek", 9, false, true, 0);
        out->AddSymbol("Ftell", 10, false, true, 0);

        out->AddSymbol("StdIn", 0, false, true, 0);
        out->AddSymbol("StdOut", 1, false, true, 0);
        out->AddSymbol("StdErr", 2, false, true, 0);

        out->AddSymbol("TextRead", 0, false, true, 0);
        out->AddSymbol("TextWrite", 1, false, true, 0);
        out->AddSymbol("BinaryRead", 2, false, true, 0);
        out->AddSymbol("BinaryWrite", 3, false, true, 0);
        out->AddSymbol("BinaryReadWrite", 4, false, true, 0);

        // Exception bits & handlers
        out->AddSymbol("D_BIT", 0x80ULL, false, true, 0);
        out->AddSymbol("V_BIT", 0x40ULL, false, true, 0);
        out->AddSymbol("W_BIT", 0x20ULL, false, true, 0);
        out->AddSymbol("I_BIT", 0x10ULL, false, true, 0);
        out->AddSymbol("O_BIT", 0x08ULL, false, true, 0);
        out->AddSymbol("U_BIT", 0x04ULL, false, true, 0);
        out->AddSymbol("Z_BIT", 0x02ULL, false, true, 0);
        out->AddSymbol("X_BIT", 0x01ULL, false, true, 0);

        out->AddSymbol("D_Handler", 0x10ULL, false, true, 0);
        out->AddSymbol("V_Handler", 0x20ULL, false, true, 0);
        out->AddSymbol("W_Handler", 0x30ULL, false, true, 0);
        out->AddSymbol("I_Handler", 0x40ULL, false, true, 0);
        out->AddSymbol("O_Handler", 0x50ULL, false, true, 0);
        out->AddSymbol("U_Handler", 0x60ULL, false, true, 0);
        out->AddSymbol("Z_Handler", 0x70ULL, false, true, 0);
        out->AddSymbol("X_Handler", 0x80ULL, false, true, 0);
    }

    MMString QualifySym(const char* raw) const
    {
        if (!raw || raw[0] == 0) return MMString("");
        if (raw[0] == ':') return MMString(raw);
        MMString full = curPrefix;
        full.Append(raw);
        return full;
    }

    bool LookupSym(const char* raw, uint64_t* outVal, bool* outIsReg) const
    {
        // 1. Check local ref (0B..9B, 0F..9F)
        if (raw && raw[0] >= '0' && raw[0] <= '9' && (raw[1] == 'B' || raw[1] == 'F') && raw[2] == 0)
        {
            int32_t d = raw[0] - '0';
            if (raw[1] == 'B')
            {
                int32_t found = -1;
                for (int32_t i = 0; i < localCount[d]; ++i)
                {
                    if (localDefs[d][i].lineIdx < curLineIdx)
                        found = i;
                    else
                        break;
                }
                if (found >= 0)
                {
                    if (outVal) *outVal = localDefs[d][found].addr;
                    if (outIsReg) *outIsReg = false;
                    return true;
                }
                return false;
            }
            else
            {
                for (int32_t i = 0; i < localCount[d]; ++i)
                {
                    if (localDefs[d][i].lineIdx > curLineIdx)
                    {
                        if (outVal) *outVal = localDefs[d][i].addr;
                        if (outIsReg) *outIsReg = false;
                        return true;
                    }
                }
                return false;
            }
        }
        // 2. Try qualified user symbol
        MMString q = QualifySym(raw);
        if (out->FindSymbol(q.GetStr(), outVal, outIsReg)) return true;
        // 3. Fallback to unqualified predefined symbol
        if (raw && raw[0] != ':')
        {
            if (out->FindSymbol(raw, outVal, outIsReg)) return true;
        }
        return false;
    }

    bool FindGregBase(uint64_t targetAddr, uint8_t* outReg, uint8_t* outOff) const
    {
        bool found = false;
        uint64_t bestDiff = 256ULL;
        uint8_t bestReg = 0;
        for (int32_t i = 0; i < gregCount; ++i)
        {
            if (!gregs[i].resolved) continue;
            if (targetAddr >= gregs[i].baseVal)
            {
                uint64_t diff = targetAddr - gregs[i].baseVal;
                if (diff < bestDiff)
                {
                    bestDiff = diff;
                    bestReg = gregs[i].regNum;
                    found = true;
                }
            }
        }
        if (found)
        {
            if (outReg) *outReg = bestReg;
            if (outOff) *outOff = (uint8_t)bestDiff;
        }
        return found;
    }
};

static bool _IsSymStart(char c)
{
    return (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || c == '_' || c == ':';
}

static bool _IsSymChar(char c)
{
    return _IsSymStart(c) || (c >= '0' && c <= '9');
}

static bool _IsLocalDefLabel(const char* s)
{
    return s && s[0] >= '0' && s[0] <= '9' && s[1] == 'H' && s[2] == 0;
}

static MnemonicKind _ClassifyOp(const char* op, uint8_t* outOpcode)
{
    if (!op || op[0] == 0) return MK_UNKNOWN;
    if (std::strcmp(op, "LOC") == 0) return MK_LOC;
    if (std::strcmp(op, "IS") == 0) return MK_IS;
    if (std::strcmp(op, "GREG") == 0) return MK_GREG;
    if (std::strcmp(op, "LOCAL") == 0) return MK_LOCAL;
    if (std::strcmp(op, "BYTE") == 0) return MK_BYTE;
    if (std::strcmp(op, "WYDE") == 0) return MK_WYDE;
    if (std::strcmp(op, "TETRA") == 0) return MK_TETRA;
    if (std::strcmp(op, "OCTA") == 0) return MK_OCTA;
    if (std::strcmp(op, "PREFIX") == 0) return MK_PREFIX;
    if (std::strcmp(op, "BSPEC") == 0) return MK_BSPEC;
    if (std::strcmp(op, "ESPEC") == 0) return MK_ESPEC;
    if (std::strcmp(op, "SET") == 0) return MK_SET;
    if (std::strcmp(op, "LDA") == 0) return MK_LDA;

    // Match exact opcode name OR baseName (prefer exact match first, then first baseName)
    for (int32_t i = 0; i < 256; ++i)
    {
        if (std::strcmp(op, MMOpcodes::Get((uint8_t)i).name) == 0)
        {
            if (outOpcode) *outOpcode = (uint8_t)i;
            return MK_OPCODE;
        }
    }
    for (int32_t i = 0; i < 256; ++i)
    {
        if (std::strcmp(op, MMOpcodes::Get((uint8_t)i).baseName) == 0)
        {
            if (outOpcode) *outOpcode = (uint8_t)i;
            return MK_OPCODE;
        }
    }
    return MK_UNKNOWN;
}

// ---- Recursive-Descent TAOCP Expression Evaluator ----
struct ExprParser
{
    const AsmCtx* ctx;
    const char* p;
    bool allowFloat;

    ExprVal ParseWeak()
    {
        ExprVal lhs = ParseStrong();
        if (!lhs.ok) return lhs;
        while (*p == '+' || *p == '-' || *p == '|' || *p == '^')
        {
            char op = *p++;
            ExprVal rhs = ParseStrong();
            if (!rhs.ok) return rhs;
            if (op == '+')
            {
                if (lhs.isReg && rhs.isReg)
                {
                    lhs.ok = false;
                    lhs.err = "Cannot add two registers";
                    return lhs;
                }
                lhs.val += rhs.val;
                lhs.isReg = lhs.isReg || rhs.isReg;
            }
            else if (op == '-')
            {
                if (!lhs.isReg && rhs.isReg)
                {
                    lhs.ok = false;
                    lhs.err = "Cannot subtract register from constant";
                    return lhs;
                }
                lhs.val -= rhs.val;
                lhs.isReg = (lhs.isReg && !rhs.isReg);
            }
            else if (op == '|')
            {
                if (lhs.isReg || rhs.isReg)
                {
                    lhs.ok = false;
                    lhs.err = "Bitwise | not valid on registers";
                    return lhs;
                }
                lhs.val |= rhs.val;
            }
            else if (op == '^')
            {
                if (lhs.isReg || rhs.isReg)
                {
                    lhs.ok = false;
                    lhs.err = "Bitwise ^ not valid on registers";
                    return lhs;
                }
                lhs.val ^= rhs.val;
            }
        }
        return lhs;
    }

    ExprVal ParseStrong()
    {
        ExprVal lhs = ParseUnary();
        if (!lhs.ok) return lhs;
        while (true)
        {
            if (*p == '*')
            {
                ++p;
                ExprVal rhs = ParseUnary();
                if (!rhs.ok) return rhs;
                if (lhs.isReg || rhs.isReg)
                {
                    lhs.ok = false;
                    lhs.err = "Cannot multiply registers";
                    return lhs;
                }
                lhs.val *= rhs.val;
            }
            else if (*p == '/' && p[1] == '/')
            {
                p += 2;
                ExprVal rhs = ParseUnary();
                if (!rhs.ok) return rhs;
                if (lhs.isReg || rhs.isReg)
                {
                    lhs.ok = false;
                    lhs.err = "Cannot fractional-divide registers";
                    return lhs;
                }
                uint64_t rem = 0;
                lhs.val = MMArith::DivU128(lhs.val, 0ULL, rhs.val, &rem);
            }
            else if (*p == '/')
            {
                ++p;
                ExprVal rhs = ParseUnary();
                if (!rhs.ok) return rhs;
                if (lhs.isReg || rhs.isReg)
                {
                    lhs.ok = false;
                    lhs.err = "Cannot divide registers";
                    return lhs;
                }
                if (rhs.val == 0)
                {
                    lhs.ok = false;
                    lhs.err = "Division by zero in expression";
                    return lhs;
                }
                lhs.val /= rhs.val;
            }
            else if (*p == '%')
            {
                ++p;
                ExprVal rhs = ParseUnary();
                if (!rhs.ok) return rhs;
                if (lhs.isReg || rhs.isReg)
                {
                    lhs.ok = false;
                    lhs.err = "Cannot modulo registers";
                    return lhs;
                }
                if (rhs.val == 0)
                {
                    lhs.ok = false;
                    lhs.err = "Modulo by zero in expression";
                    return lhs;
                }
                lhs.val %= rhs.val;
            }
            else if (*p == '<' && p[1] == '<')
            {
                p += 2;
                ExprVal rhs = ParseUnary();
                if (!rhs.ok) return rhs;
                if (lhs.isReg || rhs.isReg)
                {
                    lhs.ok = false;
                    lhs.err = "Cannot shift registers";
                    return lhs;
                }
                lhs.val = MMArith::ShiftLeftUnsigned(lhs.val, rhs.val);
            }
            else if (*p == '>' && p[1] == '>')
            {
                p += 2;
                ExprVal rhs = ParseUnary();
                if (!rhs.ok) return rhs;
                if (lhs.isReg || rhs.isReg)
                {
                    lhs.ok = false;
                    lhs.err = "Cannot shift registers";
                    return lhs;
                }
                lhs.val = MMArith::ShiftRightUnsigned(lhs.val, rhs.val);
            }
            else if (*p == '&')
            {
                ++p;
                ExprVal rhs = ParseUnary();
                if (!rhs.ok) return rhs;
                if (lhs.isReg || rhs.isReg)
                {
                    lhs.ok = false;
                    lhs.err = "Cannot & registers";
                    return lhs;
                }
                lhs.val &= rhs.val;
            }
            else
            {
                break;
            }
        }
        return lhs;
    }

    ExprVal ParseUnary()
    {
        ExprVal r;
        r.val = 0;
        r.isReg = false;
        r.ok = true;
        if (*p == '+')
        {
            ++p;
            return ParseUnary();
        }
        if (*p == '-')
        {
            ++p;
            if (allowFloat && *p >= '0' && *p <= '9')
            {
                // Check if this is a negative float literal (contains '.' or 'e'/'E')
                const char* scan = p;
                bool isFlt = false;
                while ((*scan >= '0' && *scan <= '9') || *scan == '.' || *scan == 'e' || *scan == 'E')
                {
                    if (*scan == '.' || *scan == 'e' || *scan == 'E') isFlt = true;
                    if ((*scan == 'e' || *scan == 'E') && (scan[1] == '+' || scan[1] == '-')) ++scan;
                    ++scan;
                }
                if (isFlt)
                {
                    char* endPtr = nullptr;
                    double d = std::strtod(p - 1, &endPtr);
                    if (endPtr && endPtr > p)
                    {
                        p = endPtr;
                        r.val = MMArith::DoubleToBits(d);
                        return r;
                    }
                }
            }
            ExprVal v = ParseUnary();
            if (!v.ok) return v;
            if (v.isReg)
            {
                v.ok = false;
                v.err = "Cannot negate register";
                return v;
            }
            v.val = 0ULL - v.val;
            return v;
        }
        if (*p == '~')
        {
            ++p;
            ExprVal v = ParseUnary();
            if (!v.ok) return v;
            if (v.isReg)
            {
                v.ok = false;
                v.err = "Cannot ~ register";
                return v;
            }
            v.val = ~v.val;
            return v;
        }
        if (*p == '$')
        {
            ++p;
            ExprVal v = ParsePrimary();
            if (!v.ok) return v;
            if (v.val > 255ULL)
            {
                v.ok = false;
                v.err = "Register number must be 0..255";
                return v;
            }
            v.isReg = true;
            return v;
        }
        return ParsePrimary();
    }

    ExprVal ParsePrimary()
    {
        ExprVal r;
        r.val = 0;
        r.isReg = false;
        r.ok = true;

        if (*p == '(')
        {
            ++p;
            r = ParseWeak();
            if (!r.ok) return r;
            if (*p != ')')
            {
                r.ok = false;
                r.err = "Missing closing ')'";
                return r;
            }
            ++p;
            return r;
        }
        if (*p == '@')
        {
            ++p;
            r.val = ctx->curLoc;
            return r;
        }
        if (*p == '#')
        {
            ++p;
            const char* start = p;
            uint64_t v = 0;
            while (std::isxdigit((uint8_t)*p))
            {
                char c = *p++;
                uint64_t d = (c >= '0' && c <= '9')   ? (uint64_t)(c - '0')
                            : (c >= 'a' && c <= 'f') ? (uint64_t)(c - 'a' + 10)
                                                     : (uint64_t)(c - 'A' + 10);
                v = (v << 4) | d;
            }
            if (p == start)
            {
                r.ok = false;
                r.err = "Expected hex digits after '#'";
                return r;
            }
            r.val = v;
            return r;
        }
        if (*p == '\'')
        {
            ++p;
            if (*p == 0 || *p == '\n')
            {
                r.ok = false;
                r.err = "Unterminated character literal";
                return r;
            }
            uint8_t ch = (uint8_t)*p++;
            if (*p != '\'')
            {
                r.ok = false;
                r.err = "Expected closing single quote";
                return r;
            }
            ++p;
            r.val = (uint64_t)ch;
            return r;
        }
        if (*p >= '0' && *p <= '9')
        {
            // Local reference 0B..9B or 0F..9F
            if ((p[1] == 'B' || p[1] == 'F') && !_IsSymChar(p[2]))
            {
                char locRef[3] = { p[0], p[1], 0 };
                p += 2;
                if (!ctx->LookupSym(locRef, &r.val, &r.isReg))
                {
                    if (ctx->pass2)
                    {
                        r.ok = false;
                        r.err = MMString("Unresolved local label ") + MMString(locRef);
                    }
                    else
                    {
                        r.val = ctx->curLoc;
                    }
                }
                return r;
            }
            // Check 0x hex convenience
            if (p[0] == '0' && (p[1] == 'x' || p[1] == 'X'))
            {
                p += 2;
                const char* start = p;
                uint64_t v = 0;
                while (std::isxdigit((uint8_t)*p))
                {
                    char c = *p++;
                    uint64_t d = (c >= '0' && c <= '9')   ? (uint64_t)(c - '0')
                                : (c >= 'a' && c <= 'f') ? (uint64_t)(c - 'a' + 10)
                                                         : (uint64_t)(c - 'A' + 10);
                    v = (v << 4) | d;
                }
                if (p == start)
                {
                    r.ok = false;
                    r.err = "Expected hex digits after 0x";
                    return r;
                }
                r.val = v;
                return r;
            }
            // Float literal in OCTA
            if (allowFloat)
            {
                const char* scan = p;
                bool isFlt = false;
                while ((*scan >= '0' && *scan <= '9') || *scan == '.' || *scan == 'e' || *scan == 'E')
                {
                    if (*scan == '.' || *scan == 'e' || *scan == 'E') isFlt = true;
                    if ((*scan == 'e' || *scan == 'E') && (scan[1] == '+' || scan[1] == '-')) ++scan;
                    ++scan;
                }
                if (isFlt)
                {
                    char* endPtr = nullptr;
                    double d = std::strtod(p, &endPtr);
                    if (endPtr && endPtr > p)
                    {
                        p = endPtr;
                        r.val = MMArith::DoubleToBits(d);
                        return r;
                    }
                }
            }
            uint64_t v = 0;
            while (*p >= '0' && *p <= '9')
            {
                v = v * 10ULL + (uint64_t)(*p - '0');
                ++p;
            }
            r.val = v;
            return r;
        }
        if (_IsSymStart(*p))
        {
            const char* start = p;
            while (_IsSymChar(*p))
                ++p;
            MMString sym(start, (int32_t)(p - start));
            if (!ctx->LookupSym(sym.GetStr(), &r.val, &r.isReg))
            {
                if (ctx->pass2)
                {
                    r.ok = false;
                    r.err = MMString("Undefined symbol: ") + sym;
                }
                else
                {
                    r.val = 0;
                }
            }
            return r;
        }
        r.ok = false;
        r.err = "Unexpected token in expression";
        return r;
    }
};

static ExprVal _EvalExpr(const AsmCtx* ctx, const char* s, bool allowFloat = false)
{
    ExprParser ep;
    ep.ctx = ctx;
    ep.p = s ? s : "";
    ep.allowFloat = allowFloat;
    while (*ep.p == ' ' || *ep.p == '\t')
        ++ep.p;
    ExprVal v = ep.ParseWeak();
    if (!v.ok) return v;
    while (*ep.p == ' ' || *ep.p == '\t')
        ++ep.p;
    if (*ep.p != 0)
    {
        v.ok = false;
        v.err = MMString("Unexpected trailing characters: ") + MMString(ep.p);
    }
    return v;
}

// Split operand field into comma-separated tokens (respecting "..." and '...' and stopping at comment or ';').
// If outNextStmt is non-nullptr and a ';' immediately follows the operand list (with optional spaces),
// *outNextStmt receives a pointer to the first character after ';' for TAOCP multi-statement lines!
struct OperandToken
{
    MMString text;
    bool isString;
};

struct OperandList
{
    OperandToken* items;
    int32_t count;
    int32_t cap;
    OperandList() : items(nullptr), count(0), cap(0) {}
    ~OperandList()
    {
        delete[] items;
    }
    bool Push(const MMString& txt, bool isStr)
    {
        if (!_GrowArray(&items, &cap, count, 16384)) return false;
        items[count].text = txt;
        items[count].isString = isStr;
        ++count;
        return true;
    }
};

static int32_t _SplitOperandsEx(const char* field, OperandList* outList, OperandToken* fixedBuf, int32_t fixedCap,
                               const char** outNextStmt)
{
    if (outNextStmt) *outNextStmt = nullptr;
    if (!field) return 0;
    int32_t count = 0;
    const char* p = field;
    while (*p == ' ' || *p == '\t')
        ++p;
    if (*p == 0 || *p == '%') return 0;
    if (*p == ';')
    {
        if (outNextStmt) *outNextStmt = p + 1;
        return 0;
    }

    while (*p != 0)
    {
        while (*p == ' ' || *p == '\t')
            ++p;
        if (*p == 0 || *p == '%') break;
        if (*p == ';')
        {
            if (outNextStmt) *outNextStmt = p + 1;
            break;
        }

        MMString tokTxt;
        bool tokStr = false;
        if (*p == '"')
        {
            ++p;
            const char* start = p;
            while (*p != 0 && *p != '"')
                ++p;
            tokTxt = MMString(start, (int32_t)(p - start));
            tokStr = true;
            if (*p == '"') ++p;
        }
        else
        {
            const char* start = p;
            int32_t parenDepth = 0;
            bool inQuote = false;
            while (*p != 0)
            {
                if (inQuote)
                {
                    if (*p == '\'') inQuote = false;
                    ++p;
                    continue;
                }
                if (*p == '\'')
                {
                    inQuote = true;
                    ++p;
                    continue;
                }
                if (*p == '(')
                {
                    ++parenDepth;
                    ++p;
                    continue;
                }
                if (*p == ')' && parenDepth > 0)
                {
                    --parenDepth;
                    ++p;
                    continue;
                }
                if (parenDepth == 0 && (*p == ',' || *p == ' ' || *p == '\t' || *p == '%' || *p == ';'))
                {
                    break;
                }
                ++p;
            }
            tokTxt = MMString(start, (int32_t)(p - start));
            tokStr = false;
        }

        if (outList)
        {
            if (!outList->Push(tokTxt, tokStr)) break;
            ++count;
        }
        else if (fixedBuf && count < fixedCap)
        {
            fixedBuf[count].text = tokTxt;
            fixedBuf[count].isString = tokStr;
            ++count;
        }

        // Skip spaces after operand: ',' continues operand list; ';' starts next TAOCP statement on same line!
        const char* after = p;
        while (*after == ' ' || *after == '\t')
            ++after;
        if (*after == ',')
        {
            p = after + 1;
            continue;
        }
        if (*after == ';')
        {
            if (outNextStmt) *outNextStmt = after + 1;
        }
        break;
    }
    return count;
}

static int32_t _SplitOperands(const char* field, OperandToken* outOps, int32_t maxOps)
{
    return _SplitOperandsEx(field, nullptr, outOps, maxOps, nullptr);
}

static bool _ParseSourceLine(const char* rawLine, int32_t lineNum, ParsedLine& pl, const char** outNextStmt)
{
    if (outNextStmt) *outNextStmt = nullptr;
    pl.lineNum = lineNum;
    pl.label = "";
    pl.op = "";
    pl.operands = "";
    pl.addr = 0;
    pl.kind = MK_UNKNOWN;
    pl.opcode = 0;
    pl.gregIndex = -1;
    pl.inBspec = false;

    if (!rawLine || rawLine[0] == 0) return true;

    const char* p = rawLine;
    // Full-line comments: %, leading ;, *, //
    const char* trim = p;
    while (*trim == ' ' || *trim == '\t')
        ++trim;
    if (*trim == 0 || *trim == '%' || *trim == ';' || *trim == '*' || (trim[0] == '/' && trim[1] == '/'))
    {
        return true;
    }

    // Column 0 non-whitespace: usually a label (strict MMIXAL), unless the token has no ':'
    // and matches a known MMIX opcode or directive (friendly for unindented user snippets).
    if (*p != ' ' && *p != '\t')
    {
        const char* start = p;
        while (*p != 0 && *p != ' ' && *p != '\t' && *p != ';')
            ++p;
        MMString tok(start, (int32_t)(p - start));
        bool hadColon = false;
        if (tok.GetDataLength() > 1 && tok[tok.GetDataLength() - 1] == ':')
        {
            tok = tok.Left(tok.GetDataLength() - 1);
            hadColon = true;
        }
        uint8_t opCode = 0;
        MnemonicKind col0Kind = hadColon ? MK_UNKNOWN : _ClassifyOp(tok.GetStr(), &opCode);
        if (col0Kind != MK_UNKNOWN)
        {
            pl.op = tok;
            pl.kind = col0Kind;
            pl.opcode = opCode;
            if (*p == ';')
            {
                if (outNextStmt) *outNextStmt = p + 1;
                return true;
            }
            while (*p == ' ' || *p == '\t')
                ++p;
            const char* nextSt = nullptr;
            _SplitOperandsEx(p, nullptr, nullptr, 0, &nextSt);
            if (nextSt)
            {
                pl.operands = MMString(p, (int32_t)((nextSt - 1) - p));
                if (outNextStmt) *outNextStmt = nextSt;
            }
            else
            {
                pl.operands = MMString(p);
            }
            return true;
        }
        pl.label = tok;
    }

    while (*p == ' ' || *p == '\t')
        ++p;
    if (*p == ';')
    {
        if (outNextStmt) *outNextStmt = p + 1;
        return true;
    }
    if (*p == 0 || *p == '%' || (p[0] == '/' && p[1] == '/'))
    {
        return true;  // Label-only line
    }

    // Read next token (could be indented "Label:" or opcode)
    const char* tokStart = p;
    while (*p != 0 && *p != ' ' && *p != '\t' && *p != ';')
        ++p;
    MMString tok(tokStart, (int32_t)(p - tokStart));

    if (pl.label.IsEmpty() && tok.GetDataLength() > 1 && tok[tok.GetDataLength() - 1] == ':')
    {
        pl.label = tok.Left(tok.GetDataLength() - 1);
        while (*p == ' ' || *p == '\t')
            ++p;
        if (*p == ';')
        {
            if (outNextStmt) *outNextStmt = p + 1;
            return true;
        }
        if (*p == 0 || *p == '%' || (p[0] == '/' && p[1] == '/'))
        {
            return true;
        }
        tokStart = p;
        while (*p != 0 && *p != ' ' && *p != '\t' && *p != ';')
            ++p;
        tok = MMString(tokStart, (int32_t)(p - tokStart));
    }

    pl.op = tok;
    pl.kind = _ClassifyOp(pl.op.GetStr(), &pl.opcode);

    if (*p == ';')
    {
        if (outNextStmt) *outNextStmt = p + 1;
        return true;
    }
    while (*p == ' ' || *p == '\t')
        ++p;
    const char* nextSt = nullptr;
    _SplitOperandsEx(p, nullptr, nullptr, 0, &nextSt);
    if (nextSt)
    {
        pl.operands = MMString(p, (int32_t)((nextSt - 1) - p));
        if (outNextStmt) *outNextStmt = nextSt;
    }
    else
    {
        pl.operands = MMString(p);
    }
    return true;
}

static bool _EmitTetra(MMAsmResult* out, uint64_t addr, uint32_t tetra, int32_t lineNum)
{
    uint8_t b[4];
    b[0] = (uint8_t)((tetra >> 24) & 0xFFU);
    b[1] = (uint8_t)((tetra >> 16) & 0xFFU);
    b[2] = (uint8_t)((tetra >> 8) & 0xFFU);
    b[3] = (uint8_t)(tetra & 0xFFU);
    if (!out->EmitBytes(addr, b, 4)) return false;
    MMString dis = MMOpcodes::Disassemble(addr, tetra, _SymLookupCb, out);
    return out->AddInstr(addr, tetra, lineNum, dis.GetStr());
}

static bool _CheckByteRange(uint64_t v, int32_t line, MMAsmResult* out, const char* what)
{
    if (v > 255ULL)
    {
        char buf[128];
        std::snprintf(buf, sizeof(buf), "%s out of byte range 0..255 (got %llu)", what, (unsigned long long)v);
        out->AddError(line, buf);
        return false;
    }
    return true;
}

static bool _CheckWydeRange(uint64_t v, int32_t line, MMAsmResult* out, const char* what)
{
    if (v > 65535ULL)
    {
        char buf[128];
        std::snprintf(buf, sizeof(buf), "%s out of 16-bit wyde range 0..65535 (got %llu)", what,
                          (unsigned long long)v);
        out->AddError(line, buf);
        return false;
    }
    return true;
}

static bool _AssembleInstruction(AsmCtx& ctx, const ParsedLine& pl)
{
    OperandToken ops[8];
    int32_t nOps = _SplitOperands(pl.operands.GetStr(), ops, 8);
    int32_t line = pl.lineNum;
    uint64_t addr = pl.addr;

    // Evaluate up to 3 operands
    ExprVal ev[4];
    for (int32_t i = 0; i < nOps && i < 4; ++i)
    {
        if (ops[i].isString)
        {
            ctx.out->AddError(line, "String literal not allowed as instruction operand");
            return false;
        }
        ev[i] = _EvalExpr(&ctx, ops[i].text.GetStr());
        if (!ev[i].ok)
        {
            ctx.out->AddError(line, ev[i].err.GetStr());
            return false;
        }
    }

    // ---- Pseudo-instruction SET ----
    if (pl.kind == MK_SET)
    {
        if (nOps != 2 || !ev[0].isReg)
        {
            ctx.out->AddError(line, "SET requires 2 operands: SET $X,$Y or SET $X,YZ");
            return false;
        }
        if (ev[1].isReg)
        {
            // ORI $X,$Y,0
            uint32_t t = (0xC1U << 24) | ((uint32_t)ev[0].val << 16) | ((uint32_t)ev[1].val << 8);
            return _EmitTetra(ctx.out, addr, t, line);
        }
        else
        {
            if (!_CheckWydeRange(ev[1].val, line, ctx.out, "SET immediate")) return false;
            uint32_t t = (0xE3U << 24) | ((uint32_t)ev[0].val << 16) | ((uint32_t)ev[1].val & 0xFFFFU);
            return _EmitTetra(ctx.out, addr, t, line);
        }
    }

    // ---- Pseudo-instruction LDA ----
    if (pl.kind == MK_LDA)
    {
        if (nOps < 2 || nOps > 3 || !ev[0].isReg)
        {
            ctx.out->AddError(line, "LDA requires $X,Addr or $X,$Y,$Z or $X,$Y,Z");
            return false;
        }
        uint8_t x = (uint8_t)ev[0].val;
        if (nOps == 2)
        {
            if (ev[1].isReg)
            {
                uint32_t t = (0x23U << 24) | ((uint32_t)x << 16) | ((uint32_t)ev[1].val << 8);
                return _EmitTetra(ctx.out, addr, t, line);
            }
            uint8_t baseReg = 0, off = 0;
            if (!ctx.FindGregBase(ev[1].val, &baseReg, &off))
            {
                char buf[128];
                std::snprintf(buf, sizeof(buf), "LDA address #%llx not within 255 bytes of any GREG base",
                                  (unsigned long long)ev[1].val);
                ctx.out->AddError(line, buf);
                return false;
            }
            uint32_t t = (0x23U << 24) | ((uint32_t)x << 16) | ((uint32_t)baseReg << 8) | (uint32_t)off;
            return _EmitTetra(ctx.out, addr, t, line);
        }
        else
        {
            if (!ev[1].isReg)
            {
                ctx.out->AddError(line, "LDA second operand must be register");
                return false;
            }
            if (ev[2].isReg)
            {
                uint32_t t = (0x22U << 24) | ((uint32_t)x << 16) | ((uint32_t)ev[1].val << 8) | (uint32_t)ev[2].val;
                return _EmitTetra(ctx.out, addr, t, line);
            }
            if (!_CheckByteRange(ev[2].val, line, ctx.out, "LDA offset")) return false;
            uint32_t t = (0x23U << 24) | ((uint32_t)x << 16) | ((uint32_t)ev[1].val << 8) | (uint32_t)ev[2].val;
            return _EmitTetra(ctx.out, addr, t, line);
        }
    }

    uint8_t op = pl.opcode;
    const MMOpcodeInfo& info = MMOpcodes::Get(op);

    // ---- Special opcodes ----
    if (op == 0x00 || op == 0xFF || op == 0xFD)  // TRAP / TRIP / SWYM
    {
        uint32_t x = 0, y = 0, z = 0;
        if (nOps == 0)
        {
        }
        else if (nOps == 1)
        {
            if (ev[0].val > 0xFFFFFFULL)
            {
                ctx.out->AddError(line, "XYZ out of 24-bit range");
                return false;
            }
            x = (uint32_t)((ev[0].val >> 16) & 0xFFU);
            y = (uint32_t)((ev[0].val >> 8) & 0xFFU);
            z = (uint32_t)(ev[0].val & 0xFFU);
        }
        else if (nOps == 2)
        {
            if (!_CheckByteRange(ev[0].val, line, ctx.out, "X")) return false;
            if (!_CheckWydeRange(ev[1].val, line, ctx.out, "YZ")) return false;
            x = (uint32_t)ev[0].val;
            y = (uint32_t)((ev[1].val >> 8) & 0xFFU);
            z = (uint32_t)(ev[1].val & 0xFFU);
        }
        else if (nOps == 3)
        {
            if (!_CheckByteRange(ev[0].val, line, ctx.out, "X")) return false;
            if (!_CheckByteRange(ev[1].val, line, ctx.out, "Y")) return false;
            if (!_CheckByteRange(ev[2].val, line, ctx.out, "Z")) return false;
            x = (uint32_t)ev[0].val;
            y = (uint32_t)ev[1].val;
            z = (uint32_t)ev[2].val;
        }
        else
        {
            ctx.out->AddError(line, "Too many operands");
            return false;
        }
        return _EmitTetra(ctx.out, addr, ((uint32_t)op << 24) | (x << 16) | (y << 8) | z, line);
    }

    if (op == 0xFC)  // SYNC XYZ
    {
        uint32_t xyz = 0;
        if (nOps == 1)
        {
            if (ev[0].isReg || ev[0].val > 0xFFFFFFULL)
            {
                ctx.out->AddError(line, "SYNC operand out of range");
                return false;
            }
            xyz = (uint32_t)ev[0].val;
        }
        else if (nOps > 1)
        {
            ctx.out->AddError(line, "SYNC takes 0 or 1 operand");
            return false;
        }
        return _EmitTetra(ctx.out, addr, (0xFCU << 24) | xyz, line);
    }

    if (op == 0xF9)  // RESUME [Z]
    {
        uint32_t z = 0;
        if (nOps == 1)
        {
            if (ev[0].isReg || ev[0].val > 1ULL)
            {
                ctx.out->AddError(line, "RESUME operand must be 0 or 1");
                return false;
            }
            z = (uint32_t)ev[0].val;
        }
        else if (nOps > 1)
        {
            ctx.out->AddError(line, "RESUME takes 0 or 1 operand");
            return false;
        }
        return _EmitTetra(ctx.out, addr, (0xF9U << 24) | z, line);
    }

    if (op == 0xFE)  // GET $X, s
    {
        if (nOps != 2 || !ev[0].isReg || ev[1].isReg || ev[1].val >= 32ULL)
        {
            ctx.out->AddError(line, "GET requires $X, special_reg (0..31)");
            return false;
        }
        return _EmitTetra(ctx.out, addr, (0xFEU << 24) | ((uint32_t)ev[0].val << 16) | (uint32_t)ev[1].val, line);
    }

    if (op == 0xF6 || op == 0xF7)  // PUT s, $Z / PUT s, Z
    {
        if (nOps != 2 || ev[0].isReg || ev[0].val >= 32ULL)
        {
            ctx.out->AddError(line, "PUT requires special_reg (0..31), $Z or Z");
            return false;
        }
        uint8_t emitOp = ev[1].isReg ? 0xF6U : 0xF7U;
        if (op == 0xF7 && ev[1].isReg)
        {
            ctx.out->AddError(line, "PUTI requires immediate Z");
            return false;
        }
        if (!_CheckByteRange(ev[1].val, line, ctx.out, "PUT Z")) return false;
        return _EmitTetra(ctx.out, addr, ((uint32_t)emitOp << 24) | ((uint32_t)ev[0].val << 16) | (uint32_t)ev[1].val,
                          line);
    }

    if (op == 0xF8)  // POP [X[, YZ]]
    {
        uint32_t x = 0, yz = 0;
        if (nOps >= 1)
        {
            if (ev[0].isReg || !_CheckByteRange(ev[0].val, line, ctx.out, "POP X")) return false;
            x = (uint32_t)ev[0].val;
        }
        if (nOps >= 2)
        {
            if (ev[1].isReg || !_CheckWydeRange(ev[1].val, line, ctx.out, "POP YZ")) return false;
            yz = (uint32_t)ev[1].val;
        }
        if (nOps > 2)
        {
            ctx.out->AddError(line, "POP takes at most 2 operands");
            return false;
        }
        return _EmitTetra(ctx.out, addr, (0xF8U << 24) | (x << 16) | yz, line);
    }

    if (op == 0xFA)  // SAVE $X, 0
    {
        if (nOps < 1 || nOps > 2 || !ev[0].isReg || (nOps == 2 && (ev[1].isReg || ev[1].val != 0)))
        {
            ctx.out->AddError(line, "SAVE requires $X,0");
            return false;
        }
        return _EmitTetra(ctx.out, addr, (0xFAU << 24) | ((uint32_t)ev[0].val << 16), line);
    }

    if (op == 0xFB)  // UNSAVE $Z (or UNSAVE 0,$Z)
    {
        uint32_t zReg = 0;
        if (nOps == 1 && ev[0].isReg)
            zReg = (uint32_t)ev[0].val;
        else if (nOps == 2 && !ev[0].isReg && ev[0].val == 0 && ev[1].isReg)
            zReg = (uint32_t)ev[1].val;
        else
        {
            ctx.out->AddError(line, "UNSAVE requires $Z");
            return false;
        }
        return _EmitTetra(ctx.out, addr, (0xFBU << 24) | zReg, line);
    }

    // ---- JMP / JMPB (24-bit relative) ----
    if (info.flags & MM_OPF_REL_XYZ)
    {
        if (nOps != 1 || ev[0].isReg)
        {
            ctx.out->AddError(line, "JMP requires 1 target address operand");
            return false;
        }
        int64_t diff = (int64_t)ev[0].val - (int64_t)addr;
        if ((diff & 3LL) != 0)
        {
            ctx.out->AddError(line, "JMP target address must be 4-byte aligned");
            return false;
        }
        int64_t rel = diff / 4LL;
        if (rel >= 0 && rel < (1LL << 24))
        {
            return _EmitTetra(ctx.out, addr, (0xF0U << 24) | ((uint32_t)rel & 0xFFFFFFU), line);
        }
        if (rel < 0 && rel >= -(1LL << 24))
        {
            return _EmitTetra(ctx.out, addr, (0xF1U << 24) | ((uint32_t)(rel + (1LL << 24)) & 0xFFFFFFU), line);
        }
        ctx.out->AddError(line, "JMP target out of 24-bit relative range");
        return false;
    }

    // ---- Branches, PUSHJ, GETA (16-bit relative) ----
    if (info.flags & MM_OPF_REL_YZ)
    {
        if (nOps != 2 || !ev[0].isReg || ev[1].isReg)
        {
            ctx.out->AddError(line, "Relative branch/PUSHJ/GETA requires $X,Target");
            return false;
        }
        int64_t diff = (int64_t)ev[1].val - (int64_t)addr;
        if ((diff & 3LL) != 0)
        {
            ctx.out->AddError(line, "Relative target address must be 4-byte aligned");
            return false;
        }
        int64_t rel = diff / 4LL;
        uint8_t evenOp = op & 0xFEU;
        if (rel >= 0 && rel < 65536LL)
        {
            return _EmitTetra(ctx.out, addr,
                              ((uint32_t)evenOp << 24) | ((uint32_t)ev[0].val << 16) | ((uint32_t)rel & 0xFFFFU), line);
        }
        if (rel < 0 && rel >= -65536LL)
        {
            return _EmitTetra(
                ctx.out, addr,
                ((uint32_t)(evenOp | 1U) << 24) | ((uint32_t)ev[0].val << 16) | ((uint32_t)(rel + 65536LL) & 0xFFFFU),
                line);
        }
        ctx.out->AddError(line, "Relative branch/PUSHJ/GETA target out of 16-bit range");
        return false;
    }

    // ---- Wyde immediate instructions (SETH..ANDNL) ----
    if (info.flags & MM_OPF_WYDE_YZ)
    {
        if (nOps != 2 || !ev[0].isReg || ev[1].isReg)
        {
            ctx.out->AddError(line, "Wyde instruction requires $X,YZ");
            return false;
        }
        if (!_CheckWydeRange(ev[1].val, line, ctx.out, "YZ")) return false;
        return _EmitTetra(ctx.out, addr,
                          ((uint32_t)op << 24) | ((uint32_t)ev[0].val << 16) | ((uint32_t)ev[1].val & 0xFFFFU), line);
    }

    // ---- Unary float / convert ops with optional rounding mode Y ----
    if (op == 0x05 || op == 0x07 || (op >= 0x08 && op <= 0x0F) || op == 0x15 || op == 0x17)
    {
        bool hasImmPair = (op >= 0x08 && op <= 0x0F);
        uint8_t baseOp = hasImmPair ? (op & 0xFEU) : op;
        if (nOps < 2 || nOps > 3 || !ev[0].isReg)
        {
            ctx.out->AddError(line, "Float/convert instruction requires $X,[RoundMode,]$Z");
            return false;
        }
        uint64_t yMode = 0;
        ExprVal zOp;
        if (nOps == 2)
        {
            yMode = 0;
            zOp = ev[1];
        }
        else
        {
            if (ev[1].isReg || ev[1].val > 4ULL)
            {
                ctx.out->AddError(line, "Rounding mode Y must be 0..4");
                return false;
            }
            yMode = ev[1].val;
            zOp = ev[2];
        }
        uint8_t emitOp = baseOp;
        if (zOp.isReg)
        {
            if (hasImmPair && (op & 1U))
            {
                ctx.out->AddError(line, "Immediate opcode expects constant Z");
                return false;
            }
        }
        else
        {
            if (!hasImmPair)
            {
                ctx.out->AddError(line, "This instruction requires register $Z");
                return false;
            }
            if (!_CheckByteRange(zOp.val, line, ctx.out, "Z")) return false;
            emitOp = baseOp | 1U;
        }
        return _EmitTetra(
            ctx.out, addr,
            ((uint32_t)emitOp << 24) | ((uint32_t)ev[0].val << 16) | ((uint32_t)yMode << 8) | (uint32_t)zOp.val, line);
    }

    // ---- NEG / NEGU (optional Y immediate byte, default 0) ----
    if (op >= 0x34 && op <= 0x37)
    {
        uint8_t baseOp = op & 0xFEU;
        if (nOps < 2 || nOps > 3 || !ev[0].isReg)
        {
            ctx.out->AddError(line, "NEG/NEGU requires $X,[Y,]$Z or $X,[Y,]Z");
            return false;
        }
        uint64_t yImm = 0;
        ExprVal zOp;
        if (nOps == 2)
        {
            yImm = 0;
            zOp = ev[1];
        }
        else
        {
            if (ev[1].isReg || !_CheckByteRange(ev[1].val, line, ctx.out, "NEG Y")) return false;
            yImm = ev[1].val;
            zOp = ev[2];
        }
        uint8_t emitOp = zOp.isReg ? baseOp : (baseOp | 1U);
        if (!zOp.isReg && !_CheckByteRange(zOp.val, line, ctx.out, "NEG Z")) return false;
        return _EmitTetra(
            ctx.out, addr,
            ((uint32_t)emitOp << 24) | ((uint32_t)ev[0].val << 16) | ((uint32_t)yImm << 8) | (uint32_t)zOp.val, line);
    }

    // ---- Memory / Address instructions (supports 2-op GREG lookup or 2-op ($Y,0) or 3-op) ----
    if (info.flags & MM_OPF_MEM_ADDR)
    {
        uint8_t baseOp = op & 0xFEU;
        bool xIsImm =
            (baseOp == 0xB4 || baseOp == 0x9A || baseOp == 0x9C || baseOp == 0xB8 || baseOp == 0xBA || baseOp == 0xBC);
        if (nOps < 2 || nOps > 3)
        {
            ctx.out->AddError(line, "Memory instruction requires 2 or 3 operands");
            return false;
        }
        if (xIsImm)
        {
            if (ev[0].isReg || !_CheckByteRange(ev[0].val, line, ctx.out, "X")) return false;
        }
        else
        {
            if (!ev[0].isReg)
            {
                ctx.out->AddError(line, "First operand must be register $X");
                return false;
            }
        }

        if (nOps == 2)
        {
            if (ev[1].isReg)
            {
                return _EmitTetra(
                    ctx.out, addr,
                    ((uint32_t)(baseOp | 1U) << 24) | ((uint32_t)ev[0].val << 16) | ((uint32_t)ev[1].val << 8), line);
            }
            uint8_t baseReg = 0, off = 0;
            if (!ctx.FindGregBase(ev[1].val, &baseReg, &off))
            {
                char buf[128];
                std::snprintf(buf, sizeof(buf), "Address #%llx not within 255 bytes of any GREG base",
                                  (unsigned long long)ev[1].val);
                ctx.out->AddError(line, buf);
                return false;
            }
            return _EmitTetra(
                ctx.out, addr,
                ((uint32_t)(baseOp | 1U) << 24) | ((uint32_t)ev[0].val << 16) | ((uint32_t)baseReg << 8) | (uint32_t)off,
                line);
        }
        else
        {
            if (!ev[1].isReg)
            {
                ctx.out->AddError(line, "Base operand $Y must be a register");
                return false;
            }
            if (ev[2].isReg)
            {
                return _EmitTetra(ctx.out, addr,
                                  ((uint32_t)baseOp << 24) | ((uint32_t)ev[0].val << 16) | ((uint32_t)ev[1].val << 8) |
                                      (uint32_t)ev[2].val,
                                  line);
            }
            if (!_CheckByteRange(ev[2].val, line, ctx.out, "Z offset")) return false;
            return _EmitTetra(ctx.out, addr,
                              ((uint32_t)(baseOp | 1U) << 24) | ((uint32_t)ev[0].val << 16) | ((uint32_t)ev[1].val << 8) |
                                  (uint32_t)ev[2].val,
                              line);
        }
    }

    // ---- Pure 3-register floating ops (no immediate variant: FCMP/FUN/FEQL/FADD/FSUB/FMUL/FCMPE/FUNE/FEQLE/FDIV/FREM) ----
    if (op == 0x01 || op == 0x02 || op == 0x03 || op == 0x04 || op == 0x06 || op == 0x10 || op == 0x11 || op == 0x12 ||
        op == 0x13 || op == 0x14 || op == 0x16)
    {
        if (nOps != 3 || !ev[0].isReg || !ev[1].isReg || !ev[2].isReg)
        {
            ctx.out->AddError(line, "Floating instruction requires 3 register operands $X,$Y,$Z");
            return false;
        }
        return _EmitTetra(
            ctx.out, addr,
            ((uint32_t)op << 24) | ((uint32_t)ev[0].val << 16) | ((uint32_t)ev[1].val << 8) | (uint32_t)ev[2].val, line);
    }

    // ---- Standard 3-operand ALU/Bitwise/CondSet/Bytewise with even/odd immediate pair ----
    {
        uint8_t baseOp = op & 0xFEU;
        if (nOps != 3 || !ev[0].isReg || !ev[1].isReg)
        {
            ctx.out->AddError(line, "Instruction requires 3 operands: $X,$Y,$Z or $X,$Y,Z");
            return false;
        }
        if (ev[2].isReg)
        {
            if (op & 1U)
            {
                ctx.out->AddError(line, "Immediate opcode expects constant Z, not register");
                return false;
            }
            return _EmitTetra(
                ctx.out, addr,
                ((uint32_t)baseOp << 24) | ((uint32_t)ev[0].val << 16) | ((uint32_t)ev[1].val << 8) | (uint32_t)ev[2].val,
                line);
        }
        else
        {
            if (!_CheckByteRange(ev[2].val, line, ctx.out, "Immediate Z")) return false;
            return _EmitTetra(ctx.out, addr,
                              ((uint32_t)(baseOp | 1U) << 24) | ((uint32_t)ev[0].val << 16) | ((uint32_t)ev[1].val << 8) |
                                  (uint32_t)ev[2].val,
                              line);
        }
    }
}

static size_t _CalcDataSize(MnemonicKind kind, const char* operands)
{
    size_t unit = (kind == MK_BYTE) ? 1 : (kind == MK_WYDE) ? 2 : (kind == MK_TETRA) ? 4 : 8;
    OperandList ops;
    _SplitOperandsEx(operands, &ops, nullptr, 0, nullptr);
    size_t total = 0;
    for (int32_t i = 0; i < ops.count; ++i)
    {
        if (ops.items[i].isString)
            total += (size_t)ops.items[i].text.GetDataLength() * unit;
        else
            total += unit;
    }
    return total;
}

static bool _EmitData(AsmCtx& ctx, const ParsedLine& pl)
{
    size_t unit = (pl.kind == MK_BYTE) ? 1 : (pl.kind == MK_WYDE) ? 2 : (pl.kind == MK_TETRA) ? 4 : 8;
    OperandList ops;
    _SplitOperandsEx(pl.operands.GetStr(), &ops, nullptr, 0, nullptr);
    if (ops.count == 0)
    {
        ctx.out->AddError(pl.lineNum, "Data directive requires at least one operand");
        return false;
    }

    uint64_t addr = pl.addr;
    bool allowFloat = (pl.kind == MK_OCTA);
    for (int32_t i = 0; i < ops.count; ++i)
    {
        if (ops.items[i].isString)
        {
            const char* s = ops.items[i].text.GetStr();
            int32_t slen = ops.items[i].text.GetDataLength();
            for (int32_t k = 0; k < slen; ++k)
            {
                uint8_t buf[8];
                std::memset(buf, 0, sizeof(buf));
                buf[unit - 1] = (uint8_t)s[k];
                if (!ctx.out->EmitBytes(addr, buf, unit)) return false;
                addr += unit;
            }
        }
        else
        {
            ExprVal ev = _EvalExpr(&ctx, ops.items[i].text.GetStr(), allowFloat);
            if (!ev.ok)
            {
                ctx.out->AddError(pl.lineNum, ev.err.GetStr());
                return false;
            }
            if (ev.isReg)
            {
                ctx.out->AddError(pl.lineNum, "Register not allowed in data directive");
                return false;
            }
            uint8_t buf[8];
            for (size_t b = 0; b < unit; ++b)
            {
                buf[b] = (uint8_t)((ev.val >> ((unit - 1 - b) * 8)) & 0xFFULL);
            }
            if (!ctx.out->EmitBytes(addr, buf, unit)) return false;
            addr += unit;
        }
    }
    return true;
}

}  // namespace

bool MMAssembler::Assemble(const char* source, MMAsmResult& outResult)
{
    outResult.Clear();
    if (!source)
    {
        outResult.AddError(1, "Null source");
        return false;
    }

    AsmCtx ctx(&outResult);
    ctx.SeedPredefined();

    // Split source into physical lines and TAOCP ';' sub-statements (handles \r\n and \n in O(N))
    const char* p = source;
    int32_t lineNum = 1;
    while (*p != 0)
    {
        const char* start = p;
        while (*p != 0 && *p != '\n')
            ++p;
        int32_t len = (int32_t)(p - start);
        if (len > 0 && start[len - 1] == '\r') --len;
        if (*p == '\n') ++p;

        MMString raw(start, len);
        const char* seg = raw.GetStr();
        int32_t subGuard = 0;
        while (seg && subGuard < 128)
        {
            if (!_GrowArray(&ctx.lines, &ctx.lineCap, ctx.lineCount, kMaxLines))
            {
                outResult.AddError(lineNum, "Source exceeds maximum line limit");
                return false;
            }
            const char* nextSeg = nullptr;
            _ParseSourceLine(seg, lineNum, ctx.lines[ctx.lineCount], &nextSeg);
            ++ctx.lineCount;
            if (!nextSeg) break;
            // Skip whitespace after ';' and stop if empty/comment
            while (*nextSeg == ' ' || *nextSeg == '\t')
                ++nextSeg;
            if (*nextSeg == 0 || *nextSeg == '%') break;
            seg = nextSeg;
            ++subGuard;
        }
        ++lineNum;
    }

    // ---- PASS 1: Addresses, Labels, Local Definitions, IS, LOC, GREG, PREFIX ----
    ctx.pass2 = false;
    ctx.curLoc = 0x100ULL;
    ctx.curPrefix = ":";
    bool inBspec = false;
    bool hasFirstInstr = false;
    uint64_t firstInstrAddr = 0x100ULL;

    for (int32_t i = 0; i < ctx.lineCount; ++i)
    {
        ParsedLine& pl = ctx.lines[i];
        ctx.curLineIdx = i;
        pl.prefix = ctx.curPrefix;

        if (pl.kind == MK_BSPEC)
        {
            inBspec = true;
            pl.inBspec = true;
            continue;
        }
        if (pl.kind == MK_ESPEC)
        {
            inBspec = false;
            pl.inBspec = true;
            continue;
        }
        if (inBspec)
        {
            pl.inBspec = true;
            continue;
        }

        if (pl.op.IsEmpty() && pl.label.IsEmpty()) continue;

        // Label-only line
        if (pl.op.IsEmpty())
        {
            pl.addr = ctx.curLoc;
            if (_IsLocalDefLabel(pl.label.GetStr()))
            {
                int32_t d = pl.label[0] - '0';
                if (_GrowArray(&ctx.localDefs[d], &ctx.localCap[d], ctx.localCount[d], kMaxLocalDef))
                {
                    ctx.localDefs[d][ctx.localCount[d]].lineIdx = i;
                    ctx.localDefs[d][ctx.localCount[d]].addr = ctx.curLoc;
                    ++ctx.localCount[d];
                }
            }
            else
            {
                MMString q = ctx.QualifySym(pl.label.GetStr());
                outResult.AddSymbol(q.GetStr(), ctx.curLoc, false, false, pl.lineNum);
            }
            continue;
        }

        if (pl.kind == MK_PREFIX)
        {
            OperandToken ops[2];
            int32_t n = _SplitOperands(pl.operands.GetStr(), ops, 2);
            if (n != 1 || ops[0].isString)
            {
                outResult.AddError(pl.lineNum, "PREFIX requires a symbol operand");
                continue;
            }
            MMString sym = ops[0].text;
            if (sym == ":")
            {
                ctx.curPrefix = ":";
            }
            else if (sym[0] == ':')
            {
                ctx.curPrefix = sym;
                if (ctx.curPrefix[ctx.curPrefix.GetDataLength() - 1] != ':') ctx.curPrefix.Append(":");
            }
            else
            {
                ctx.curPrefix.Append(sym);
                if (ctx.curPrefix[ctx.curPrefix.GetDataLength() - 1] != ':') ctx.curPrefix.Append(":");
            }
            continue;
        }

        if (pl.kind == MK_IS)
        {
            pl.addr = ctx.curLoc;
            if (pl.label.IsEmpty())
            {
                outResult.AddError(pl.lineNum, "IS directive requires a label");
                continue;
            }
            OperandToken ops[2];
            int32_t n = _SplitOperands(pl.operands.GetStr(), ops, 2);
            if (n != 1 || ops[0].isString)
            {
                outResult.AddError(pl.lineNum, "IS requires 1 expression operand");
                continue;
            }
            // Try strict resolution first; defer forward references to Pass 1.5!
            ctx.pass2 = true;
            ExprVal ev = _EvalExpr(&ctx, ops[0].text.GetStr());
            ctx.pass2 = false;
            if (ev.ok)
            {
                MMString q = ctx.QualifySym(pl.label.GetStr());
                outResult.AddSymbol(q.GetStr(), ev.val, ev.isReg, false, pl.lineNum);
                pl.gregIndex = 1;  // mark resolved
            }
            else
            {
                pl.gregIndex = 0;  // mark deferred for Pass 1.5
            }
            continue;
        }

        if (pl.kind == MK_LOC)
        {
            // Per TAOCP: label on LOC receives the OLD @ before changing @
            if (!pl.label.IsEmpty())
            {
                if (_IsLocalDefLabel(pl.label.GetStr()))
                {
                    int32_t d = pl.label[0] - '0';
                    if (_GrowArray(&ctx.localDefs[d], &ctx.localCap[d], ctx.localCount[d], kMaxLocalDef))
                    {
                        ctx.localDefs[d][ctx.localCount[d]].lineIdx = i;
                        ctx.localDefs[d][ctx.localCount[d]].addr = ctx.curLoc;
                        ++ctx.localCount[d];
                    }
                }
                else
                {
                    MMString q = ctx.QualifySym(pl.label.GetStr());
                    outResult.AddSymbol(q.GetStr(), ctx.curLoc, false, false, pl.lineNum);
                }
            }
            OperandToken ops[2];
            int32_t n = _SplitOperands(pl.operands.GetStr(), ops, 2);
            if (n != 1 || ops[0].isString)
            {
                outResult.AddError(pl.lineNum, "LOC requires 1 address expression");
                continue;
            }
            ExprVal ev = _EvalExpr(&ctx, ops[0].text.GetStr());
            if (!ev.ok || ev.isReg)
            {
                outResult.AddError(pl.lineNum, ev.ok ? "LOC cannot take a register" : ev.err.GetStr());
                continue;
            }
            ctx.curLoc = ev.val;
            pl.addr = ctx.curLoc;
            continue;
        }

        if (pl.kind == MK_GREG)
        {
            if (ctx.nextGreg <= 32)
            {
                outResult.AddError(pl.lineNum, "Too many GREG directives (rG cannot drop below 32)");
                continue;
            }
            --ctx.nextGreg;
            uint8_t gReg = ctx.nextGreg;
            pl.addr = ctx.curLoc;
            if (!pl.label.IsEmpty())
            {
                MMString q = ctx.QualifySym(pl.label.GetStr());
                outResult.AddSymbol(q.GetStr(), (uint64_t)gReg, true, false, pl.lineNum);
            }
            int32_t gIdx = ctx.gregCount++;
            pl.gregIndex = gIdx;
            ctx.gregs[gIdx].regNum = gReg;
            ctx.gregs[gIdx].lineIdx = i;
            ctx.gregs[gIdx].baseVal = 0ULL;
            ctx.gregs[gIdx].resolved = false;

            OperandToken ops[2];
            int32_t n = _SplitOperands(pl.operands.GetStr(), ops, 2);
            if (n == 0)
            {
                ctx.gregs[gIdx].baseVal = 0ULL;
                ctx.gregs[gIdx].resolved = true;
            }
            else if (n == 1 && !ops[0].isString)
            {
                ExprVal ev = _EvalExpr(&ctx, ops[0].text.GetStr());
                if (ev.ok && !ev.isReg)
                {
                    ctx.gregs[gIdx].baseVal = ev.val;
                    ctx.gregs[gIdx].resolved = true;
                }
            }
            continue;
        }

        if (pl.kind == MK_LOCAL)
        {
            continue;
        }

        if (pl.kind == MK_UNKNOWN)
        {
            MMString msg = MMString("Unknown opcode or directive: ") + pl.op;
            outResult.AddError(pl.lineNum, msg.GetStr());
            continue;
        }

        // Alignment for data or instruction
        if (pl.kind == MK_WYDE)
            ctx.curLoc = (ctx.curLoc + 1ULL) & ~1ULL;
        else if (pl.kind == MK_TETRA || pl.kind == MK_SET || pl.kind == MK_LDA || pl.kind == MK_OPCODE)
            ctx.curLoc = (ctx.curLoc + 3ULL) & ~3ULL;
        else if (pl.kind == MK_OCTA)
            ctx.curLoc = (ctx.curLoc + 7ULL) & ~7ULL;

        pl.addr = ctx.curLoc;

        if (!pl.label.IsEmpty())
        {
            if (_IsLocalDefLabel(pl.label.GetStr()))
            {
                int32_t d = pl.label[0] - '0';
                if (_GrowArray(&ctx.localDefs[d], &ctx.localCap[d], ctx.localCount[d], kMaxLocalDef))
                {
                    ctx.localDefs[d][ctx.localCount[d]].lineIdx = i;
                    ctx.localDefs[d][ctx.localCount[d]].addr = ctx.curLoc;
                    ++ctx.localCount[d];
                }
            }
            else
            {
                MMString q = ctx.QualifySym(pl.label.GetStr());
                outResult.AddSymbol(q.GetStr(), ctx.curLoc, false, false, pl.lineNum);
            }
        }

        if (pl.kind == MK_BYTE || pl.kind == MK_WYDE || pl.kind == MK_TETRA || pl.kind == MK_OCTA)
        {
            ctx.curLoc += (uint64_t)_CalcDataSize(pl.kind, pl.operands.GetStr());
        }
        else
        {
            if (!hasFirstInstr)
            {
                hasFirstInstr = true;
                firstInstrAddr = ctx.curLoc;
            }
            ctx.curLoc += 4ULL;
        }
    }

    // ---- PASS 1.5: Fixed-point resolution of forward-referenced / chained IS directives ----
    ctx.pass2 = true;
    for (int32_t round = 0; round < 8; ++round)
    {
        bool anyPending = false;
        bool anyProgress = false;
        for (int32_t i = 0; i < ctx.lineCount; ++i)
        {
            ParsedLine& pl = ctx.lines[i];
            if (pl.inBspec || pl.kind != MK_IS || pl.gregIndex != 0 || pl.label.IsEmpty()) continue;
            anyPending = true;
            ctx.curLineIdx = i;
            ctx.curLoc = pl.addr;
            ctx.curPrefix = pl.prefix;
            OperandToken ops[2];
            int32_t n = _SplitOperands(pl.operands.GetStr(), ops, 2);
            if (n != 1 || ops[0].isString)
            {
                pl.gregIndex = 1;
                continue;
            }
            ExprVal ev = _EvalExpr(&ctx, ops[0].text.GetStr());
            if (ev.ok)
            {
                MMString q = ctx.QualifySym(pl.label.GetStr());
                outResult.AddSymbol(q.GetStr(), ev.val, ev.isReg, false, pl.lineNum);
                pl.gregIndex = 1;
                anyProgress = true;
            }
        }
        if (!anyPending || !anyProgress) break;
    }
    // Report errors for any IS directives still unresolved
    for (int32_t i = 0; i < ctx.lineCount; ++i)
    {
        const ParsedLine& pl = ctx.lines[i];
        if (pl.inBspec || pl.kind != MK_IS || pl.gregIndex != 0 || pl.label.IsEmpty()) continue;
        ctx.curLineIdx = i;
        ctx.curLoc = pl.addr;
        ctx.curPrefix = pl.prefix;
        OperandToken ops[2];
        int32_t n = _SplitOperands(pl.operands.GetStr(), ops, 2);
        if (n == 1 && !ops[0].isString)
        {
            ExprVal ev = _EvalExpr(&ctx, ops[0].text.GetStr());
            outResult.AddError(pl.lineNum, ev.ok ? "Failed to resolve IS directive" : ev.err.GetStr());
        }
    }

    // ---- PASS 2: Finalize GREG expressions & emit machine code + data ----
    ctx.pass2 = true;
    outResult.globalThreshold = ctx.nextGreg;

    for (int32_t g = 0; g < ctx.gregCount; ++g)
    {
        const ParsedLine& pl = ctx.lines[ctx.gregs[g].lineIdx];
        ctx.curLineIdx = ctx.gregs[g].lineIdx;
        ctx.curLoc = pl.addr;
        ctx.curPrefix = pl.prefix;

        OperandToken ops[2];
        int32_t n = _SplitOperands(pl.operands.GetStr(), ops, 2);
        uint64_t val = 0ULL;
        if (n >= 1)
        {
            ExprVal ev = _EvalExpr(&ctx, ops[0].text.GetStr(), true);
            if (!ev.ok || ev.isReg)
            {
                outResult.AddError(pl.lineNum, ev.ok ? "GREG initializer cannot be a register" : ev.err.GetStr());
                continue;
            }
            val = ev.val;
        }
        ctx.gregs[g].baseVal = val;
        ctx.gregs[g].resolved = true;
        outResult.AddGreg(ctx.gregs[g].regNum, val, pl.lineNum);
    }

    for (int32_t i = 0; i < ctx.lineCount; ++i)
    {
        const ParsedLine& pl = ctx.lines[i];
        if (pl.inBspec || pl.op.IsEmpty()) continue;
        if (pl.kind == MK_LOC || pl.kind == MK_IS || pl.kind == MK_GREG || pl.kind == MK_LOCAL ||
            pl.kind == MK_PREFIX || pl.kind == MK_UNKNOWN)
        {
            continue;
        }

        ctx.curLineIdx = i;
        ctx.curLoc = pl.addr;
        ctx.curPrefix = pl.prefix;

        if (pl.kind == MK_BYTE || pl.kind == MK_WYDE || pl.kind == MK_TETRA || pl.kind == MK_OCTA)
        {
            _EmitData(ctx, pl);
        }
        else
        {
            _AssembleInstruction(ctx, pl);
        }
    }

    // Resolve entry point (:Main if defined, else first instruction)
    uint64_t mainAddr = 0ULL;
    bool mainIsReg = false;
    if (outResult.FindSymbol(":Main", &mainAddr, &mainIsReg) && !mainIsReg)
    {
        outResult.entryPoint = mainAddr;
    }
    else if (hasFirstInstr)
    {
        outResult.entryPoint = firstInstrAddr;
    }
    else
    {
        outResult.entryPoint = 0x100ULL;
    }

    outResult.ok = (outResult.ErrorCount() == 0);
    return outResult.ok;
}
