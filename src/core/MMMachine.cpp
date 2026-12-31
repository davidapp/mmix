//
//  MMMachine.cpp - Complete TAOCP MMIX Virtual Machine implementation.
//

#include "MMTypes.h"
#include "MMMachine.h"
namespace
{
static const uint64_t kSignBit64 = 0x8000000000000000ULL;

static bool _EvalCond(uint8_t condCode, uint64_t val)
{
    int64_t sv = (int64_t)val;
    switch (condCode & 7U)
    {
        case 0:
            return sv < 0;  // N
        case 1:
            return sv == 0;  // Z
        case 2:
            return sv > 0;  // P
        case 3:
            return (val & 1ULL) != 0;  // OD
        case 4:
            return sv >= 0;  // NN
        case 5:
            return sv != 0;  // NZ
        case 6:
            return sv <= 0;  // NP
        case 7:
            return (val & 1ULL) == 0;  // EV
    }
    return false;
}

static uint64_t _TripHandlerForExc(uint32_t exc)
{
    if (exc & MM_EXC_D) return 0x10ULL;
    if (exc & MM_EXC_V) return 0x20ULL;
    if (exc & MM_EXC_W) return 0x30ULL;
    if (exc & MM_EXC_I) return 0x40ULL;
    if (exc & MM_EXC_O) return 0x50ULL;
    if (exc & MM_EXC_U) return 0x60ULL;
    if (exc & MM_EXC_Z) return 0x70ULL;
    if (exc & MM_EXC_X) return 0x80ULL;
    return 0x00ULL;
}

}  // namespace

MMMachine::MMMachine()
    : m_pc(0x100ULL),
      m_state(MM_STATE_READY),
      m_exitCode(0),
      m_steps(0),
      m_mems(0),
      m_oops(0),
      m_callDepth(0),
      m_changedSpecialBits(0),
      m_traceHead(0),
      m_traceCount(0),
      m_undoEnabled(true),
      m_undoRing(nullptr),
      m_activeUndo(nullptr),
      m_undoHead(0),
      m_undoCount(0),
      m_callStackDepth(0),
      m_profile(nullptr),
      m_bpCount(0),
      m_watchHitAddr(0ULL),
      m_stdinPos(0)
{
    Reset(false);
}

MMMachine::~MMMachine()
{
    _FreeUndoRing();
    delete[] m_profile;
    m_profile = nullptr;
}

void MMMachine::_FreeUndoRing()
{
    m_activeUndo = nullptr;
    m_mem.SetUndoHook(nullptr, nullptr);
    if (m_undoRing)
    {
        for (int32_t i = 0; i < kUndoCap; ++i)
        {
            delete[] m_undoRing[i].deltas;
            m_undoRing[i].deltas = nullptr;
            m_undoRing[i].deltaCount = 0;
            m_undoRing[i].deltaCap = 0;
            delete[] m_undoRing[i].fullG;
            m_undoRing[i].fullG = nullptr;
            delete[] m_undoRing[i].fullL;
            m_undoRing[i].fullL = nullptr;
        }
        delete[] m_undoRing;
        m_undoRing = nullptr;
    }
    m_undoHead = 0;
    m_undoCount = 0;
}

void MMMachine::ClearUndoHistory()
{
    m_activeUndo = nullptr;
    m_mem.SetUndoHook(nullptr, nullptr);
    m_undoHead = 0;
    m_undoCount = 0;
}

void MMMachine::Reset(bool keepBreakpoints)
{
    ClearUndoHistory();
    m_mem.Clear();
    std::memset(m_g, 0, sizeof(m_g));
    std::memset(m_l, 0, sizeof(m_l));
    std::memset(m_s, 0, sizeof(m_s));

    // Standard TAOCP MMIX startup register values
    m_s[MM_rG] = 255ULL;
    m_s[MM_rL] = 0ULL;
    m_s[MM_rO] = MM_STACK_SEGMENT;
    m_s[MM_rS] = MM_STACK_SEGMENT;
    m_s[MM_rN] = 0x0000000100000001ULL;  // Version 1, build 1
    m_s[MM_rT] = 0x8000000500000000ULL;
    m_s[MM_rTT] = 0x8000000600000000ULL;
    m_s[MM_rK] = ~0ULL;

    m_pc = 0x100ULL;
    m_state = MM_STATE_READY;
    m_lastError = "";
    m_breakReason = "";
    m_watchHitAddr = 0ULL;
    m_exitCode = 0;

    m_steps = 0;
    m_mems = 0;
    m_oops = 0;
    m_callDepth = 0;
    m_callStackDepth = 0;
    if (m_profile)
    {
        std::memset(m_profile, 0, sizeof(MMProfileSlot) * (size_t)kProfileCap);
    }

    _ClearChangeMasks();
    m_traceHead = 0;
    m_traceCount = 0;
    for (int32_t i = 0; i < kTraceCap; ++i)
    {
        m_trace[i].stepNum = 0;
        m_trace[i].pc = 0;
        m_trace[i].tetra = 0;
        m_trace[i].disasm = "";
        m_trace[i].disasmValid = false;
        m_trace[i].resultVal = 0;
        m_trace[i].destReg = -1;
    }

    if (!keepBreakpoints)
    {
        m_bpCount = 0;
        m_mem.ClearWatchpoints();
    }

    m_stdinPos = 0;
    m_stdout = "";
    m_stderr = "";

    for (int32_t i = 0; i < kMaxVfsFiles; ++i)
    {
        m_vfs[i].open = false;
        m_vfs[i].mode = 0;
        m_vfs[i].name = "";
        m_vfs[i].content = MMBuffer();
        m_vfs[i].pos = 0;
        m_vfsStorage[i].used = false;
        m_vfsStorage[i].name = "";
        m_vfsStorage[i].data = MMBuffer();
    }
}

void MMMachine::_MarkRegChanged(uint8_t idx)
{
    m_changedRegBits[idx >> 6] |= (1ULL << (idx & 63U));
}

void MMMachine::_MarkSpecialChanged(MMSpecialReg reg)
{
    m_changedSpecialBits |= (1U << (uint32_t)reg);
}

void MMMachine::_ClearChangeMasks()
{
    m_changedRegBits[0] = 0;
    m_changedRegBits[1] = 0;
    m_changedRegBits[2] = 0;
    m_changedRegBits[3] = 0;
    m_changedSpecialBits = 0;
}

bool MMMachine::WasRegChanged(uint8_t idx) const
{
    return (m_changedRegBits[idx >> 6] & (1ULL << (idx & 63U))) != 0ULL;
}

bool MMMachine::WasSpecialChanged(MMSpecialReg reg) const
{
    return (m_changedSpecialBits & (1U << (uint32_t)reg)) != 0U;
}

uint64_t MMMachine::ReadReg(uint8_t idx) const
{
    if ((uint64_t)idx >= m_s[MM_rG])
    {
        return m_g[idx];
    }
    if ((uint64_t)idx < m_s[MM_rL])
    {
        uint64_t alpha = m_s[MM_rO] >> 3;
        return m_l[(alpha + (uint64_t)idx) & 255U];
    }
    // Marginal register (rL <= idx < rG) always reads as 0
    return 0ULL;
}

bool MMMachine::_StackStore()
{
    uint64_t beta = m_s[MM_rS] >> 3;
    uint64_t val = m_l[beta & 255U];
    if (!m_mem.WriteOcta(m_s[MM_rS], val))
    {
        _SetError("Register stack memory page limit exceeded on stack store");
        return false;
    }
    m_s[MM_rS] += 8ULL;
    ++m_mems;
    _MarkSpecialChanged(MM_rS);
    return true;
}

bool MMMachine::_StackLoad()
{
    if (m_s[MM_rS] < 8ULL)
    {
        _SetError("Register stack pointer underflow on stack load");
        return false;
    }
    m_s[MM_rS] -= 8ULL;
    uint64_t beta = m_s[MM_rS] >> 3;
    m_l[beta & 255U] = m_mem.ReadOcta(m_s[MM_rS]);
    ++m_mems;
    _MarkSpecialChanged(MM_rS);
    return true;
}

bool MMMachine::WriteReg(uint8_t idx, uint64_t val)
{
    _MarkRegChanged(idx);
    if ((uint64_t)idx >= m_s[MM_rG])
    {
        _RecordRegUndo(1, idx, m_g[idx]);
        m_g[idx] = val;
        return true;
    }
    if (m_s[MM_rL] <= (uint64_t)idx)
    {
        // Marginal promotion may zero-fill multiple slots or spill ring; capture full reg file once!
        if (m_activeUndo && !m_activeUndo->hasFullRegs)
        {
            _UpgradeUndoToFullRegs(m_activeUndo);
        }
        while (m_s[MM_rL] <= (uint64_t)idx)
        {
            uint64_t alpha = m_s[MM_rO] >> 3;
            uint64_t beta = m_s[MM_rS] >> 3;
            uint64_t gamma = alpha + m_s[MM_rL];
            if (gamma - beta >= 256ULL)
            {
                if (!_StackStore()) return false;
            }
            m_l[gamma & 255U] = 0ULL;
            ++m_s[MM_rL];
            _MarkSpecialChanged(MM_rL);
        }
    }
    uint64_t alpha = m_s[MM_rO] >> 3;
    uint8_t slot = (uint8_t)((alpha + (uint64_t)idx) & 255U);
    _RecordRegUndo(2, slot, m_l[slot]);
    m_l[slot] = val;
    return true;
}

void MMMachine::WriteGlobalInit(uint8_t idx, uint64_t val)
{
    m_g[idx] = val;
}

void MMMachine::SetSpecialInit(MMSpecialReg reg, uint64_t val)
{
    if (reg == MM_rG)
    {
        if (val < 32ULL) val = 32ULL;
        if (val > 255ULL) val = 255ULL;
    }
    else if (reg == MM_rL)
    {
        if (val > m_s[MM_rG]) val = m_s[MM_rG];
    }
    m_s[(uint8_t)reg] = val;
}

bool MMMachine::InitCommandLineArgs(const char* argLine, const char* progName)
{
    static const int32_t kMaxArgs = 32;
    MMString tokens[kMaxArgs];
    int32_t argc = 0;

    tokens[argc++] = (progName && progName[0]) ? progName : "mmix";

    if (argLine)
    {
        const char* p = argLine;
        while (*p && argc < kMaxArgs)
        {
            while (*p == ' ' || *p == '\t' || *p == '\r' || *p == '\n')
                ++p;
            if (!*p) break;

            MMString tok;
            while (*p && *p != ' ' && *p != '\t' && *p != '\r' && *p != '\n')
            {
                if (*p == '"' || *p == '\'')
                {
                    char q = *p++;
                    while (*p && *p != q)
                    {
                        if (q == '"' && *p == '\\' && p[1] != '\0')
                        {
                            ++p;
                        }
                        char ch = *p++;
                        tok.Append(&ch, 1);
                    }
                    if (*p == q) ++p;
                }
                else
                {
                    char ch = *p++;
                    tok.Append(&ch, 1);
                }
            }
            tokens[argc++] = tok;
        }
    }

    uint64_t argvTable = MM_POOL_SEGMENT;
    uint64_t strCursor = argvTable + (uint64_t)(argc + 1) * 8ULL;

    for (int32_t i = 0; i < argc; ++i)
    {
        if (!m_mem.WriteOcta(argvTable + (uint64_t)i * 8ULL, strCursor)) return false;
        size_t len = (size_t)tokens[i].GetDataLength();
        if (len > 0)
        {
            if (!m_mem.WriteBytes(strCursor, (const uint8_t*)tokens[i].GetStr(), len)) return false;
        }
        if (!m_mem.WriteByte(strCursor + (uint64_t)len, 0)) return false;
        strCursor += (uint64_t)(len + 1);
    }
    if (!m_mem.WriteOcta(argvTable + (uint64_t)argc * 8ULL, 0ULL)) return false;

    if (!WriteReg(0, (uint64_t)argc)) return false;
    if (!WriteReg(1, argvTable)) return false;
    _ClearChangeMasks();
    m_mem.ClearLastWrite();
    return true;
}

bool MMMachine::EditReg(uint8_t idx, uint64_t val)
{
    return WriteReg(idx, val);
}

