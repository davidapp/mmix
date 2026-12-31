//
//  main.cpp - mmix: Cross-platform headless TAOCP MMIX assembler & virtual machine CLI.
//

#include "core/MMTypes.h"
#include "core/MMAssembler.h"
#include "core/MMMachine.h"
#include "core/MMObject.h"
#include "core/MMOpcodes.h"
#include "core/MMStore.h"
#include "core/MMVersion.h"

namespace
{

static bool _HasUnsafeUncPrefix(const char* path)
{
    if (!path || path[0] == 0) return true;
    if ((path[0] == '\\' && path[1] == '\\') || (path[0] == '/' && path[1] == '/')) return true;
    if (std::strstr(path, "://") != nullptr) return true;
    for (const char* p = path; *p != 0; ++p)
    {
        if ((uint8_t)*p < 32U) return true;
    }
    return false;
}

static bool _ReadFileBytes(const char* path, MMBuffer& outBuf)
{
    if (_HasUnsafeUncPrefix(path)) return false;
    return MMStorage::ReadFileBytes(path, outBuf, 16 * 1024 * 1024);
}

static void _PrintUsage()
{
    std::printf(
        "mmix v%s - TAOCP MMIX Virtual Machine & MMIXAL Assembler\n"
        "Usage:\n"
        "  mmix <program.mms|program.mmo> [options]\n"
        "  mmix --preset <0..%d> [options]\n"
        "  mmix --list-presets\n"
        "  mmix --list-exercises\n"
        "  mmix --selftest\n"
        "\nOptions:\n"
        "  --disasm           Print assembled listing\n"
        "  --trace            Print execution trace (last 64 steps)\n"
        "  --regs             Print non-zero general & special registers after run\n"
        "  --profile          Print top-20 hotspot PCs (exec count, mems, oops)\n"
        "  --no-undo          Disable StepBack undo buffer for maximum execution speed\n"
        "  --stdin <text>     Provide standard input text for Fgets/Fread\n"
        "  --args <text>      Provide command-line argv tokens in Pool_Segment ($0/$1)\n"
        "  --emit-mmo <path>  Write assembled Knuth .mmo binary object to <path>\n"
        "  --assemble-only    Assemble (and emit .mmo if given) without running\n"
        "  --max-steps <N>    Maximum execution steps (default 2000000)\n"
        "  --version          Print version\n",
        MM_VER_DOTSTR, MMStore::GetPresetCount() - 1);
}

static int32_t _RunSelfTest()
{
    int32_t total = MMStore::GetPresetCount();
    int32_t passed = 0;
    for (int32_t i = 0; i < total; ++i)
    {
        const MMPreset* p = MMStore::GetPreset(i);
        if (!p) continue;
        MMAsmResult asmRes;
        if (!MMAssembler::Assemble(p->code, asmRes))
        {
            std::printf("[FAIL] preset %d (%s): assemble failed\n", i, p->id);
            continue;
        }
        MMMachine vm;
        vm.SetUndoEnabled(false);
        asmRes.LoadInto(vm, false);
        if (p->defaultStdIn && p->defaultStdIn[0] != 0)
        {
            vm.SetStdIn(p->defaultStdIn);
        }
        if (p->defaultArgs && p->defaultArgs[0] != 0)
        {
            vm.InitCommandLineArgs(p->defaultArgs);
        }
        vm.Run(5000000ULL, nullptr);
        if (vm.GetState() == MM_STATE_HALTED && vm.GetExitCode() == 0 && !vm.GetStdOut().IsEmpty())
        {
            std::printf("[PASS] preset %d (%s): %llu steps, %llu mems, %llu oops\n", i, p->id,
                            (unsigned long long)vm.GetStepCount(), (unsigned long long)vm.GetMems(),
                            (unsigned long long)vm.GetOops());
            ++passed;
        }
        else
        {
            std::printf("[FAIL] preset %d (%s): state=%d exit=%lld err=%s\n", i, p->id, (int)vm.GetState(),
                            (long long)vm.GetExitCode(), vm.GetLastError().GetStr());
        }
    }
    std::printf("mmix selftest: %d/%d passed\n", passed, total);
    return (passed == total) ? 0 : 1;
}

}  // namespace

