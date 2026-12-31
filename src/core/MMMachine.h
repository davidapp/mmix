#pragma once
#include "MMTypes.h"
//
//  MMMachine.h - Complete TAOCP MMIX Virtual Machine, Register Stack, OS Traps & Debugger.
//
//  Implements all 256 MMIX opcodes (0x00..0xFF), 256 general-purpose registers with true
//  hardware register stack ring + memory backing (rL, rG, rO, rS, rJ, PUSHJ/PUSHGO/POP/
//  SAVE/UNSAVE), all 32 special registers, TRIP/RESUME (ropcode 0/1/2), arithmetic exception
//  trips (rA DVWIOUZX), sandboxed OS TRAP I/O (Halt/Fopen/Fclose/Fread/Fgets/Fgetws/Fwrite/
//  Fputs/Fputws/Fseek/Ftell), breakpoints, execution tracing, and mems/oops cycle accounting.
//

#include "MMArith.h"
#include "MMMemory.h"
#include "MMOpcodes.h"

enum MMRunState : int32_t
{
    MM_STATE_READY = 0,
    MM_STATE_PAUSED = 1,
    MM_STATE_BREAKPOINT = 2,
    MM_STATE_HALTED = 3,
    MM_STATE_ERROR = 4
};

struct MMTraceEntry
{
    uint64_t stepNum;
    uint64_t pc;
    uint32_t tetra;
    mutable MMString disasm;
    mutable bool disasmValid;
    uint64_t resultVal;
    int32_t destReg;  // 0..255 or -1
};

struct MMCallFrame
{
    uint64_t callPc;
    uint64_t targetPc;
    uint64_t returnPc;
    uint64_t rO;
    uint8_t holeReg;
};

struct MMProfileSlot
{
    uint64_t pc;
    uint64_t count;
    uint64_t mems;
    uint64_t oops;
    bool used;
};

class MMMachine
{
public:
    static const int32_t kTraceCap = 64;
    static const int32_t kUndoCap = 256;
    static const int32_t kMaxMemDeltasPerStep = 4096;
    static const int32_t kMaxBreakpoints = 128;
    static const int32_t kMaxCallStack = 64;
    static const uint32_t kProfileCap = 2048U;
    static const int32_t kMaxVfsFiles = 32;
    static const size_t kMaxOutputBytes = 262144;  // 256 KB stdout/stderr cap

    MMMachine();
    ~MMMachine();

    // Reset CPU, memory, I/O streams, VFS, breakpoints (optional), and stats.
    void Reset(bool keepBreakpoints = false);

    // TAOCP startup convention: populate Pool_Segment with argv[0..argc-1] + nullptr
    // and initialize $0 = argc, $1 = argv (rL >= 2).
    bool InitCommandLineArgs(const char* argLine, const char* progName = "mmix");

    // Register access (respects local/marginal/global semantics)
    uint64_t ReadReg(uint8_t idx) const;
    bool WriteReg(uint8_t idx, uint64_t val);
    uint64_t ReadGlobalRaw(uint8_t idx) const
    {
        return m_g[idx];
    }
    void WriteGlobalInit(uint8_t idx, uint64_t val);  // For loader/GREG init

    uint64_t GetSpecial(MMSpecialReg reg) const
    {
        return m_s[(uint8_t)reg];
    }
    void SetSpecialInit(MMSpecialReg reg, uint64_t val);  // For loader init

    // Interactive debugger live editing (safe validation)
    bool EditReg(uint8_t idx, uint64_t val);
    bool EditSpecial(MMSpecialReg reg, uint64_t val);
    bool EditMemoryByte(uint64_t addr, uint8_t val);

    // Program counter & state
    uint64_t GetPC() const
    {
        return m_pc;
    }
    void SetPC(uint64_t pc)
    {
        m_pc = pc & ~3ULL;
    }
    MMRunState GetState() const
    {
        return m_state;
    }
    const MMString& GetLastError() const
    {
        return m_lastError;
    }
    int64_t GetExitCode() const
    {
        return m_exitCode;
    }