bool MMMachine::EditSpecial(MMSpecialReg reg, uint64_t val)
{
    uint8_t r = (uint8_t)reg;
    if (r >= 32) return false;
    // Reject hardware/ring-invariant read-only special registers
    if (reg == MM_rC || reg == MM_rN || reg == MM_rO || reg == MM_rS) return false;
    if (reg == MM_rA)
    {
        if (val >= 0x40000ULL) return false;
    }
    else if (reg == MM_rG)
    {
        if (val < 32ULL || val > 255ULL || val < m_s[MM_rL]) return false;
    }
    else if (reg == MM_rL)
    {
        if (val > m_s[MM_rG]) return false;
        while (m_s[MM_rL] < val)
        {
            uint64_t alpha = m_s[MM_rO] >> 3;
            uint64_t beta = m_s[MM_rS] >> 3;
            uint64_t gamma = alpha + m_s[MM_rL];
            if (gamma - beta >= 256ULL)
            {
                if (!_StackStore()) return false;
            }
            m_l[gamma & 255U] = 0ULL;
            ++m_s[MM_rL];
        }
    }
    m_s[r] = val;
    _MarkSpecialChanged(reg);
    return true;
}

bool MMMachine::EditMemoryByte(uint64_t addr, uint8_t val)
{
    return m_mem.WriteByte(addr, val);
}

void MMMachine::_SetError(const char* msg)
{
    m_state = MM_STATE_ERROR;
    m_lastError = msg ? msg : "Execution error";
}

void MMMachine::_RecordTrace(uint64_t pc, uint32_t tetra, int32_t destReg, uint64_t resultVal)
{
    MMTraceEntry& e = m_trace[m_traceHead];
    e.stepNum = m_steps;
    e.pc = pc;
    e.tetra = tetra;
    e.disasmValid = false;
    e.destReg = destReg;
    e.resultVal = resultVal;
    m_traceHead = (m_traceHead + 1) % kTraceCap;
    if (m_traceCount < kTraceCap) ++m_traceCount;
}

const MMTraceEntry* MMMachine::GetTraceEntry(int32_t chronologicalIdx) const
{
    if (chronologicalIdx < 0 || chronologicalIdx >= m_traceCount) return nullptr;
    int32_t start = (m_traceCount < kTraceCap) ? 0 : m_traceHead;
    int32_t slot = (start + chronologicalIdx) % kTraceCap;
    const MMTraceEntry& e = m_trace[slot];
    if (!e.disasmValid)
    {
        e.disasm = MMOpcodes::Disassemble(e.pc, e.tetra);
        e.disasmValid = true;
    }
    return &e;
}

void MMMachine::ClearBreakpoints()
{
    m_bpCount = 0;
}

bool MMMachine::AddBreakpoint(uint64_t addr)
{
    uint64_t aligned = addr & ~3ULL;
    if (HasBreakpoint(aligned)) return true;
    if (m_bpCount >= kMaxBreakpoints) return false;
    m_breakpoints[m_bpCount++] = aligned;
    return true;
}

bool MMMachine::RemoveBreakpoint(uint64_t addr)
{
    uint64_t aligned = addr & ~3ULL;
    for (int32_t i = 0; i < m_bpCount; ++i)
    {
        if (m_breakpoints[i] == aligned)
        {
            for (int32_t j = i; j + 1 < m_bpCount; ++j)
            {
                m_breakpoints[j] = m_breakpoints[j + 1];
            }
            --m_bpCount;
            return true;
        }
    }
    return false;
}

bool MMMachine::HasBreakpoint(uint64_t addr) const
{
    uint64_t aligned = addr & ~3ULL;
    for (int32_t i = 0; i < m_bpCount; ++i)
    {
        if (m_breakpoints[i] == aligned) return true;
    }
    return false;
}

void MMMachine::SetStdIn(const char* text)
{
    m_stdin = text ? text : "";
    m_stdinPos = 0;
}

void MMMachine::ClearConsole()
{
    m_stdout = "";
    m_stderr = "";
}

void MMMachine::_AppendOutput(MMString& dst, const char* data, size_t len)
{
    if (!data || len == 0) return;
    size_t cur = (size_t)dst.GetDataLength();
    if (cur >= kMaxOutputBytes) return;
    size_t avail = kMaxOutputBytes - cur;
    if (len > avail) len = avail;
    dst.Append(data, (int32_t)len);
}

MMString MMMachine::_ReadGuestCString(uint64_t addr, size_t maxLen) const
{
    MMString out;
    for (size_t i = 0; i < maxLen; ++i)
    {
        uint8_t b = m_mem.ReadByte(addr + (uint64_t)i);
        if (b == 0) break;
        char c = (char)b;
        out.Append(&c, 1);
    }
    return out;
}

int32_t MMMachine::_FindVfsByName(const char* name) const
{
    if (!name || name[0] == 0) return -1;
    for (int32_t i = 0; i < kMaxVfsFiles; ++i)
    {
        if (m_vfsStorage[i].used && std::strcmp(m_vfsStorage[i].name.GetStr(), name) == 0)
        {
            return i;
        }
    }
    return -1;
}

