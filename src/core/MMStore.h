#pragma once
#include "MMTypes.h"
//
//  MMStore.h - MMIX Studio session state, 256 TAOCP presets (64 examples + 192 exercises), user scripts & JSON views.
//

#include "MMAssembler.h"
#include "MMMachine.h"

struct MMPreset
{
    const char* id;
    const char* title;
    const char* titleEn;
    const char* category;
    const char* difficulty;
    const char* defaultStdIn;
    const char* defaultArgs;
    const char* code;
};

struct MMUserScript
{
    MMString id;
    MMString title;
    MMString code;
};

class MMStore
{
public:
    static void Init();
    static void Clear();

    static MMString DataDir();
    static MMString ConfigPath();
    static MMString GetLangTag();
    static bool SetLangTag(const char* tag);

    // Built-in TAOCP presets
    static int32_t GetPresetCount();
    static const MMPreset* GetPreset(int32_t idx);

    // User scripts (persisted in MMIX Studio data dir)
    static int32_t GetUserScriptCount();
    static MMString SaveUserScript(const char* id, const char* title, const char* code);
    static bool RemoveUserScript(const char* id);

    // Active VM & Assembler session
    static MMMachine& VM();
    static const MMAsmResult& LastAsm();
    static const MMString& CurrentSource();
    static void SetCurrentSource(const char* src);
    static void SetStdIn(const char* text);
    static const MMString& GetStdIn();
    static void SetArgs(const char* args);
    static const MMString& GetArgs();

    static bool AssembleAndLoad(const char* src, bool keepBreakpoints = true);
    static bool LoadMmoBytes(const uint8_t* data, size_t len);
    static bool ExportMmoBytes(MMBuffer& outBuf);
    static bool ResetToLoaded();
    static bool Step();
    static bool StepBack();
    static bool StepOver(uint64_t maxSteps = 2000000ULL, std::atomic<int32_t>* cancelFlag = nullptr);
    static bool StepOut(uint64_t maxSteps = 2000000ULL, std::atomic<int32_t>* cancelFlag = nullptr);
    static uint64_t Run(uint64_t maxSteps = 2000000ULL, std::atomic<int32_t>* cancelFlag = nullptr);

    // Interactive live state editing
    static bool EditReg(uint8_t idx, uint64_t val);
    static bool EditSpecial(MMSpecialReg reg, uint64_t val);
    static bool EditMemoryByte(uint64_t addr, uint8_t val);

    static bool ToggleBreakpointLine(int32_t line, bool* outEnabled = nullptr);
    static void ClearBreakpoints();

    // Memory watchpoints (stop on write)
    static bool AddWatchpoint(uint64_t addr, uint32_t len = 8U);
    static bool RemoveWatchpoint(uint64_t addr);
    static void ClearWatchpoints();

    // JSON state builders for IDE UI
    static MMString BuildFullStateJson(uint64_t memBase, uint32_t memLen);
    static MMString BuildRuntimeSnapshotJson(uint64_t memBase, uint32_t memLen);
    static MMString ExportMemoryJson(uint64_t memBase, uint32_t memLen);
};