int main(int argc, char** argv)
{
    int32_t rc = 0;

    if (argc < 2)
    {
        _PrintUsage();
        return 0;
    }

    const char* filePath = nullptr;
    int32_t presetIdx = -1;
    bool showDisasm = false;
    bool showTrace = false;
    bool showRegs = false;
    bool showProfile = false;
    bool noUndo = false;
    bool assembleOnly = false;
    const char* stdinText = nullptr;
    const char* cmdArgs = nullptr;
    const char* emitMmoPath = nullptr;
    uint64_t maxSteps = 2000000ULL;

    for (int32_t i = 1; i < argc; ++i)
    {
        if (std::strcmp(argv[i], "--help") == 0 || std::strcmp(argv[i], "-h") == 0)
        {
            _PrintUsage();
            return 0;
        }
        if (std::strcmp(argv[i], "--version") == 0)
        {
            std::printf("mmix %s\n", MM_VER_DOTSTR);
            return 0;
        }
        if (std::strcmp(argv[i], "--list-presets") == 0)
        {
            for (int32_t k = 0; k < MMStore::GetPresetCount(); ++k)
            {
                const MMPreset* p = MMStore::GetPreset(k);
                const char* diff = (p->difficulty && p->difficulty[0] != 0) ? p->difficulty : "-";
                std::printf("  [%3d] %-20s %-7s %s\n", k, p->id, diff, p->titleEn);
            }
            return 0;
        }
        if (std::strcmp(argv[i], "--list-exercises") == 0)
        {
            for (int32_t k = 0; k < MMStore::GetPresetCount(); ++k)
            {
                const MMPreset* p = MMStore::GetPreset(k);
                if (!p || !p->difficulty || p->difficulty[0] == 0) continue;
                std::printf("  [%3d] %-20s %-7s %s\n", k, p->id, p->difficulty, p->titleEn);
            }
            return 0;
        }
        if (std::strcmp(argv[i], "--selftest") == 0)
        {
            rc = _RunSelfTest();
            return rc;
        }
        if (std::strcmp(argv[i], "--preset") == 0 && i + 1 < argc)
        {
            presetIdx = std::atoi(argv[++i]);
        }
        else if (std::strcmp(argv[i], "--disasm") == 0)
        {
            showDisasm = true;
        }
        else if (std::strcmp(argv[i], "--trace") == 0)
        {
            showTrace = true;
        }
        else if (std::strcmp(argv[i], "--regs") == 0)
        {
            showRegs = true;
        }
        else if (std::strcmp(argv[i], "--profile") == 0)
        {
            showProfile = true;
        }
        else if (std::strcmp(argv[i], "--no-undo") == 0)
        {
            noUndo = true;
        }
        else if (std::strcmp(argv[i], "--stdin") == 0 && i + 1 < argc)
        {
            stdinText = argv[++i];
        }
        else if (std::strcmp(argv[i], "--args") == 0 && i + 1 < argc)
        {
            cmdArgs = argv[++i];
        }
        else if (std::strcmp(argv[i], "--emit-mmo") == 0 && i + 1 < argc)
        {
            emitMmoPath = argv[++i];
        }
        else if (std::strcmp(argv[i], "--assemble-only") == 0)
        {
            assembleOnly = true;
        }
        else if (std::strcmp(argv[i], "--max-steps") == 0 && i + 1 < argc)
        {
            int64_t v = std::strtoll(argv[++i], nullptr, 10);
            if (v > 0) maxSteps = (uint64_t)v;
        }
        else if (argv[i][0] != '-')
        {
            filePath = argv[i];
        }
        else
        {
            std::printf("Unknown option: %s\n", argv[i]);
            return 2;
        }
    }

    MMAsmResult asmRes;
    if (presetIdx >= 0)
    {
        const MMPreset* p = MMStore::GetPreset(presetIdx);
        if (!p)
        {
            std::printf("Invalid preset index: %d\n", presetIdx);
            return 1;
        }
        if (!stdinText && p->defaultStdIn && p->defaultStdIn[0] != 0)
        {
            stdinText = p->defaultStdIn;
        }
        if (!cmdArgs && p->defaultArgs && p->defaultArgs[0] != 0)
        {
            cmdArgs = p->defaultArgs;
        }
        if (!MMAssembler::Assemble(p->code, asmRes))
        {
            for (int32_t i = 0; i < asmRes.ErrorCount(); ++i)
            {
                const MMAsmError* e = asmRes.ErrorAt(i);
                std::printf("Assembly error (line %d): %s\n", e->line, e->message.GetStr());
            }
            return 1;
        }
    }
    else if (filePath)
    {
        MMBuffer rawBuf;
        if (!_ReadFileBytes(filePath, rawBuf))
        {
            std::printf("Failed to read file: %s\n", filePath);
            return 1;
        }
        if (MMObject::IsMmoBinary(rawBuf.GetBuf(), rawBuf.GetSize()))
        {
            if (!MMObject::LoadMmo(rawBuf.GetBuf(), rawBuf.GetSize(), asmRes))
            {
                for (int32_t i = 0; i < asmRes.ErrorCount(); ++i)
                {
                    const MMAsmError* e = asmRes.ErrorAt(i);
                    std::printf("MMO load error: %s\n", e->message.GetStr());
                }
                return 1;
            }
        }
        else
        {
            MMString source;
            if (rawBuf.GetSize() > 0)
            {
                source = MMString((const char*)rawBuf.GetBuf(), (int32_t)rawBuf.GetSize());
            }
            if (!MMAssembler::Assemble(source.GetStr(), asmRes))
            {
                for (int32_t i = 0; i < asmRes.ErrorCount(); ++i)
                {
                    const MMAsmError* e = asmRes.ErrorAt(i);
                    std::printf("Assembly error (line %d): %s\n", e->line, e->message.GetStr());
                }
                return 1;
            }
        }
    }
    else
    {
        _PrintUsage();
        return 1;
    }

    if (emitMmoPath)
    {
        if (_HasUnsafeUncPrefix(emitMmoPath))
        {
            std::printf("Unsafe --emit-mmo path: %s\n", emitMmoPath);
            return 1;
        }
        MMBuffer mmoBuf;
        if (!MMObject::WriteMmo(asmRes, mmoBuf) || !MMStorage::WriteBufferAtomic(MMString(emitMmoPath), mmoBuf))
        {
            std::printf("Failed to write .mmo file: %s\n", emitMmoPath);
            return 1;
        }
        std::printf("Wrote .mmo object (%u bytes) -> %s\n", (unsigned)mmoBuf.GetSize(), emitMmoPath);
    }

    if (showDisasm)
    {
        std::printf("=== Disassembly (entry=#%016llx, rG=%u) ===\n", (unsigned long long)asmRes.entryPoint,
                        (unsigned)asmRes.globalThreshold);
        for (int32_t i = 0; i < asmRes.InstrCount(); ++i)
        {
            const MMAsmInstr* ins = asmRes.InstrAt(i);
            std::printf("  %016llx  %08x  %-28s  ; line %d\n", (unsigned long long)ins->addr, (unsigned)ins->tetra,
                            ins->disasm.GetStr(), ins->line);
        }
    }

    if (assembleOnly)
    {
        return 0;
    }

    MMMachine vm;
    if (noUndo) vm.SetUndoEnabled(false);
    if (!asmRes.LoadInto(vm, false))
    {
        std::printf("Failed to load assembled program into MMIX memory\n");
        return 1;
    }
    if (stdinText) vm.SetStdIn(stdinText);
    if (cmdArgs && cmdArgs[0] != 0) vm.InitCommandLineArgs(cmdArgs, filePath ? filePath : "mmix");

    vm.Run(maxSteps, nullptr);

    if (!vm.GetStdOut().IsEmpty())
    {
        std::printf("%s", vm.GetStdOut().GetStr());
    }
    if (!vm.GetStdErr().IsEmpty())
    {
        std::printf("[stderr] %s", vm.GetStdErr().GetStr());
    }

    if (showTrace)
    {
        std::printf("\n=== Execution Trace (last %d) ===\n", vm.GetTraceCount());
        for (int32_t i = 0; i < vm.GetTraceCount(); ++i)
        {
            const MMTraceEntry* tr = vm.GetTraceEntry(i);
            std::printf("  #%llu  %016llx  %08x  %s\n", (unsigned long long)tr->stepNum, (unsigned long long)tr->pc,
                            (unsigned)tr->tetra, tr->disasm.GetStr());
        }
    }

    if (showRegs)
    {
        std::printf("\n=== Registers (PC=#%016llx, rL=%llu, rG=%llu, steps=%llu, mems=%llu, oops=%llu) ===\n",
                        (unsigned long long)vm.GetPC(), (unsigned long long)vm.GetSpecial(MM_rL),
                        (unsigned long long)vm.GetSpecial(MM_rG), (unsigned long long)vm.GetStepCount(),
                        (unsigned long long)vm.GetMems(), (unsigned long long)vm.GetOops());
        for (int32_t i = 0; i < 256; ++i)
        {
            uint64_t v = vm.ReadReg((uint8_t)i);
            if (v != 0ULL)
            {
                std::printf("  $%-3d = #%016llx (%lld)\n", i, (unsigned long long)v, (long long)(int64_t)v);
            }
        }
    }

    if (showProfile)
    {
        MMProfileSlot top[20];
        int32_t nTop = vm.CollectTopProfile(top, 20);
        uint64_t totalOops = vm.GetOops();
        if (totalOops == 0ULL) totalOops = 1ULL;
        std::printf("\n=== Hotspots Profile (top %d PCs; total steps=%llu, mems=%llu, oops=%llu) ===\n", nTop,
                        (unsigned long long)vm.GetStepCount(), (unsigned long long)vm.GetMems(),
                        (unsigned long long)vm.GetOops());
        for (int32_t i = 0; i < nTop; ++i)
        {
            uint32_t tetra = vm.Memory().ReadTetra(top[i].pc);
            MMString dis = MMOpcodes::Disassemble(top[i].pc, tetra);
            MMString sym;
            asmRes.FindSymbolByAddr(top[i].pc, &sym);
            double pct = 100.0 * (double)top[i].oops / (double)totalOops;
            std::printf("  %2d. #%016llx  %8llu hits  %6llu mems  %8llu oops (%5.1f%%)  %-24s %s\n", i + 1,
                            (unsigned long long)top[i].pc, (unsigned long long)top[i].count,
                            (unsigned long long)top[i].mems, (unsigned long long)top[i].oops, pct, dis.GetStr(),
                            sym.IsEmpty() ? "" : sym.GetStr());
        }
    }

    if (vm.GetState() == MM_STATE_ERROR)
    {
        std::printf("[MMIX ERROR] %s\n", vm.GetLastError().GetStr());
        rc = 1;
    }
    else if (vm.GetState() != MM_STATE_HALTED)
    {
        std::printf("[MMIX STOPPED] step limit (%llu) reached\n", (unsigned long long)maxSteps);
        rc = 1;
    }
    return rc;
}