bool MMMachine::_HandleTrap(uint8_t x, uint8_t y, uint8_t z)
{
    if (x != 0)
    {
        // Non-zero X is undefined in standard user MMIX simulator; record trap registers and halt cleanly
        m_s[MM_rWW] = m_pc;
        m_s[MM_rBB] = m_g[255];
        _SetError("Unsupported non-zero TRAP X operand");
        return false;
    }

    uint64_t arg = m_g[255];

    switch (y)
    {
        case 0:  // Halt
        {
            m_exitCode = (int64_t)m_g[255];
            m_state = MM_STATE_HALTED;
            return true;
        }
        case 1:  // Fopen(handle=z, $255 -> {namePtr, mode})
        {
            if (z < 3 || z >= kMaxVfsFiles)
            {
                m_g[255] = (uint64_t)(int64_t)(-1);
                _MarkRegChanged(255);
                return true;
            }
            uint64_t namePtr = m_mem.ReadOcta(arg);
            uint64_t mode = m_mem.ReadOcta(arg + 8ULL);
            MMString fname = _ReadGuestCString(namePtr, 256);
            if (fname.IsEmpty() || mode > 4ULL)
            {
                m_g[255] = (uint64_t)(int64_t)(-1);
                _MarkRegChanged(255);
                return true;
            }
            VfsFile& vf = m_vfs[z];
            vf.open = false;
            vf.content = MMBuffer();
            vf.pos = 0;
            vf.name = fname;
            vf.mode = (int32_t)mode;

            int32_t slot = _FindVfsByName(fname.GetStr());
            if (mode == 0 || mode == 2)  // TextRead / BinaryRead
            {
                if (slot < 0)
                {
                    m_g[255] = (uint64_t)(int64_t)(-1);
                    _MarkRegChanged(255);
                    return true;
                }
                size_t sz = m_vfsStorage[slot].data.GetSize();
                if (sz > 0)
                {
                    MMBuffer copy((uint32_t)sz);
                    if (copy.GetSize() != sz)
                    {
                        m_g[255] = (uint64_t)(int64_t)(-1);
                        _MarkRegChanged(255);
                        return true;
                    }
                    std::memcpy(copy.GetBuf(), m_vfsStorage[slot].data.GetBuf(), sz);
                    vf.content = copy;
                }
                vf.open = true;
            }
            else if (mode == 1 || mode == 3)  // TextWrite / BinaryWrite (truncate/create)
            {
                vf.open = true;
                if (slot < 0)
                {
                    for (int32_t i = 0; i < kMaxVfsFiles; ++i)
                    {
                        if (!m_vfsStorage[i].used)
                        {
                            m_vfsStorage[i].used = true;
                            m_vfsStorage[i].name = fname;
                            m_vfsStorage[i].data = MMBuffer();
                            break;
                        }
                    }
                }
                else
                {
                    m_vfsStorage[slot].data = MMBuffer();
                }
            }
            else  // BinaryReadWrite (4)
            {
                if (slot >= 0)
                {
                    size_t sz = m_vfsStorage[slot].data.GetSize();
                    if (sz > 0)
                    {
                        MMBuffer copy((uint32_t)sz);
                        if (copy.GetSize() == sz)
                        {
                            std::memcpy(copy.GetBuf(), m_vfsStorage[slot].data.GetBuf(), sz);
                            vf.content = copy;
                        }
                    }
                }
                else
                {
                    for (int32_t i = 0; i < kMaxVfsFiles; ++i)
                    {
                        if (!m_vfsStorage[i].used)
                        {
                            m_vfsStorage[i].used = true;
                            m_vfsStorage[i].name = fname;
                            m_vfsStorage[i].data = MMBuffer();
                            break;
                        }
                    }
                }
                vf.open = true;
            }
            m_g[255] = 0ULL;
            _MarkRegChanged(255);
            return true;
        }
        case 2:  // Fclose(handle=z)
        {
            if (z < 3 || z >= kMaxVfsFiles || !m_vfs[z].open)
            {
                m_g[255] = (uint64_t)(int64_t)(-1);
                _MarkRegChanged(255);
                return true;
            }
            VfsFile& vf = m_vfs[z];
            if (vf.mode == 1 || vf.mode == 3 || vf.mode == 4)
            {
                int32_t slot = _FindVfsByName(vf.name.GetStr());
                if (slot >= 0)
                {
                    size_t sz = vf.content.GetSize();
                    if (sz > 0)
                    {
                        MMBuffer copy((uint32_t)sz);
                        if (copy.GetSize() == sz)
                        {
                            std::memcpy(copy.GetBuf(), vf.content.GetBuf(), sz);
                            m_vfsStorage[slot].data = copy;
                        }
                    }
                    else
                    {
                        m_vfsStorage[slot].data = MMBuffer();
                    }
                }
            }
            vf.open = false;
            vf.content = MMBuffer();
            vf.pos = 0;
            m_g[255] = 0ULL;
            _MarkRegChanged(255);
            return true;
        }
        case 3:  // Fread(handle=z, $255 -> {bufPtr, size})
        {
            uint64_t bufPtr = m_mem.ReadOcta(arg);
            uint64_t reqSz = m_mem.ReadOcta(arg + 8ULL);
            if (reqSz > 65536ULL) reqSz = 65536ULL;
            size_t nRead = 0;

            if (z == 0)  // StdIn
            {
                size_t total = (size_t)m_stdin.GetDataLength();
                size_t avail = (m_stdinPos < total) ? (total - m_stdinPos) : 0;
                nRead = ((size_t)reqSz < avail) ? (size_t)reqSz : avail;
                if (nRead > 0)
                {
                    if (!m_mem.WriteBytes(bufPtr, (const uint8_t*)(m_stdin.GetStr() + m_stdinPos), nRead))
                    {
                        _SetError("Memory page limit exceeded during Fread");
                        return false;
                    }
                    m_stdinPos += nRead;
                }
            }
            else if (z >= 3 && z < kMaxVfsFiles && m_vfs[z].open &&
                     (m_vfs[z].mode == 0 || m_vfs[z].mode == 2 || m_vfs[z].mode == 4))
            {
                VfsFile& vf = m_vfs[z];
                size_t total = vf.content.GetSize();
                size_t avail = (vf.pos < total) ? (total - vf.pos) : 0;
                nRead = ((size_t)reqSz < avail) ? (size_t)reqSz : avail;
                if (nRead > 0)
                {
                    if (!m_mem.WriteBytes(bufPtr, vf.content.GetBuf() + vf.pos, nRead))
                    {
                        _SetError("Memory page limit exceeded during Fread");
                        return false;
                    }
                    vf.pos += nRead;
                }
            }
            else
            {
                m_g[255] = (uint64_t)(int64_t)(-1 - (int64_t)reqSz);
                _MarkRegChanged(255);
                return true;
            }

            if ((uint64_t)nRead == reqSz)
                m_g[255] = 0ULL;
            else
                m_g[255] = (uint64_t)((int64_t)nRead - (int64_t)reqSz);
            _MarkRegChanged(255);
            return true;
        }
        case 4:  // Fgets(handle=z, $255 -> {bufPtr, size})
        case 5:  // Fgetws
        {
            bool isWide = (y == 5);
            uint64_t bufPtr = m_mem.ReadOcta(arg);
            uint64_t maxUnits = m_mem.ReadOcta(arg + 8ULL);
            if (maxUnits == 0)
            {
                m_g[255] = 0ULL;
                _MarkRegChanged(255);
                return true;
            }
            if (maxUnits > 65536ULL) maxUnits = 65536ULL;

            const uint8_t* src = nullptr;
            size_t total = 0;
            size_t* posPtr = nullptr;
            if (z == 0)
            {
                src = (const uint8_t*)m_stdin.GetStr();
                total = (size_t)m_stdin.GetDataLength();
                posPtr = &m_stdinPos;
            }
            else if (z >= 3 && z < kMaxVfsFiles && m_vfs[z].open &&
                     (m_vfs[z].mode == 0 || m_vfs[z].mode == 2 || m_vfs[z].mode == 4))
            {
                src = m_vfs[z].content.GetBuf();
                total = m_vfs[z].content.GetSize();
                posPtr = &m_vfs[z].pos;
            }
            else
            {
                m_g[255] = (uint64_t)(int64_t)(-1);
                _MarkRegChanged(255);
                return true;
            }

            if (*posPtr >= total)
            {
                m_g[255] = (uint64_t)(int64_t)(-1);
                _MarkRegChanged(255);
                return true;
            }

            size_t count = 0;
            while (count + 1 < (size_t)maxUnits && *posPtr < total)
            {
                uint8_t ch = src[(*posPtr)++];
                if (isWide)
                {
                    if (!m_mem.WriteWyde(bufPtr + (uint64_t)count * 2ULL, (uint16_t)ch))
                    {
                        _SetError("Memory page limit exceeded during Fgetws");
                        return false;
                    }
                }
                else
                {
                    if (!m_mem.WriteByte(bufPtr + (uint64_t)count, ch))
                    {
                        _SetError("Memory page limit exceeded during Fgets");
                        return false;
                    }
                }
                ++count;
                if (ch == '\n') break;
            }
            if (isWide)
                m_mem.WriteWyde(bufPtr + (uint64_t)count * 2ULL, 0);
            else
                m_mem.WriteByte(bufPtr + (uint64_t)count, 0);

            m_g[255] = (uint64_t)count;
            _MarkRegChanged(255);
            return true;
        }
        case 6:  // Fwrite(handle=z, $255 -> {bufPtr, size})
        {
            uint64_t bufPtr = m_mem.ReadOcta(arg);
            uint64_t reqSz = m_mem.ReadOcta(arg + 8ULL);
            if (reqSz > 65536ULL) reqSz = 65536ULL;

            MMBuffer tmp((uint32_t)reqSz);
            if (reqSz > 0 && tmp.GetSize() != (size_t)reqSz)
            {
                m_g[255] = (uint64_t)(int64_t)(-1);
                _MarkRegChanged(255);
                return true;
            }
            if (reqSz > 0)
            {
                m_mem.ReadBytes(bufPtr, tmp.GetBuf(), (size_t)reqSz);
            }

            if (z == 1)
            {
                _AppendOutput(m_stdout, (const char*)tmp.GetBuf(), (size_t)reqSz);
                m_g[255] = 0ULL;
            }
            else if (z == 2)
            {
                _AppendOutput(m_stderr, (const char*)tmp.GetBuf(), (size_t)reqSz);
                m_g[255] = 0ULL;
            }
            else if (z >= 3 && z < kMaxVfsFiles && m_vfs[z].open &&
                     (m_vfs[z].mode == 1 || m_vfs[z].mode == 3 || m_vfs[z].mode == 4))
            {
                VfsFile& vf = m_vfs[z];
                size_t endPos = vf.pos + (size_t)reqSz;
                if (endPos > 262144)
                {
                    m_g[255] = (uint64_t)(int64_t)(-1);
                    _MarkRegChanged(255);
                    return true;
                }
                if (endPos > vf.content.GetSize())
                {
                    MMBuffer nextBuf((uint32_t)endPos);
                    if (nextBuf.GetSize() != endPos)
                    {
                        m_g[255] = (uint64_t)(int64_t)(-1);
                        _MarkRegChanged(255);
                        return true;
                    }
                    std::memset(nextBuf.GetBuf(), 0, endPos);
                    if (vf.content.GetSize() > 0)
                    {
                        std::memcpy(nextBuf.GetBuf(), vf.content.GetBuf(), vf.content.GetSize());
                    }
                    vf.content = nextBuf;
                }
                if (reqSz > 0)
                {
                    std::memcpy(vf.content.GetBuf() + vf.pos, tmp.GetBuf(), (size_t)reqSz);
                    vf.pos = endPos;
                }
                m_g[255] = 0ULL;
            }
            else
            {
                m_g[255] = (uint64_t)(int64_t)(-1);
            }
            _MarkRegChanged(255);
            return true;
        }
        case 7:  // Fputs(handle=z, $255 = strPtr)
        case 8:  // Fputws(handle=z, $255 = wstrPtr)
        {
            bool isWide = (y == 8);
            MMString out;
            size_t count = 0;
            static const size_t kCap = 65536;
            while (count < kCap)
            {
                if (isWide)
                {
                    uint16_t w = m_mem.ReadWyde(arg + (uint64_t)count * 2ULL);
                    if (w == 0) break;
                    char c = (w < 128) ? (char)w : '?';
                    out.Append(&c, 1);
                }
                else
                {
                    uint8_t b = m_mem.ReadByte(arg + (uint64_t)count);
                    if (b == 0) break;
                    char c = (char)b;
                    out.Append(&c, 1);
                }
                ++count;
            }

            if (z == 1)
            {
                _AppendOutput(m_stdout, out.GetStr(), (size_t)out.GetDataLength());
                m_g[255] = (uint64_t)count;
            }
            else if (z == 2)
            {
                _AppendOutput(m_stderr, out.GetStr(), (size_t)out.GetDataLength());
                m_g[255] = (uint64_t)count;
            }
            else if (z >= 3 && z < kMaxVfsFiles && m_vfs[z].open &&
                     (m_vfs[z].mode == 1 || m_vfs[z].mode == 3 || m_vfs[z].mode == 4))
            {
                VfsFile& vf = m_vfs[z];
                size_t len = (size_t)out.GetDataLength();
                size_t endPos = vf.pos + len;
                if (endPos <= 262144)
                {
                    if (endPos > vf.content.GetSize())
                    {
                        MMBuffer nextBuf((uint32_t)endPos);
                        if (nextBuf.GetSize() == endPos)
                        {
                            std::memset(nextBuf.GetBuf(), 0, endPos);
                            if (vf.content.GetSize() > 0)
                                std::memcpy(nextBuf.GetBuf(), vf.content.GetBuf(), vf.content.GetSize());
                            vf.content = nextBuf;
                        }
                    }
                    if (len > 0 && endPos <= vf.content.GetSize())
                    {
                        std::memcpy(vf.content.GetBuf() + vf.pos, out.GetStr(), len);
                        vf.pos = endPos;
                    }
                    m_g[255] = (uint64_t)count;
                }
                else
                {
                    m_g[255] = (uint64_t)(int64_t)(-1);
                }
            }
            else
            {
                m_g[255] = (uint64_t)(int64_t)(-1);
            }
            _MarkRegChanged(255);
            return true;
        }
        case 9:  // Fseek(handle=z, $255 = offset; >=0 from start, <0 offset+1 from end)
        {
            if (z < 3 || z >= kMaxVfsFiles || !m_vfs[z].open)
            {
                m_g[255] = (uint64_t)(int64_t)(-1);
                _MarkRegChanged(255);
                return true;
            }
            VfsFile& vf = m_vfs[z];
            int64_t off = (int64_t)arg;
            int64_t target = 0;
            if (off >= 0)
                target = off;
            else
                target = (int64_t)vf.content.GetSize() + off + 1;
            if (target < 0 || target > (int64_t)vf.content.GetSize())
            {
                m_g[255] = (uint64_t)(int64_t)(-1);
            }
            else
            {
                vf.pos = (size_t)target;
                m_g[255] = 0ULL;
            }
            _MarkRegChanged(255);
            return true;
        }
        case 10:  // Ftell(handle=z)
        {
            if (z < 3 || z >= kMaxVfsFiles || !m_vfs[z].open)
            {
                m_g[255] = (uint64_t)(int64_t)(-1);
            }
            else
            {
                m_g[255] = (uint64_t)m_vfs[z].pos;
            }
            _MarkRegChanged(255);
            return true;
        }
        default:
        {
            m_g[255] = (uint64_t)(int64_t)(-1);
            _MarkRegChanged(255);
            return true;
        }
    }
}

bool MMMachine::_HandleExceptions(uint32_t exc, uint32_t tetra, uint64_t nextLoc, uint64_t opY, uint64_t opZ)
{
    if (exc == MM_EXC_NONE) return true;

    uint32_t enables = (uint32_t)((m_s[MM_rA] >> 8) & 0xFFULL);
    uint32_t triggered = exc & enables;
    uint32_t silent = exc & ~enables;

    if (silent != 0)
    {
        m_s[MM_rA] |= (uint64_t)silent;
        _MarkSpecialChanged(MM_rA);
    }

    if (triggered != 0)
    {
        _RecordRegUndo(1, 255, m_g[255]);
        m_s[MM_rW] = nextLoc;
        m_s[MM_rX] = kSignBit64 | (uint64_t)tetra;
        m_s[MM_rY] = opY;
        m_s[MM_rZ] = opZ;
        m_s[MM_rB] = m_g[255];
        m_g[255] = m_s[MM_rJ];
        _MarkSpecialChanged(MM_rW);
        _MarkSpecialChanged(MM_rX);
        _MarkSpecialChanged(MM_rY);
        _MarkSpecialChanged(MM_rZ);
        _MarkSpecialChanged(MM_rB);
        _MarkRegChanged(255);
        m_pc = _TripHandlerForExc(triggered);
        m_oops += 4ULL;
    }
    return true;
}