    // Execution control
    void SetUndoEnabled(bool enabled)
    {
        m_undoEnabled = enabled;
    }
    bool IsUndoEnabled() const
    {
        return m_undoEnabled;
    }
    bool Step();
    bool StepBack();
    int32_t GetUndoDepth() const
    {
        return m_undoCount;
    }
    void ClearUndoHistory();
    bool StepOver(uint64_t maxSteps = 2000000ULL, std::atomic<int32_t>* cancelFlag = nullptr);
    bool StepOut(uint64_t maxSteps = 2000000ULL, std::atomic<int32_t>* cancelFlag = nullptr);
    uint64_t Run(uint64_t maxSteps = 2000000ULL, std::atomic<int32_t>* cancelFlag = nullptr);

    // Breakpoints (by instruction address) & Memory Watchpoints (on write)
    void ClearBreakpoints();
    bool AddBreakpoint(uint64_t addr);
    bool RemoveBreakpoint(uint64_t addr);
    bool HasBreakpoint(uint64_t addr) const;
    int32_t GetBreakpointCount() const
    {
        return m_bpCount;
    }
    uint64_t GetBreakpoint(int32_t idx) const
    {
        return (idx >= 0 && idx < m_bpCount) ? m_breakpoints[idx] : 0ULL;
    }

    void ClearWatchpoints()
    {
        m_mem.ClearWatchpoints();
    }
    bool AddWatchpoint(uint64_t addr, uint32_t len = 8U)
    {
        return m_mem.AddWatchpoint(addr, len);
    }
    bool RemoveWatchpoint(uint64_t addr)
    {
        return m_mem.RemoveWatchpoint(addr);
    }
    int32_t GetWatchpointCount() const
    {
        return m_mem.GetWatchpointCount();
    }
    const MMMemory::Watchpoint* GetWatchpoint(int32_t idx) const
    {
        return m_mem.GetWatchpoint(idx);
    }
    const MMString& GetBreakReason() const
    {
        return m_breakReason;
    }
    uint64_t GetWatchHitAddr() const
    {
        return m_watchHitAddr;
    }

    // Memory & I/O
    MMMemory& Memory()
    {
        return m_mem;
    }
    const MMMemory& Memory() const
    {
        return m_mem;
    }

    void SetStdIn(const char* text);
    const MMString& GetStdOut() const
    {
        return m_stdout;
    }
    const MMString& GetStdErr() const
    {
        return m_stderr;
    }
    void ClearConsole();

    // Counters & debugger diff
    uint64_t GetStepCount() const
    {
        return m_steps;
    }
    uint64_t GetMems() const
    {
        return m_mems;
    }
    uint64_t GetOops() const
    {
        return m_oops;
    }
    int32_t GetCallDepth() const
    {
        return m_callDepth;
    }
    bool WasRegChanged(uint8_t idx) const;
    bool WasSpecialChanged(MMSpecialReg reg) const;

    // Trace inspection
    int32_t GetTraceCount() const
    {
        return m_traceCount;
    }
    const MMTraceEntry* GetTraceEntry(int32_t chronologicalIdx) const;

    // Call stack & per-PC execution profiler
    int32_t GetCallStackDepth() const
    {
        return m_callStackDepth;
    }
    const MMCallFrame* GetCallFrame(int32_t idx) const
    {
        return (idx >= 0 && idx < m_callStackDepth) ? &m_callStack[idx] : nullptr;
    }
    int32_t CollectTopProfile(MMProfileSlot* outSlots, int32_t maxSlots) const;

    // JSON export for IDE debugger UI
    MMString ExportRegistersJson() const;
    MMString ExportTraceJson() const;
    MMString ExportCallStackJson() const;
    MMString ExportProfileJson(int32_t maxEntries = 256) const;
    MMString ExportWatchpointsJson() const;

private:
    MM_DISALLOW_COPY_AND_ASSIGN(MMMachine);

    struct VfsFile
    {
        bool open;
        int32_t mode;  // 0..4 (TextRead..BinaryReadWrite)
        MMString name;
        MMBuffer content;
        size_t pos;
    };

    struct MemDelta
    {
        uint64_t addr;
        uint8_t oldVal;
    };

    struct RegDelta
    {
        uint8_t kind;  // 1 = global m_g[slot], 2 = local m_l[slot]
        uint8_t slot;
        uint64_t oldVal;
    };

