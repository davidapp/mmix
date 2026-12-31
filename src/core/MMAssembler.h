#pragma once
#include "MMTypes.h"
//
//  MMAssembler.h - Complete two-pass TAOCP MMIXAL Assembler.
//
//  Supports all 256 MMIX opcodes, pseudo-ops (LOC, IS, GREG, LOCAL, BYTE, WYDE, TETRA,
//  OCTA, PREFIX, BSPEC/ESPEC), convenience forms (SET, LDA, 2-op loads/stores with GREG
//  auto-base resolution, forward/backward relative branches), local labels (0H..9H / 0F..9F
//  / 0B..9B), 3-level TAOCP expression evaluator, source-line <-> address mapping,
//  and direct loading into MMMachine.
//

#include "MMMachine.h"

struct MMAsmError
{
    int32_t line;  // 1-based source line
    MMString message;
};

struct MMAsmSymbol
{
    MMString name;
    uint64_t value;
    bool isReg;
    bool isPredefined;
    int32_t defLine;
};

struct MMAsmInstr
{
    uint64_t addr;
    uint32_t tetra;
    int32_t line;  // 1-based source line
    MMString disasm;
};

struct MMAsmSegment
{
    uint64_t addr;
    MMBuffer bytes;
};

struct MMAsmGregInit
{
    uint8_t regNum;
    uint64_t value;
    int32_t line;
};

class MMAsmResult
{
public:
    MMAsmResult();
    ~MMAsmResult();

    void Clear();

    bool ok;
    uint64_t entryPoint;
    uint8_t globalThreshold;  // Final rG (32..255)

    // Errors
    int32_t ErrorCount() const
    {
        return m_errCount;
    }
    const MMAsmError* ErrorAt(int32_t idx) const
    {
        return (idx >= 0 && idx < m_errCount) ? &m_errors[idx] : nullptr;
    }

    // User-defined symbols (non-predefined)
    int32_t SymbolCount() const
    {
        return m_symCount;
    }
    const MMAsmSymbol* SymbolAt(int32_t idx) const
    {
        return (idx >= 0 && idx < m_symCount) ? &m_symbols[idx] : nullptr;
    }

    // Assembled instructions (for disassembly view & line<->PC map)
    int32_t InstrCount() const
    {
        return m_instrCount;
    }
    const MMAsmInstr* InstrAt(int32_t idx) const
    {
        return (idx >= 0 && idx < m_instrCount) ? &m_instrs[idx] : nullptr;
    }

    // GREG initializations
    int32_t GregCount() const
    {
        return m_gregCount;
    }
    const MMAsmGregInit* GregAt(int32_t idx) const
    {
        return (idx >= 0 && idx < m_gregCount) ? &m_gregs[idx] : nullptr;
    }

    // Memory segments to load
    int32_t SegmentCount() const
    {
        return m_segCount;
    }
    const MMAsmSegment* SegmentAt(int32_t idx) const
    {
        return (idx >= 0 && idx < m_segCount) ? &m_segs[idx] : nullptr;
    }

    // Lookup helpers
    int32_t LineForAddr(uint64_t addr) const;  // 1-based line or -1
    bool AddrForLine(int32_t line, uint64_t* outAddr) const;
    bool FindSymbol(const char* name, uint64_t* outVal, bool* outIsReg = nullptr) const;
    bool FindSymbolByAddr(uint64_t addr, MMString* outName) const;

    // Load assembled program into a fresh (or reset) MMMachine
    bool LoadInto(MMMachine& vm, bool keepBreakpoints = true) const;

    // Export disassembly, symbols, and diagnostics as JSON
    MMString ExportJson() const;

    // Internal mutators used by MMAssembler
    bool AddError(int32_t line, const char* msg);
    bool AddSymbol(const char* name, uint64_t val, bool isReg, bool isPredefined, int32_t defLine);
    bool AddInstr(uint64_t addr, uint32_t tetra, int32_t line, const char* disasm);
    bool AddGreg(uint8_t regNum, uint64_t val, int32_t line);
    bool EmitBytes(uint64_t addr, const uint8_t* data, size_t len);

private:
    MM_DISALLOW_COPY_AND_ASSIGN(MMAsmResult);

    MMAsmError* m_errors;
    int32_t m_errCount;
    int32_t m_errCap;

    MMAsmSymbol* m_symbols;
    int32_t m_symCount;
    int32_t m_symCap;

    MMAsmInstr* m_instrs;
    int32_t m_instrCount;
    int32_t m_instrCap;

    MMAsmGregInit* m_gregs;
    int32_t m_gregCount;
    int32_t m_gregCap;

    MMAsmSegment* m_segs;
    int32_t m_segCount;
    int32_t m_segCap;
};

class MMAssembler
{
public:
    static bool Assemble(const char* source, MMAsmResult& outResult);
};