bool MMMachine::_ExecuteTetra(uint32_t tetra, uint64_t instLoc, bool useOverrideYZ, uint64_t ovY, uint64_t ovZ)
{
    uint8_t op = (uint8_t)((tetra >> 24) & 0xFFU);
    uint8_t x = (uint8_t)((tetra >> 16) & 0xFFU);
    uint8_t y = (uint8_t)((tetra >> 8) & 0xFFU);
    uint8_t z = (uint8_t)(tetra & 0xFFU);
    uint16_t yz = (uint16_t)(tetra & 0xFFFFU);
    uint32_t xyz = tetra & 0x00FFFFFFU;

    const MMOpcodeInfo& info = MMOpcodes::Get(op);
    uint64_t nextLoc = instLoc + 4ULL;
    m_pc = nextLoc;

    uint64_t valY = useOverrideYZ ? ovY : ((info.flags & MM_OPF_Y_REG) ? ReadReg(y) : (uint64_t)y);
    uint64_t valZ = useOverrideYZ ? ovZ : ((info.flags & MM_OPF_Z_REG) ? ReadReg(z) : (uint64_t)z);
    uint32_t exc = MM_EXC_NONE;

    int32_t destReg = -1;
    uint64_t destVal = 0ULL;

    m_mems += info.mems;
    m_oops += info.oops;
    m_s[MM_rC] += info.oops;
    m_s[MM_rU] += 1ULL;
    if (m_s[MM_rI] > 0) --m_s[MM_rI];

    switch (op)
    {
        // ---- 0x00: TRAP ----
        case 0x00:
            if (!_HandleTrap(x, y, z)) return false;
            _RecordTrace(instLoc, tetra, 255, m_g[255]);
            return true;

        // ---- 0x01..0x0F: Floating point ----
        case 0x01:  // FCMP
            destReg = x;
            destVal = (uint64_t)MMArith::FCmp(valY, valZ, &exc);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x02:  // FUN
            destReg = x;
            destVal = (uint64_t)MMArith::FUn(valY, valZ, &exc);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x03:  // FEQL
            destReg = x;
            destVal = (uint64_t)MMArith::FEql(valY, valZ, &exc);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x04:  // FADD
            destReg = x;
            destVal = MMArith::FAdd(valY, valZ, MMArith::ResolveRoundMode(0, m_s[MM_rA]), &exc);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x05:  // FIX
        case 0x07:  // FIXU
        {
            int32_t rm = MMArith::ResolveRoundMode((int32_t)y, m_s[MM_rA]);
            if (rm == 0)
            {
                _SetError("Illegal rounding mode Y in FIX/FIXU");
                return false;
            }
            destReg = x;
            destVal = MMArith::Fix(valZ, rm, (op == 0x07), &exc);
            if (!WriteReg(x, destVal)) return false;
            break;
        }
        case 0x06:  // FSUB
            destReg = x;
            destVal = MMArith::FSub(valY, valZ, MMArith::ResolveRoundMode(0, m_s[MM_rA]), &exc);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x08:
        case 0x09:  // FLOT / FLOTI
        case 0x0A:
        case 0x0B:  // FLOTU / FLOTUI
        case 0x0C:
        case 0x0D:  // SFLOT / SFLOTI
        case 0x0E:
        case 0x0F:  // SFLOTU / SFLOTUI
        {
            int32_t rm = MMArith::ResolveRoundMode((int32_t)y, m_s[MM_rA]);
            if (rm == 0)
            {
                _SetError("Illegal rounding mode Y in FLOT/SFLOT");
                return false;
            }
            bool isUnsigned = (op == 0x0A || op == 0x0B || op == 0x0E || op == 0x0F);
            bool isShort = (op >= 0x0C);
            destReg = x;
            destVal = MMArith::Flot(valZ, rm, isUnsigned, isShort, &exc);
            if (!WriteReg(x, destVal)) return false;
            break;
        }

        // ---- 0x10..0x1F: More Float & Multiply/Divide ----
        case 0x10:  // FMUL
            destReg = x;
            destVal = MMArith::FMul(valY, valZ, MMArith::ResolveRoundMode(0, m_s[MM_rA]), &exc);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x11:  // FCMPE
            destReg = x;
            destVal = (uint64_t)MMArith::FCmpE(valY, valZ, m_s[MM_rE], &exc);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x12:  // FUNE
            destReg = x;
            destVal = (uint64_t)MMArith::FUnE(valY, valZ, m_s[MM_rE]);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x13:  // FEQLE
            destReg = x;
            destVal = (uint64_t)MMArith::FEqlE(valY, valZ, m_s[MM_rE], &exc);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x14:  // FDIV
            destReg = x;
            destVal = MMArith::FDiv(valY, valZ, MMArith::ResolveRoundMode(0, m_s[MM_rA]), &exc);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x15:  // FSQRT
        {
            int32_t rm = MMArith::ResolveRoundMode((int32_t)y, m_s[MM_rA]);
            if (rm == 0)
            {
                _SetError("Illegal rounding mode Y in FSQRT");
                return false;
            }
            destReg = x;
            destVal = MMArith::FSqrt(valZ, rm, &exc);
            if (!WriteReg(x, destVal)) return false;
            break;
        }
        case 0x16:  // FREM
            destReg = x;
            destVal = MMArith::FRem(valY, valZ, &exc);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x17:  // FINT
        {
            int32_t rm = MMArith::ResolveRoundMode((int32_t)y, m_s[MM_rA]);
            if (rm == 0)
            {
                _SetError("Illegal rounding mode Y in FINT");
                return false;
            }
            destReg = x;
            destVal = MMArith::FInt(valZ, rm, &exc);
            if (!WriteReg(x, destVal)) return false;
            break;
        }
        case 0x18:
        case 0x19:  // MUL / MULI
            destReg = x;
            destVal = (uint64_t)MMArith::MulSigned((int64_t)valY, (int64_t)valZ, &exc);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x1A:
        case 0x1B:  // MULU / MULUI
        {
            uint64_t hi = 0;
            destReg = x;
            destVal = MMArith::MulU128(valY, valZ, &hi);
            m_s[MM_rH] = hi;
            _MarkSpecialChanged(MM_rH);
            if (!WriteReg(x, destVal)) return false;
            break;
        }
        case 0x1C:
        case 0x1D:  // DIV / DIVI (TAOCP floor division!)
        {
            int64_t rem = 0;
            destReg = x;
            destVal = (uint64_t)MMArith::DivSignedFloor((int64_t)valY, (int64_t)valZ, &rem, &exc);
            m_s[MM_rR] = (uint64_t)rem;
            _MarkSpecialChanged(MM_rR);
            if (!WriteReg(x, destVal)) return false;
            break;
        }
        case 0x1E:
        case 0x1F:  // DIVU / DIVUI
        {
            uint64_t rem = 0;
            destReg = x;
            destVal = MMArith::DivU128(m_s[MM_rD], valY, valZ, &rem);
            m_s[MM_rR] = rem;
            _MarkSpecialChanged(MM_rR);
            if (!WriteReg(x, destVal)) return false;
            break;
        }

        // ---- 0x20..0x2F: Integer Arithmetic ----
        case 0x20:
        case 0x21:  // ADD / ADDI
            destReg = x;
            destVal = (uint64_t)MMArith::AddSigned((int64_t)valY, (int64_t)valZ, &exc);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x22:
        case 0x23:  // ADDU / ADDUI
            destReg = x;
            destVal = valY + valZ;
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x24:
        case 0x25:  // SUB / SUBI
            destReg = x;
            destVal = (uint64_t)MMArith::SubSigned((int64_t)valY, (int64_t)valZ, &exc);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x26:
        case 0x27:  // SUBU / SUBUI
            destReg = x;
            destVal = valY - valZ;
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x28:
        case 0x29:  // 2ADDU / 2ADDUI
            destReg = x;
            destVal = (valY << 1) + valZ;
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x2A:
        case 0x2B:  // 4ADDU / 4ADDUI
            destReg = x;
            destVal = (valY << 2) + valZ;
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x2C:
        case 0x2D:  // 8ADDU / 8ADDUI
            destReg = x;
            destVal = (valY << 3) + valZ;
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x2E:
        case 0x2F:  // 16ADDU / 16ADDUI
            destReg = x;
            destVal = (valY << 4) + valZ;
            if (!WriteReg(x, destVal)) return false;
            break;

        // ---- 0x30..0x3F: Compare, Negate, Shift ----
        case 0x30:
        case 0x31:  // CMP / CMPI
        {
            int64_t sy = (int64_t)valY;
            int64_t sz = (int64_t)valZ;
            destReg = x;
            destVal = (sy < sz) ? ~0ULL : ((sy > sz) ? 1ULL : 0ULL);
            if (!WriteReg(x, destVal)) return false;
            break;
        }
        case 0x32:
        case 0x33:  // CMPU / CMPUI
            destReg = x;
            destVal = (valY < valZ) ? ~0ULL : ((valY > valZ) ? 1ULL : 0ULL);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x34:
        case 0x35:  // NEG / NEGI (Y - $Z)
            destReg = x;
            destVal = (uint64_t)MMArith::SubSigned((int64_t)valY, (int64_t)valZ, &exc);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x36:
        case 0x37:  // NEGU / NEGUI (Y - $Z mod 2^64)
            destReg = x;
            destVal = valY - valZ;
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x38:
        case 0x39:  // SL / SLI
            destReg = x;
            destVal = (uint64_t)MMArith::ShiftLeftSigned((int64_t)valY, valZ, &exc);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x3A:
        case 0x3B:  // SLU / SLUI
            destReg = x;
            destVal = MMArith::ShiftLeftUnsigned(valY, valZ);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x3C:
        case 0x3D:  // SR / SRI
            destReg = x;
            destVal = (uint64_t)MMArith::ShiftRightSigned((int64_t)valY, valZ);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0x3E:
        case 0x3F:  // SRU / SRUI
            destReg = x;
            destVal = MMArith::ShiftRightUnsigned(valY, valZ);
            if (!WriteReg(x, destVal)) return false;
            break;

        // ---- 0x40..0x5F: Branches & Probable Branches ----
        case 0x40:
        case 0x41:
        case 0x42:
        case 0x43:
        case 0x44:
        case 0x45:
        case 0x46:
        case 0x47:
        case 0x48:
        case 0x49:
        case 0x4A:
        case 0x4B:
        case 0x4C:
        case 0x4D:
        case 0x4E:
        case 0x4F:
        case 0x50:
        case 0x51:
        case 0x52:
        case 0x53:
        case 0x54:
        case 0x55:
        case 0x56:
        case 0x57:
        case 0x58:
        case 0x59:
        case 0x5A:
        case 0x5B:
        case 0x5C:
        case 0x5D:
        case 0x5E:
        case 0x5F:
        {
            bool isProbable = (op >= 0x50);
            uint8_t condCode = (uint8_t)((op >> 1) & 7U);
            bool taken = _EvalCond(condCode, ReadReg(x));
            if (taken)
            {
                int64_t rel = (op & 1U) ? ((int64_t)yz - 65536LL) : (int64_t)yz;
                m_pc = (instLoc + (uint64_t)(rel * 4LL)) & ~3ULL;
                if (!isProbable)
                {
                    m_oops += 2ULL;
                    m_s[MM_rC] += 2ULL;
                }
            }
            else
            {
                if (isProbable)
                {
                    m_oops += 2ULL;
                    m_s[MM_rC] += 2ULL;
                }
            }
            break;
        }

        // ---- 0x60..0x6F: Conditional Set (CS*) ----
        case 0x60:
        case 0x61:
        case 0x62:
        case 0x63:
        case 0x64:
        case 0x65:
        case 0x66:
        case 0x67:
        case 0x68:
        case 0x69:
        case 0x6A:
        case 0x6B:
        case 0x6C:
        case 0x6D:
        case 0x6E:
        case 0x6F:
        {
            uint8_t condCode = (uint8_t)((op >> 1) & 7U);
            // Per TAOCP: destination $X is promoted to local even if condition is false!
            uint64_t curX = ReadReg(x);
            destReg = x;
            destVal = _EvalCond(condCode, valY) ? valZ : curX;
            if (!WriteReg(x, destVal)) return false;
            break;
        }

        // ---- 0x70..0x7F: Zero or Set (ZS*) ----
        case 0x70:
        case 0x71:
        case 0x72:
        case 0x73:
        case 0x74:
        case 0x75:
        case 0x76:
        case 0x77:
        case 0x78:
        case 0x79:
        case 0x7A:
        case 0x7B:
        case 0x7C:
        case 0x7D:
        case 0x7E:
        case 0x7F:
        {
            uint8_t condCode = (uint8_t)((op >> 1) & 7U);
            destReg = x;
            destVal = _EvalCond(condCode, valY) ? valZ : 0ULL;
            if (!WriteReg(x, destVal)) return false;
            break;
        }

        // ---- 0x80..0x9F: Loads & GO ----
        case 0x80:
        case 0x81:  // LDB / LDBI
        {
            uint64_t addr = valY + valZ;
            int8_t b = (int8_t)m_mem.ReadByte(addr);
            destReg = x;
            destVal = (uint64_t)(int64_t)b;
            if (!WriteReg(x, destVal)) return false;
            break;
        }
        case 0x82:
        case 0x83:  // LDBU / LDBUI
        {
            uint64_t addr = valY + valZ;
            destReg = x;
            destVal = (uint64_t)m_mem.ReadByte(addr);
            if (!WriteReg(x, destVal)) return false;
            break;
        }
        case 0x84:
        case 0x85:  // LDW / LDWI
        {
            uint64_t addr = valY + valZ;
            int16_t w = (int16_t)m_mem.ReadWyde(addr);
            destReg = x;
            destVal = (uint64_t)(int64_t)w;
            if (!WriteReg(x, destVal)) return false;
            break;
        }
        case 0x86:
        case 0x87:  // LDWU / LDWUI
        {
            uint64_t addr = valY + valZ;
            destReg = x;
            destVal = (uint64_t)m_mem.ReadWyde(addr);
            if (!WriteReg(x, destVal)) return false;
            break;
        }
        case 0x88:
        case 0x89:  // LDT / LDTI
        {
            uint64_t addr = valY + valZ;
            int32_t t = (int32_t)m_mem.ReadTetra(addr);
            destReg = x;
            destVal = (uint64_t)(int64_t)t;
            if (!WriteReg(x, destVal)) return false;
            break;
        }
        case 0x8A:
        case 0x8B:  // LDTU / LDTUI
        {
            uint64_t addr = valY + valZ;
            destReg = x;
            destVal = (uint64_t)m_mem.ReadTetra(addr);
            if (!WriteReg(x, destVal)) return false;
            break;
        }
        case 0x8C:
        case 0x8D:  // LDO / LDOI
        case 0x8E:
        case 0x8F:  // LDOU / LDOUI
        case 0x96:
        case 0x97:  // LDUNC / LDUNCI
        {
            uint64_t addr = valY + valZ;
            destReg = x;
            destVal = m_mem.ReadOcta(addr);
            if (!WriteReg(x, destVal)) return false;
            break;
        }
        case 0x90:
        case 0x91:  // LDSF / LDSFI
        {
            uint64_t addr = valY + valZ;
            uint32_t sf = m_mem.ReadTetra(addr);
            destReg = x;
            destVal = MMArith::LoadSF(sf);
            if (!WriteReg(x, destVal)) return false;
            break;
        }
        case 0x92:
        case 0x93:  // LDHT / LDHTI
        {
            uint64_t addr = valY + valZ;
            uint32_t t = m_mem.ReadTetra(addr);
            destReg = x;
            destVal = ((uint64_t)t) << 32;
            if (!WriteReg(x, destVal)) return false;
            break;
        }
        case 0x94:
        case 0x95:  // CSWAP / CSWAPI
        {
            uint64_t addr = (valY + valZ) & ~7ULL;
            uint64_t cur = m_mem.ReadOcta(addr);
            uint64_t regX = ReadReg(x);
            destReg = x;
            if (cur == m_s[MM_rP])
            {
                if (!m_mem.WriteOcta(addr, regX))
                {
                    _SetError("Memory page limit exceeded on CSWAP");
                    return false;
                }
                destVal = 1ULL;
            }
            else
            {
                m_s[MM_rP] = cur;
                _MarkSpecialChanged(MM_rP);
                destVal = 0ULL;
            }
            if (!WriteReg(x, destVal)) return false;
            break;
        }
        case 0x98:
        case 0x99:  // LDVTS / LDVTSI
        {
            // Simulator stub: report identity physical translation with r/w/x permissions
            uint64_t addr = (valY + valZ) & ~0x1FFFULL;
            destReg = x;
            destVal = addr | 7ULL;
            if (!WriteReg(x, destVal)) return false;
            break;
        }
        case 0x9A:
        case 0x9B:  // PRELD / PRELDI
        case 0x9C:
        case 0x9D:  // PREGO / PREGOI
            break;
        case 0x9E:
        case 0x9F:  // GO / GOI
        {
            uint64_t target = (valY + valZ) & ~3ULL;
            destReg = x;
            destVal = nextLoc;
            if (!WriteReg(x, destVal)) return false;
            m_pc = target;
            break;
        }

        // ---- 0xA0..0xBF: Stores & PUSHGO ----
        case 0xA0:
        case 0xA1:  // STB / STBI
        {
            uint64_t addr = valY + valZ;
            int64_t vx = (int64_t)ReadReg(x);
            if (vx < -128 || vx > 127) exc |= MM_EXC_V;
            if (!m_mem.WriteByte(addr, (uint8_t)(vx & 0xFF)))
            {
                _SetError("Memory page limit exceeded on STB");
                return false;
            }
            break;
        }
        case 0xA2:
        case 0xA3:  // STBU / STBUI
        {
            uint64_t addr = valY + valZ;
            uint64_t vx = ReadReg(x);
            if (!m_mem.WriteByte(addr, (uint8_t)(vx & 0xFFULL)))
            {
                _SetError("Memory page limit exceeded on STBU");
                return false;
            }
            break;
        }
        case 0xA4:
        case 0xA5:  // STW / STWI
        {
            uint64_t addr = valY + valZ;
            int64_t vx = (int64_t)ReadReg(x);
            if (vx < -32768 || vx > 32767) exc |= MM_EXC_V;
            if (!m_mem.WriteWyde(addr, (uint16_t)(vx & 0xFFFF)))
            {
                _SetError("Memory page limit exceeded on STW");
                return false;
            }
            break;
        }
        case 0xA6:
        case 0xA7:  // STWU / STWUI
        {
            uint64_t addr = valY + valZ;
            uint64_t vx = ReadReg(x);
            if (!m_mem.WriteWyde(addr, (uint16_t)(vx & 0xFFFFULL)))
            {
                _SetError("Memory page limit exceeded on STWU");
                return false;
            }
            break;
        }
        case 0xA8:
        case 0xA9:  // STT / STTI
        {
            uint64_t addr = valY + valZ;
            int64_t vx = (int64_t)ReadReg(x);
            if (vx < -2147483648LL || vx > 2147483647LL) exc |= MM_EXC_V;
            if (!m_mem.WriteTetra(addr, (uint32_t)(vx & 0xFFFFFFFFULL)))
            {
                _SetError("Memory page limit exceeded on STT");
                return false;
            }
            break;
        }
        case 0xAA:
        case 0xAB:  // STTU / STTUI
        {
            uint64_t addr = valY + valZ;
            uint64_t vx = ReadReg(x);
            if (!m_mem.WriteTetra(addr, (uint32_t)(vx & 0xFFFFFFFFULL)))
            {
                _SetError("Memory page limit exceeded on STTU");
                return false;
            }
            break;
        }
        case 0xAC:
        case 0xAD:  // STO / STOI
        case 0xAE:
        case 0xAF:  // STOU / STOUI
        case 0xB6:
        case 0xB7:  // STUNC / STUNCI
        {
            uint64_t addr = valY + valZ;
            uint64_t vx = ReadReg(x);
            if (!m_mem.WriteOcta(addr, vx))
            {
                _SetError("Memory page limit exceeded on STO");
                return false;
            }
            break;
        }
        case 0xB0:
        case 0xB1:  // STSF / STSFI
        {
            uint64_t addr = valY + valZ;
            uint64_t vx = ReadReg(x);
            uint32_t sf = MMArith::StoreSF(vx, MMArith::ResolveRoundMode(0, m_s[MM_rA]), &exc);
            if (!m_mem.WriteTetra(addr, sf))
            {
                _SetError("Memory page limit exceeded on STSF");
                return false;
            }
            break;
        }
        case 0xB2:
        case 0xB3:  // STHT / STHTI
        {
            uint64_t addr = valY + valZ;
            uint64_t vx = ReadReg(x);
            if (!m_mem.WriteTetra(addr, (uint32_t)(vx >> 32)))
            {
                _SetError("Memory page limit exceeded on STHT");
                return false;
            }
            break;
        }
        case 0xB4:
        case 0xB5:  // STCO / STCOI (store constant byte X as 64-bit octa)
        {
            uint64_t addr = valY + valZ;
            if (!m_mem.WriteOcta(addr, (uint64_t)x))
            {
                _SetError("Memory page limit exceeded on STCO");
                return false;
            }
            break;
        }
        case 0xB8:
        case 0xB9:  // SYNCD / SYNCDI
        case 0xBA:
        case 0xBB:  // PREST / PRESTI
        case 0xBC:
        case 0xBD:  // SYNCID / SYNCIDI
            break;
        case 0xBE:
        case 0xBF:  // PUSHGO / PUSHGOI
        {
            uint64_t target = (valY + valZ) & ~3ULL;
            if ((uint64_t)x >= m_s[MM_rG])
            {
                uint64_t hole = m_s[MM_rL];
                uint64_t alpha = m_s[MM_rO] >> 3;
                uint64_t beta = m_s[MM_rS] >> 3;
                if ((alpha + hole) - beta >= 256ULL)
                {
                    if (!_StackStore()) return false;
                }
                m_l[(alpha + hole) & 255U] = hole;
                m_s[MM_rO] += (hole + 1ULL) * 8ULL;
                m_s[MM_rL] = 0ULL;
            }
            else
            {
                if (!WriteReg(x, (uint64_t)x)) return false;
                m_s[MM_rO] += ((uint64_t)x + 1ULL) * 8ULL;
                m_s[MM_rL] -= ((uint64_t)x + 1ULL);
            }
            m_s[MM_rJ] = nextLoc;
            _MarkSpecialChanged(MM_rO);
            _MarkSpecialChanged(MM_rL);
            _MarkSpecialChanged(MM_rJ);
            m_pc = target;
            if (m_callStackDepth < kMaxCallStack)
            {
                MMCallFrame& fr = m_callStack[m_callStackDepth++];
                fr.callPc = instLoc;
                fr.targetPc = target;
                fr.returnPc = nextLoc;
                fr.rO = m_s[MM_rO];
                fr.holeReg = x;
            }
            ++m_callDepth;
            break;
        }

        // ---- 0xC0..0xDF: Bitwise, Bytewise & Matrix ----
        case 0xC0:
        case 0xC1:
            destReg = x;
            destVal = valY | valZ;
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xC2:
        case 0xC3:
            destReg = x;
            destVal = valY | ~valZ;
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xC4:
        case 0xC5:
            destReg = x;
            destVal = ~(valY | valZ);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xC6:
        case 0xC7:
            destReg = x;
            destVal = valY ^ valZ;
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xC8:
        case 0xC9:
            destReg = x;
            destVal = valY & valZ;
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xCA:
        case 0xCB:
            destReg = x;
            destVal = valY & ~valZ;
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xCC:
        case 0xCD:
            destReg = x;
            destVal = ~(valY & valZ);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xCE:
        case 0xCF:
            destReg = x;
            destVal = ~(valY ^ valZ);
            if (!WriteReg(x, destVal)) return false;
            break;

        case 0xD0:
        case 0xD1:
            destReg = x;
            destVal = MMArith::ByteDiff(valY, valZ);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xD2:
        case 0xD3:
            destReg = x;
            destVal = MMArith::WydeDiff(valY, valZ);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xD4:
        case 0xD5:
            destReg = x;
            destVal = MMArith::TetraDiff(valY, valZ);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xD6:
        case 0xD7:
            destReg = x;
            destVal = MMArith::OctaDiff(valY, valZ);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xD8:
        case 0xD9:
            destReg = x;
            destVal = (valY & m_s[MM_rM]) | (valZ & ~m_s[MM_rM]);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xDA:
        case 0xDB:
            destReg = x;
            destVal = MMArith::SidewaysAdd(valY, valZ);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xDC:
        case 0xDD:
            destReg = x;
            destVal = MMArith::BoolMult(valY, valZ, false);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xDE:
        case 0xDF:
            destReg = x;
            destVal = MMArith::BoolMult(valY, valZ, true);
            if (!WriteReg(x, destVal)) return false;
            break;

        // ---- 0xE0..0xEF: Immediate Wyde Operations ----
        case 0xE0:
            destReg = x;
            destVal = ((uint64_t)yz) << 48;
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xE1:
            destReg = x;
            destVal = ((uint64_t)yz) << 32;
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xE2:
            destReg = x;
            destVal = ((uint64_t)yz) << 16;
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xE3:
            destReg = x;
            destVal = (uint64_t)yz;
            if (!WriteReg(x, destVal)) return false;
            break;

        case 0xE4:
            destReg = x;
            destVal = ReadReg(x) + (((uint64_t)yz) << 48);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xE5:
            destReg = x;
            destVal = ReadReg(x) + (((uint64_t)yz) << 32);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xE6:
            destReg = x;
            destVal = ReadReg(x) + (((uint64_t)yz) << 16);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xE7:
            destReg = x;
            destVal = ReadReg(x) + (uint64_t)yz;
            if (!WriteReg(x, destVal)) return false;
            break;

        case 0xE8:
            destReg = x;
            destVal = ReadReg(x) | (((uint64_t)yz) << 48);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xE9:
            destReg = x;
            destVal = ReadReg(x) | (((uint64_t)yz) << 32);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xEA:
            destReg = x;
            destVal = ReadReg(x) | (((uint64_t)yz) << 16);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xEB:
            destReg = x;
            destVal = ReadReg(x) | (uint64_t)yz;
            if (!WriteReg(x, destVal)) return false;
            break;

        case 0xEC:
            destReg = x;
            destVal = ReadReg(x) & ~(((uint64_t)yz) << 48);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xED:
            destReg = x;
            destVal = ReadReg(x) & ~(((uint64_t)yz) << 32);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xEE:
            destReg = x;
            destVal = ReadReg(x) & ~(((uint64_t)yz) << 16);
            if (!WriteReg(x, destVal)) return false;
            break;
        case 0xEF:
            destReg = x;
            destVal = ReadReg(x) & ~(uint64_t)yz;
            if (!WriteReg(x, destVal)) return false;
            break;

        // ---- 0xF0..0xFF: Control, Register Stack & System ----
        case 0xF0:
        case 0xF1:  // JMP / JMPB
        {
            int64_t rel = (op & 1U) ? ((int64_t)xyz - (1LL << 24)) : (int64_t)xyz;
            m_pc = (instLoc + (uint64_t)(rel * 4LL)) & ~3ULL;
            break;
        }
        case 0xF2:
        case 0xF3:  // PUSHJ / PUSHJB
        {
            int64_t rel = (op & 1U) ? ((int64_t)yz - 65536LL) : (int64_t)yz;
            uint64_t target = (instLoc + (uint64_t)(rel * 4LL)) & ~3ULL;
            if ((uint64_t)x >= m_s[MM_rG])
            {
                uint64_t hole = m_s[MM_rL];
                uint64_t alpha = m_s[MM_rO] >> 3;
                uint64_t beta = m_s[MM_rS] >> 3;
                if ((alpha + hole) - beta >= 256ULL)
                {
                    if (!_StackStore()) return false;
                }
                m_l[(alpha + hole) & 255U] = hole;
                m_s[MM_rO] += (hole + 1ULL) * 8ULL;
                m_s[MM_rL] = 0ULL;
            }
            else
            {
                if (!WriteReg(x, (uint64_t)x)) return false;
                m_s[MM_rO] += ((uint64_t)x + 1ULL) * 8ULL;
                m_s[MM_rL] -= ((uint64_t)x + 1ULL);
            }
            m_s[MM_rJ] = nextLoc;
            _MarkSpecialChanged(MM_rO);
            _MarkSpecialChanged(MM_rL);
            _MarkSpecialChanged(MM_rJ);
            m_pc = target;
            if (m_callStackDepth < kMaxCallStack)
            {
                MMCallFrame& fr = m_callStack[m_callStackDepth++];
                fr.callPc = instLoc;
                fr.targetPc = target;
                fr.returnPc = nextLoc;
                fr.rO = m_s[MM_rO];
                fr.holeReg = x;
            }
            ++m_callDepth;
            break;
        }
        case 0xF4:
        case 0xF5:  // GETA / GETAB
        {
            int64_t rel = (op & 1U) ? ((int64_t)yz - 65536LL) : (int64_t)yz;
            destReg = x;
            destVal = instLoc + (uint64_t)(rel * 4LL);
            if (!WriteReg(x, destVal)) return false;
            break;
        }
        case 0xF6:
        case 0xF7:  // PUT / PUTI
        {
            if (y != 0 || x >= 32)
            {
                _SetError("Illegal PUT operand (Y must be 0, X must be 0..31)");
                return false;
            }
            uint64_t v = useOverrideYZ ? ovZ : ((op == 0xF6) ? ReadReg(z) : (uint64_t)z);
            bool privileged = ((instLoc & kSignBit64) != 0ULL);
            if (x >= MM_rC && x <= MM_rS)  // rC, rN, rO, rS never writable
            {
                _SetError("Illegal PUT to read-only special register (rC/rN/rO/rS)");
                return false;
            }
            if (x >= MM_rI && x <= MM_rV && !privileged)  // rI..rV privileged
            {
                _SetError("Privileged PUT to kernel special register (rI..rV) in user mode");
                return false;
            }
            if (x == MM_rG)
            {
                if (v < 32ULL || v > 255ULL || v < m_s[MM_rL])
                {
                    _SetError("Illegal PUT rG (must satisfy max(32, rL) <= rG <= 255)");
                    return false;
                }
                m_s[MM_rG] = v;
            }
            else if (x == MM_rL)
            {
                // Per TAOCP: PUT rL, Z sets rL = min(rL, Z)
                if (v < m_s[MM_rL]) m_s[MM_rL] = v;
            }
            else if (x == MM_rA)
            {
                if (v >= 0x40000ULL)
                {
                    _SetError("Illegal PUT rA (must be < #40000)");
                    return false;
                }
                m_s[MM_rA] = v;
            }
            else
            {
                m_s[x] = v;
            }
            _MarkSpecialChanged((MMSpecialReg)x);
            break;
        }
        case 0xF8:  // POP X, YZ
        {
            uint64_t alpha = m_s[MM_rO] >> 3;
            if (m_s[MM_rO] <= MM_STACK_SEGMENT)
            {
                _SetError("Register stack underflow on POP (no active PUSHJ frame)");
                return false;
            }
            uint64_t k = (uint64_t)x;
            uint64_t retVal = 0ULL;
            if (k > 0ULL)
            {
                if (k <= m_s[MM_rL])
                {
                    retVal = m_l[(alpha + k - 1ULL) & 255U];
                }
                else
                {
                    retVal = 0ULL;
                    k = m_s[MM_rL] + 1ULL;
                }
            }
            while ((m_s[MM_rS] >> 3) >= alpha)
            {
                if (!_StackLoad()) return false;
            }
            uint64_t hole = m_l[(alpha - 1ULL) & 255U] & 0xFFULL;
            if (k > 0ULL)
            {
                m_l[(alpha - 1ULL) & 255U] = retVal;
            }
            if (alpha < hole + 1ULL || ((alpha - hole - 1ULL) << 3) < MM_STACK_SEGMENT)
            {
                _SetError("Corrupted register stack frame hole on POP");
                return false;
            }
            uint64_t newAlpha = alpha - hole - 1ULL;
            m_s[MM_rO] = newAlpha << 3;
            while ((m_s[MM_rS] >> 3) > newAlpha)
            {
                if (!_StackLoad()) return false;
            }
            uint64_t newL = hole + k;
            if (newL > m_s[MM_rG]) newL = m_s[MM_rG];
            m_s[MM_rL] = newL;
            _MarkSpecialChanged(MM_rO);
            _MarkSpecialChanged(MM_rL);
            if (k > 0ULL && hole < m_s[MM_rG])
            {
                _MarkRegChanged((uint8_t)hole);
            }
            m_pc = (m_s[MM_rJ] + (uint64_t)yz * 4ULL) & ~3ULL;
            if (m_callStackDepth > 0)
            {
                if (m_activeUndo && !m_activeUndo->hasPoppedFrame)
                {
                    m_activeUndo->hasPoppedFrame = true;
                    m_activeUndo->poppedFrame = m_callStack[m_callStackDepth - 1];
                }
                --m_callStackDepth;
            }
            if (m_callDepth > 0) --m_callDepth;
            break;
        }
        case 0xF9:  // RESUME Z
        {
            if (x != 0 || y != 0 || z > 1)
            {
                _SetError("Illegal RESUME operand");
                return false;
            }
            bool privileged = ((instLoc & kSignBit64) != 0ULL);
            if (z == 1 && !privileged)
            {
                _SetError("RESUME 1 requires privileged mode");
                return false;
            }
            uint64_t rW = (z == 1) ? m_s[MM_rWW] : m_s[MM_rW];
            uint64_t rX = (z == 1) ? m_s[MM_rXX] : m_s[MM_rX];
            uint64_t rY = (z == 1) ? m_s[MM_rYY] : m_s[MM_rY];
            uint64_t rZ = (z == 1) ? m_s[MM_rZZ] : m_s[MM_rZ];

            m_pc = rW & ~3ULL;
            _RecordTrace(instLoc, tetra, -1, m_pc);

            if ((rX & kSignBit64) == 0ULL)
            {
                uint8_t rop = (uint8_t)((rX >> 56) & 0xFFULL);
                uint32_t injTetra = (uint32_t)(rX & 0xFFFFFFFFULL);
                uint8_t injOp = (uint8_t)((injTetra >> 24) & 0xFFU);
                if (rop == 0 || rop == 1)
                {
                    if (injOp == 0xF9)
                    {
                        _SetError("Illegal RESUME injecting RESUME");
                        return false;
                    }
                    // Execute injected instruction at rW-4 so nextLoc resolves back to rW unless it jumps!
                    return _ExecuteTetra(injTetra, m_pc - 4ULL, (rop == 1), rY, rZ);
                }
                else if (rop == 2)
                {
                    uint8_t dst = (uint8_t)((injTetra >> 16) & 0xFFU);
                    uint32_t ropExc = (uint32_t)((rX >> 40) & 0xFFULL);
                    if (!WriteReg(dst, rZ)) return false;
                    return _HandleExceptions(ropExc, injTetra, m_pc, rY, rZ);
                }
                else
                {
                    _SetError("Unsupported RESUME ropcode");
                    return false;
                }
            }
            return true;
        }
        case 0xFA:  // SAVE $X, 0
        {
            if (y != 0 || z != 0 || (uint64_t)x < m_s[MM_rG])
            {
                _SetError("Illegal SAVE (requires Y=0, Z=0, and global register $X >= rG)");
                return false;
            }
            // Push all local registers $0..$(rL-1) plus rL hole (as in PUSHGO $255)
            uint64_t savedL = m_s[MM_rL];
            m_s[MM_rO] += savedL * 8ULL;
            m_s[MM_rL] = 0ULL;
            while (m_s[MM_rS] < m_s[MM_rO])
            {
                if (!_StackStore()) return false;
            }
            if (!m_mem.WriteOcta(m_s[MM_rS], savedL))
            {
                _SetError("Memory page limit exceeded on SAVE");
                return false;
            }
            m_s[MM_rS] += 8ULL;
            ++m_mems;
            // Push globals $rG..$255
            for (uint64_t k = m_s[MM_rG]; k <= 255ULL; ++k)
            {
                if (!m_mem.WriteOcta(m_s[MM_rS], m_g[k]))
                {
                    _SetError("Memory page limit exceeded on SAVE");
                    return false;
                }
                m_s[MM_rS] += 8ULL;
                ++m_mems;
            }
            // Push 12 user-visible special registers in exact TAOCP order
            static const MMSpecialReg kSaveRegs[12] = { MM_rB, MM_rD, MM_rE, MM_rH, MM_rJ, MM_rM,
                                                        MM_rR, MM_rP, MM_rW, MM_rX, MM_rY, MM_rZ };
            for (int32_t i = 0; i < 12; ++i)
            {
                if (!m_mem.WriteOcta(m_s[MM_rS], m_s[kSaveRegs[i]]))
                {
                    _SetError("Memory page limit exceeded on SAVE");
                    return false;
                }
                m_s[MM_rS] += 8ULL;
                ++m_mems;
            }
            // Push final (rG << 56) | rA descriptor octa
            uint64_t desc = (m_s[MM_rG] << 56) | (m_s[MM_rA] & 0x3FFFFULL);
            if (!m_mem.WriteOcta(m_s[MM_rS], desc))
            {
                _SetError("Memory page limit exceeded on SAVE");
                return false;
            }
            m_s[MM_rS] += 8ULL;
            ++m_mems;

            m_s[MM_rO] = m_s[MM_rS];
            destReg = x;
            destVal = m_s[MM_rS] - 8ULL;
            m_g[x] = destVal;
            _MarkRegChanged(x);
            _MarkSpecialChanged(MM_rO);
            _MarkSpecialChanged(MM_rS);
            _MarkSpecialChanged(MM_rL);
            break;
        }
        case 0xFB:  // UNSAVE $Z
        {
            if (x != 0 || y != 0)
            {
                _SetError("Illegal UNSAVE (requires X=0, Y=0)");
                return false;
            }
            uint64_t ptr = (useOverrideYZ ? ovZ : ReadReg(z)) & ~7ULL;
            uint64_t desc = m_mem.ReadOcta(ptr);
            ++m_mems;
            uint64_t newG = (desc >> 56) & 0xFFULL;
            if (newG < 32ULL)
            {
                _SetError("Corrupted context in UNSAVE (rG < 32)");
                return false;
            }
            uint64_t newA = desc & 0x3FFFFULL;

            static const MMSpecialReg kSaveRegs[12] = { MM_rB, MM_rD, MM_rE, MM_rH, MM_rJ, MM_rM,
                                                        MM_rR, MM_rP, MM_rW, MM_rX, MM_rY, MM_rZ };
            for (int32_t i = 11; i >= 0; --i)
            {
                ptr -= 8ULL;
                m_s[kSaveRegs[i]] = m_mem.ReadOcta(ptr);
                _MarkSpecialChanged(kSaveRegs[i]);
                ++m_mems;
            }
            for (int32_t k = 255; k >= (int32_t)newG; --k)
            {
                ptr -= 8ULL;
                m_g[k] = m_mem.ReadOcta(ptr);
                _MarkRegChanged((uint8_t)k);
                ++m_mems;
            }
            // Pop saved rL hole and restore local register window into ring buffer
            ptr -= 8ULL;
            uint64_t savedL = m_mem.ReadOcta(ptr) & 0xFFULL;
            ++m_mems;
            if (savedL > newG) savedL = newG;
            uint64_t newO = ptr - savedL * 8ULL;
            m_s[MM_rG] = newG;
            m_s[MM_rA] = newA;
            m_s[MM_rL] = savedL;
            m_s[MM_rO] = newO;
            m_s[MM_rS] = newO;
            uint64_t alpha = newO >> 3;
            for (uint64_t i = 0; i < savedL; ++i)
            {
                m_l[(alpha + i) & 255U] = m_mem.ReadOcta(newO + i * 8ULL);
                _MarkRegChanged((uint8_t)i);
                ++m_mems;
            }
            _MarkSpecialChanged(MM_rG);
            _MarkSpecialChanged(MM_rA);
            _MarkSpecialChanged(MM_rL);
            _MarkSpecialChanged(MM_rO);
            _MarkSpecialChanged(MM_rS);
            break;
        }
        case 0xFC:  // SYNC
        case 0xFD:  // SWYM
            break;
        case 0xFE:  // GET $X, Z
        {
            if (y != 0 || z >= 32)
            {
                _SetError("Illegal GET operand (Y must be 0, Z must be 0..31)");
                return false;
            }
            destReg = x;
            destVal = m_s[z];
            if (!WriteReg(x, destVal)) return false;
            break;
        }
        case 0xFF:  // TRIP X, Y, Z
        {
            m_s[MM_rW] = nextLoc;
            m_s[MM_rX] = kSignBit64 | (uint64_t)tetra;
            m_s[MM_rY] = ReadReg(y);
            m_s[MM_rZ] = ReadReg(z);
            m_s[MM_rB] = m_g[255];
            m_g[255] = m_s[MM_rJ];
            _MarkSpecialChanged(MM_rW);
            _MarkSpecialChanged(MM_rX);
            _MarkSpecialChanged(MM_rY);
            _MarkSpecialChanged(MM_rZ);
            _MarkSpecialChanged(MM_rB);
            _MarkRegChanged(255);
            m_pc = 0ULL;
            break;
        }
    }

    _RecordTrace(instLoc, tetra, destReg, destVal);
    return _HandleExceptions(exc, tetra, nextLoc, valY, valZ);
}