    struct UndoEntry
    {
        uint64_t pc;
        MMRunState state;
        int64_t exitCode;
        uint64_t steps;
        uint64_t mems;
        uint64_t oops;
        int32_t callDepth;
        int32_t callStackDepth;
        bool hasPoppedFrame;
        MMCallFrame poppedFrame;
        uint64_t s[32];
        bool hasFullRegs;
        uint64_t* fullG;
        uint64_t* fullL;
        uint8_t regCount;
        RegDelta regDeltas[4];
        size_t stdoutLen;
        size_t stderrLen;
        size_t stdinPos;
        int32_t traceHead;
        int32_t traceCount;
        MemDelta* deltas;
        int32_t deltaCount;
        int32_t deltaCap;
        bool deltaOverflow;
    };

    static void _OnMemUndoWrite(uint64_t addr, uint8_t oldVal, void* userData);
    UndoEntry* _BeginUndoSnapshot(bool needsFullRegs);
    bool _UpgradeUndoToFullRegs(UndoEntry* e);
    void _RecordRegUndo(uint8_t kind, uint8_t slot, uint64_t oldVal);
    void _FreeUndoRing();
    void _RecordProfile(uint64_t pc, uint64_t dMems, uint64_t dOops);

    void _MarkRegChanged(uint8_t idx);
    void _MarkSpecialChanged(MMSpecialReg reg);
    void _ClearChangeMasks();
    void _RecordTrace(uint64_t pc, uint32_t tetra, int32_t destReg, uint64_t resultVal);

    bool _StackStore();
    bool _StackLoad();
    bool _ExecuteTetra(uint32_t tetra, uint64_t instLoc, bool useOverrideYZ, uint64_t ovY, uint64_t ovZ);
    bool _HandleExceptions(uint32_t exc, uint32_t tetra, uint64_t nextLoc, uint64_t opY, uint64_t opZ);
    bool _HandleTrap(uint8_t x, uint8_t y, uint8_t z);
    void _AppendOutput(MMString& dst, const char* data, size_t len);
    void _SetError(const char* msg);

    int32_t _FindVfsByName(const char* name) const;
    MMString _ReadGuestCString(uint64_t addr, size_t maxLen) const;

    MMMemory m_mem;

    uint64_t m_g[256];  // Global registers (active for idx >= rG)
    uint64_t m_l[256];  // Hardware local register stack ring
    uint64_t m_s[32];   // Special registers rB..rZZ

    uint64_t m_pc;
    MMRunState m_state;
    MMString m_lastError;
    int64_t m_exitCode;

    uint64_t m_steps;
    uint64_t m_mems;
    uint64_t m_oops;
    int32_t m_callDepth;

    // Debugger change highlights from last step
    uint64_t m_changedRegBits[4];
    uint32_t m_changedSpecialBits;

    // Execution trace ring
    MMTraceEntry m_trace[kTraceCap];
    int32_t m_traceHead;
    int32_t m_traceCount;

    // Time-travel reverse debugging undo ring (lazily allocated)
    bool m_undoEnabled;
    UndoEntry* m_undoRing;
    UndoEntry* m_activeUndo;
    int32_t m_undoHead;
    int32_t m_undoCount;

    // Call stack frames (PUSHJ/PUSHGO -> POP)
    MMCallFrame m_callStack[kMaxCallStack];
    int32_t m_callStackDepth;

    // Per-PC execution profiler table (lazily allocated)
    MMProfileSlot* m_profile;

    // Breakpoints & watchpoint hit metadata
    uint64_t m_breakpoints[kMaxBreakpoints];
    int32_t m_bpCount;
    MMString m_breakReason;
    uint64_t m_watchHitAddr;

    // Console & sandboxed VFS
    MMString m_stdin;
    size_t m_stdinPos;
    MMString m_stdout;
    MMString m_stderr;
    VfsFile m_vfs[kMaxVfsFiles];
    // Persistent named VFS storage (so Fclose + Fopen(TextRead) sees written data!)
    struct VfsBlob
    {
        bool used;
        MMString name;
        MMBuffer data;
    };
    VfsBlob m_vfsStorage[kMaxVfsFiles];
};