void MMMachine::_OnMemUndoWrite(uint64_t addr, uint8_t oldVal, void* userData)
{
    UndoEntry* e = (UndoEntry*)userData;
    if (!e || e->deltaOverflow) return;
    if (e->deltaCount >= e->deltaCap)
    {
        int32_t newCap = (e->deltaCap == 0) ? 16 : (e->deltaCap * 2);
        if (newCap > kMaxMemDeltasPerStep) newCap = kMaxMemDeltasPerStep;
        if (e->deltaCount >= newCap)
        {
            e->deltaOverflow = true;
            return;
        }
        MemDelta* nd = ::new (std::nothrow) MemDelta[(size_t)newCap];
        if (!nd)
        {
            e->deltaOverflow = true;
            return;
        }
        if (e->deltas && e->deltaCount > 0)
        {
            std::memcpy(nd, e->deltas, (size_t)e->deltaCount * sizeof(MemDelta));
        }
        delete[] e->deltas;
        e->deltas = nd;
        e->deltaCap = newCap;
    }
    e->deltas[e->deltaCount].addr = addr;
    e->deltas[e->deltaCount].oldVal = oldVal;
    ++e->deltaCount;
}

bool MMMachine::_UpgradeUndoToFullRegs(UndoEntry* e)
{
    if (!e) return false;
    if (e->hasFullRegs) return true;
    if (!e->fullG)
    {
        e->fullG = ::new (std::nothrow) uint64_t[256];
        if (!e->fullG)
        {
            e->deltaOverflow = true;
            return false;
        }
    }
    if (!e->fullL)
    {
        e->fullL = ::new (std::nothrow) uint64_t[256];
        if (!e->fullL)
        {
            e->deltaOverflow = true;
            return false;
        }
    }
    std::memcpy(e->fullG, m_g, sizeof(m_g));
    std::memcpy(e->fullL, m_l, sizeof(m_l));
    // Re-apply any earlier deltas from the same step onto the full snapshot so it reflects pre-step state!
    for (int32_t i = (int32_t)e->regCount - 1; i >= 0; --i)
    {
        if (e->regDeltas[i].kind == 1)
            e->fullG[e->regDeltas[i].slot] = e->regDeltas[i].oldVal;
        else if (e->regDeltas[i].kind == 2)
            e->fullL[e->regDeltas[i].slot] = e->regDeltas[i].oldVal;
    }
    e->hasFullRegs = true;
    return true;
}

void MMMachine::_RecordRegUndo(uint8_t kind, uint8_t slot, uint64_t oldVal)
{
    if (!m_activeUndo || m_activeUndo->hasFullRegs) return;
    if (m_activeUndo->regCount < 4)
    {
        RegDelta& rd = m_activeUndo->regDeltas[m_activeUndo->regCount++];
        rd.kind = kind;
        rd.slot = slot;
        rd.oldVal = oldVal;
    }
    else
    {
        _UpgradeUndoToFullRegs(m_activeUndo);
    }
}

MMMachine::UndoEntry* MMMachine::_BeginUndoSnapshot(bool needsFullRegs)
{
    if (!m_undoRing)
    {
        m_undoRing = ::new (std::nothrow) UndoEntry[kUndoCap];
        if (!m_undoRing) return nullptr;
        std::memset(m_undoRing, 0, sizeof(UndoEntry) * (size_t)kUndoCap);
    }
    UndoEntry* e = &m_undoRing[m_undoHead];
    e->pc = m_pc;
    e->state = m_state;
    e->exitCode = m_exitCode;
    e->steps = m_steps;
    e->mems = m_mems;
    e->oops = m_oops;
    e->callDepth = m_callDepth;
    e->callStackDepth = m_callStackDepth;
    e->hasPoppedFrame = false;
    std::memcpy(e->s, m_s, sizeof(m_s));
    e->hasFullRegs = false;
    e->regCount = 0;
    e->stdoutLen = (size_t)m_stdout.GetDataLength();
    e->stderrLen = (size_t)m_stderr.GetDataLength();
    e->stdinPos = m_stdinPos;
    e->traceHead = m_traceHead;
    e->traceCount = m_traceCount;
    e->deltaCount = 0;
    e->deltaOverflow = false;
    if (needsFullRegs)
    {
        _UpgradeUndoToFullRegs(e);
    }
    return e;
}

void MMMachine::_RecordProfile(uint64_t pc, uint64_t dMems, uint64_t dOops)
{
    if (!m_profile)
    {
        m_profile = ::new (std::nothrow) MMProfileSlot[kProfileCap];
        if (!m_profile) return;
        std::memset(m_profile, 0, sizeof(MMProfileSlot) * (size_t)kProfileCap);
    }
    uint32_t h = (uint32_t)(((pc >> 2) * 2654435761ULL) & (uint64_t)(kProfileCap - 1U));
    for (uint32_t probe = 0; probe < 16U; ++probe)
    {
        MMProfileSlot& slot = m_profile[(h + probe) & (kProfileCap - 1U)];
        if (!slot.used)
        {
            slot.used = true;
            slot.pc = pc;
            slot.count = 1ULL;
            slot.mems = dMems;
            slot.oops = dOops;
            return;
        }
        if (slot.pc == pc)
        {
            ++slot.count;
            slot.mems += dMems;
            slot.oops += dOops;
            return;
        }
    }
}

bool MMMachine::Step()
{
    if (m_state == MM_STATE_HALTED || m_state == MM_STATE_ERROR)
    {
        return false;
    }

    uint64_t instLoc = m_pc & ~3ULL;
    uint32_t tetra = m_mem.ReadTetra(instLoc);
    uint8_t op = (uint8_t)((tetra >> 24) & 0xFFU);

    UndoEntry* undo = nullptr;
    if (m_undoEnabled)
    {
        bool needsFullRegs = (op == 0x00U || op == 0xBEU || op == 0xBFU || op == 0xF2U || op == 0xF3U || op == 0xF6U ||
                               op == 0xF7U || op == 0xF8U || op == 0xF9U || op == 0xFAU || op == 0xFBU || op == 0xFFU);
        undo = _BeginUndoSnapshot(needsFullRegs);
        if (undo)
        {
            m_activeUndo = undo;
            m_mem.SetUndoHook(&MMMachine::_OnMemUndoWrite, undo);
        }
    }

    _ClearChangeMasks();
    m_mem.ClearLastWrite();
    m_breakReason = "";
    m_watchHitAddr = 0ULL;

    uint64_t prevMems = m_mems;
    uint64_t prevOops = m_oops;
    ++m_steps;
    m_state = MM_STATE_PAUSED;

    bool ok = _ExecuteTetra(tetra, instLoc, false, 0ULL, 0ULL);
    _RecordProfile(instLoc, m_mems - prevMems, m_oops - prevOops);

    m_activeUndo = nullptr;
    m_mem.SetUndoHook(nullptr, nullptr);
    if (undo)
    {
        if (undo->deltaOverflow)
        {
            ClearUndoHistory();
        }
        else
        {
            m_undoHead = (m_undoHead + 1) % kUndoCap;
            if (m_undoCount < kUndoCap) ++m_undoCount;
        }
    }
    return ok;
}

bool MMMachine::StepBack()
{
    if (!m_undoRing || m_undoCount <= 0) return false;

    int32_t slot = (m_undoHead + kUndoCap - 1) % kUndoCap;
    UndoEntry& e = m_undoRing[slot];
    if (e.deltaOverflow) return false;

    m_activeUndo = nullptr;
    m_mem.SetUndoHook(nullptr, nullptr);

    uint64_t prevReg[256];
    uint64_t prevSpec[32];
    for (int32_t i = 0; i < 256; ++i)
        prevReg[i] = ReadReg((uint8_t)i);
    std::memcpy(prevSpec, m_s, sizeof(m_s));

    _ClearChangeMasks();
    m_mem.ClearLastWrite();
    m_mem.ClearWatchHit();

    // Replay byte deltas in reverse chronological order
    for (int32_t i = e.deltaCount - 1; i >= 0; --i)
    {
        m_mem.WriteByte(e.deltas[i].addr, e.deltas[i].oldVal);
    }
    e.deltaCount = 0;

    if (e.hasFullRegs && e.fullG && e.fullL)
    {
        std::memcpy(m_g, e.fullG, sizeof(m_g));
        std::memcpy(m_l, e.fullL, sizeof(m_l));
    }
    else
    {
        for (int32_t i = (int32_t)e.regCount - 1; i >= 0; --i)
        {
            if (e.regDeltas[i].kind == 1)
                m_g[e.regDeltas[i].slot] = e.regDeltas[i].oldVal;
            else if (e.regDeltas[i].kind == 2)
                m_l[e.regDeltas[i].slot] = e.regDeltas[i].oldVal;
        }
    }
    std::memcpy(m_s, e.s, sizeof(m_s));

    m_pc = e.pc;
    m_state = (e.state == MM_STATE_READY) ? MM_STATE_READY : MM_STATE_PAUSED;
    m_exitCode = e.exitCode;
    m_steps = e.steps;
    m_mems = e.mems;
    m_oops = e.oops;
    m_callDepth = e.callDepth;
    m_callStackDepth = e.callStackDepth;
    if (e.hasPoppedFrame && m_callStackDepth > 0 && m_callStackDepth <= kMaxCallStack)
    {
        m_callStack[m_callStackDepth - 1] = e.poppedFrame;
    }
    m_stdinPos = e.stdinPos;
    m_traceHead = e.traceHead;
    m_traceCount = e.traceCount;
    m_lastError = "";
    m_breakReason = "";
    m_watchHitAddr = 0ULL;

    if ((size_t)m_stdout.GetDataLength() > e.stdoutLen)
    {
        m_stdout = m_stdout.Left((int32_t)e.stdoutLen);
    }
    if ((size_t)m_stderr.GetDataLength() > e.stderrLen)
    {
        m_stderr = m_stderr.Left((int32_t)e.stderrLen);
    }

    for (int32_t i = 0; i < 256; ++i)
    {
        if (ReadReg((uint8_t)i) != prevReg[i]) _MarkRegChanged((uint8_t)i);
    }
    for (int32_t i = 0; i < 32; ++i)
    {
        if (m_s[i] != prevSpec[i]) _MarkSpecialChanged((MMSpecialReg)i);
    }

    m_undoHead = slot;
    --m_undoCount;
    return true;
}

bool MMMachine::StepOver(uint64_t maxSteps, std::atomic<int32_t>* cancelFlag)
{
    if (m_state == MM_STATE_HALTED || m_state == MM_STATE_ERROR) return false;
    uint32_t nextTetra = m_mem.ReadTetra(m_pc & ~3ULL);
    uint8_t op = (uint8_t)((nextTetra >> 24) & 0xFFU);
    if (op != 0xF2 && op != 0xF3 && op != 0xBE && op != 0xBF)
    {
        return Step();
    }
    int32_t targetDepth = m_callDepth;
    if (!Step()) return false;
    uint64_t ran = 1ULL;
    while (m_callDepth > targetDepth && m_state == MM_STATE_PAUSED && ran < maxSteps)
    {
        if (cancelFlag && cancelFlag->load(std::memory_order_acquire) != 0) break;
        if (m_bpCount > 0 && HasBreakpoint(m_pc))
        {
            m_state = MM_STATE_BREAKPOINT;
            m_breakReason = "breakpoint";
            break;
        }
        m_mem.ClearWatchHit();
        if (!Step()) return false;
        ++ran;
        if (m_state == MM_STATE_PAUSED && m_mem.WatchHit())
        {
            m_state = MM_STATE_BREAKPOINT;
            m_breakReason = "watchpoint";
            m_watchHitAddr = m_mem.WatchHitAddr();
            break;
        }
    }
    return true;
}

bool MMMachine::StepOut(uint64_t maxSteps, std::atomic<int32_t>* cancelFlag)
{
    if (m_state == MM_STATE_HALTED || m_state == MM_STATE_ERROR) return false;
    if (m_callDepth <= 0)
    {
        return Step();
    }
    int32_t targetDepth = m_callDepth - 1;
    uint64_t ran = 0ULL;
    while (m_callDepth > targetDepth && m_state != MM_STATE_HALTED && m_state != MM_STATE_ERROR && ran < maxSteps)
    {
        if (cancelFlag && cancelFlag->load(std::memory_order_acquire) != 0) break;
        if (ran > 0 && m_bpCount > 0 && HasBreakpoint(m_pc))
        {
            m_state = MM_STATE_BREAKPOINT;
            m_breakReason = "breakpoint";
            break;
        }
        m_mem.ClearWatchHit();
        if (!Step()) return false;
        ++ran;
        if (m_state == MM_STATE_PAUSED && m_mem.WatchHit())
        {
            m_state = MM_STATE_BREAKPOINT;
            m_breakReason = "watchpoint";
            m_watchHitAddr = m_mem.WatchHitAddr();
            break;
        }
    }
    return true;
}

uint64_t MMMachine::Run(uint64_t maxSteps, std::atomic<int32_t>* cancelFlag)
{
    if (m_state == MM_STATE_HALTED || m_state == MM_STATE_ERROR) return 0ULL;
    uint64_t count = 0ULL;
    while (count < maxSteps)
    {
        if (cancelFlag && cancelFlag->load(std::memory_order_acquire) != 0)
        {
            m_state = MM_STATE_PAUSED;
            break;
        }
        // Check breakpoint (skip on first step if resuming right from a breakpoint)
        if (count > 0 && m_bpCount > 0 && HasBreakpoint(m_pc))
        {
            m_state = MM_STATE_BREAKPOINT;
            m_breakReason = "breakpoint";
            break;
        }
        m_mem.ClearWatchHit();
        if (!Step()) break;
        ++count;
        if (m_state == MM_STATE_HALTED || m_state == MM_STATE_ERROR) break;
        if (m_mem.WatchHit())
        {
            m_state = MM_STATE_BREAKPOINT;
            m_breakReason = "watchpoint";
            m_watchHitAddr = m_mem.WatchHitAddr();
            break;
        }
    }
    return count;
}

MMString MMMachine::ExportRegistersJson() const
{
    MMString j("{");
    j.Append("\"pc\":\"");
    j.Append(MMOpcodes::FormatHex64(m_pc));
    j.Append("\",\"rL\":");
    j.Append(MMJson::Num((int64_t)m_s[MM_rL]));
    j.Append(",\"rG\":");
    j.Append(MMJson::Num((int64_t)m_s[MM_rG]));
    j.Append(",\"rO\":\"");
    j.Append(MMOpcodes::FormatHex64(m_s[MM_rO]));
    j.Append("\",\"rS\":\"");
    j.Append(MMOpcodes::FormatHex64(m_s[MM_rS]));
    j.Append("\",\"rA\":");
    j.Append(MMJson::Num((int64_t)m_s[MM_rA]));
    j.Append(",\"callDepth\":");
    j.Append(MMJson::Num(m_callDepth));
    j.Append(",\"undoDepth\":");
    j.Append(MMJson::Num(m_undoCount));

    // General registers (0..255)
    j.Append(",\"general\":[");
    for (int32_t i = 0; i < 256; ++i)
    {
        if (i > 0) j.Append(",");
        uint64_t v = ReadReg((uint8_t)i);
        const char* kind = ((uint64_t)i >= m_s[MM_rG]) ? "G" : (((uint64_t)i < m_s[MM_rL]) ? "L" : "M");
        char decBuf[32];
        std::snprintf(decBuf, sizeof(decBuf), "%lld", (long long)(int64_t)v);
        j.Append("{\"i\":");
        j.Append(MMJson::Num(i));
        j.Append(",\"k\":\"");
        j.Append(kind);
        j.Append("\",\"hex\":\"");
        j.Append(MMOpcodes::FormatHex64(v));
        j.Append("\",\"dec\":\"");
        j.Append(decBuf);
        j.Append("\",\"chg\":");
        j.Append(MMJson::Bool(WasRegChanged((uint8_t)i)));
        j.Append("}");
    }
    j.Append("],\"special\":[");
    for (int32_t i = 0; i < 32; ++i)
    {
        if (i > 0) j.Append(",");
        j.Append("{\"i\":");
        j.Append(MMJson::Num(i));
        j.Append(",\"name\":\"");
        j.Append(MMOpcodes::SpecialRegName((uint8_t)i));
        j.Append("\",\"hex\":\"");
        j.Append(MMOpcodes::FormatHex64(m_s[i]));
        j.Append("\",\"chg\":");
        j.Append(MMJson::Bool(WasSpecialChanged((MMSpecialReg)i)));
        j.Append("}");
    }
    j.Append("]}");
    return j;
}

MMString MMMachine::ExportTraceJson() const
{
    MMString j("[");
    for (int32_t i = 0; i < m_traceCount; ++i)
    {
        const MMTraceEntry* e = GetTraceEntry(i);
        if (!e) continue;
        if (i > 0) j.Append(",");
        j.Append("{\"step\":");
        j.Append(MMJson::Num(e->stepNum));
        j.Append(",\"pc\":\"");
        j.Append(MMOpcodes::FormatHex64(e->pc));
        j.Append("\",\"tetra\":\"");
        j.Append(MMOpcodes::FormatHex32(e->tetra));
        j.Append("\",\"asm\":\"");
        j.Append(MMJson::Esc(e->disasm));
        j.Append("\",\"dest\":");
        j.Append(MMJson::Num(e->destReg));
        j.Append(",\"val\":\"");
        j.Append(MMOpcodes::FormatHex64(e->resultVal));
        j.Append("\"}");
    }
    j.Append("]");
    return j;
}

MMString MMMachine::ExportCallStackJson() const
{
    MMString j("[");
    for (int32_t i = m_callStackDepth - 1; i >= 0; --i)
    {
        if (i < m_callStackDepth - 1) j.Append(",");
        const MMCallFrame& fr = m_callStack[i];
        j.Append("{\"depth\":");
        j.Append(MMJson::Num(i + 1));
        j.Append(",\"callPc\":\"");
        j.Append(MMOpcodes::FormatHex64(fr.callPc));
        j.Append("\",\"targetPc\":\"");
        j.Append(MMOpcodes::FormatHex64(fr.targetPc));
        j.Append("\",\"returnPc\":\"");
        j.Append(MMOpcodes::FormatHex64(fr.returnPc));
        j.Append("\",\"rO\":\"");
        j.Append(MMOpcodes::FormatHex64(fr.rO));
        j.Append("\",\"hole\":");
        j.Append(MMJson::Num((int32_t)fr.holeReg));
        j.Append("}");
    }
    j.Append("]");
    return j;
}

int32_t MMMachine::CollectTopProfile(MMProfileSlot* outSlots, int32_t maxSlots) const
{
    if (!m_profile || !outSlots || maxSlots <= 0) return 0;
    int32_t n = 0;
    for (uint32_t i = 0; i < kProfileCap; ++i)
    {
        if (!m_profile[i].used) continue;
        // Insertion into top-maxSlots sorted descending by oops, tie-break count
        const MMProfileSlot& s = m_profile[i];
        int32_t pos = n;
        while (pos > 0 && (s.oops > outSlots[pos - 1].oops ||
                           (s.oops == outSlots[pos - 1].oops && s.count > outSlots[pos - 1].count)))
        {
            if (pos < maxSlots) outSlots[pos] = outSlots[pos - 1];
            --pos;
        }
        if (pos < maxSlots)
        {
            outSlots[pos] = s;
            if (n < maxSlots) ++n;
        }
    }
    return n;
}

MMString MMMachine::ExportProfileJson(int32_t maxEntries) const
{
    if (maxEntries <= 0) maxEntries = 64;
    if (maxEntries > 256) maxEntries = 256;
    MMProfileSlot buf[256];
    int32_t n = CollectTopProfile(buf, maxEntries);
    MMString j("[");
    for (int32_t i = 0; i < n; ++i)
    {
        if (i > 0) j.Append(",");
        j.Append("{\"pc\":\"");
        j.Append(MMOpcodes::FormatHex64(buf[i].pc));
        j.Append("\",\"count\":");
        j.Append(MMJson::Num(buf[i].count));
        j.Append(",\"mems\":");
        j.Append(MMJson::Num(buf[i].mems));
        j.Append(",\"oops\":");
        j.Append(MMJson::Num(buf[i].oops));
        j.Append("}");
    }
    j.Append("]");
    return j;
}

MMString MMMachine::ExportWatchpointsJson() const
{
    MMString j("[");
    int32_t n = m_mem.GetWatchpointCount();
    for (int32_t i = 0; i < n; ++i)
    {
        const MMMemory::Watchpoint* w = m_mem.GetWatchpoint(i);
        if (!w) continue;
        if (i > 0) j.Append(",");
        j.Append("{\"addr\":\"");
        j.Append(MMOpcodes::FormatHex64(w->addr));
        j.Append("\",\"len\":");
        j.Append(MMJson::Num((int32_t)w->len));
        j.Append("}");
    }
    j.Append("]");
    return j;
}
