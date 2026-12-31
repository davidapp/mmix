//
//  MMStore.cpp - MMIX Studio session state, 256 TAOCP presets (64 examples + 192 exercises), persistence & JSON views.
//

#include "MMTypes.h"
#include "MMStore.h"
#include "MMObject.h"
#include "MMOpcodes.h"
#include "MMTaocpExercises.h"
#include "MMTaocpExercises2.h"
#include "MMTaocpExercises3.h"
#include "MMTaocpPresets.h"
#include "MMVersion.h"
namespace
{

static const int32_t kMaxUserScripts = 64;

struct MMStoreData
{
    bool inited;
    MMString langTag;
    MMUserScript scripts[kMaxUserScripts];
    int32_t scriptCount;
    uint32_t nextScriptId;

    MMMachine vm;
    MMAsmResult lastAsm;
    MMString currentSource;
    MMString currentStdIn;
    MMString currentArgs;

    MMStoreData() : inited(false), langTag("auto"), scriptCount(0), nextScriptId(1) {}
};

static MMStoreData* g_store = nullptr;

static MMStoreData& _S()
{
    if (!g_store)
    {
        g_store = ::new (std::nothrow) MMStoreData();
    }
    return *g_store;
}

static MMString _ScriptsPath()
{
    return MMStorage::PathJoin(MMStore::DataDir(), MMString("scripts.json"));
}

static bool _SaveConfigFile()
{
    MMStoreData& s = _S();
    MMString j("{\"lang\":\"");
    j.Append(MMJson::Esc(s.langTag));
    j.Append("\"}\n");
    return MMStorage::WriteTextAtomic(MMStore::ConfigPath(), j);
}

static bool _SaveScriptsFile()
{
    MMStoreData& s = _S();
    MMString j("{\"nextId\":");
    j.Append(MMJson::Num((int64_t)s.nextScriptId));
    j.Append(",\"scripts\":[");
    for (int32_t i = 0; i < s.scriptCount; ++i)
    {
        if (i > 0) j.Append(",");
        j.Append("{\"id\":\"");
        j.Append(MMJson::Esc(s.scripts[i].id));
        j.Append("\",\"title\":\"");
        j.Append(MMJson::Esc(s.scripts[i].title));
        j.Append("\",\"code\":\"");
        j.Append(MMJson::Esc(s.scripts[i].code));
        j.Append("\"}");
    }
    j.Append("]}\n");
    return MMStorage::WriteTextAtomic(_ScriptsPath(), j);
}

static void _LoadPersisted()
{
    MMStoreData& s = _S();
    MMString cfgText = MMStorage::ReadTextFile(MMStore::ConfigPath(), 65536);
    if (!cfgText.IsEmpty())
    {
        MMString lang = MMJson::Str(cfgText.GetStr(), "lang");
        if (!lang.IsEmpty()) s.langTag = lang;
    }

    MMString scText = MMStorage::ReadTextFile(_ScriptsPath(), 2 * 1024 * 1024);
    if (!scText.IsEmpty())
    {
        MMJsonValue root;
        if (MMJson::Parse(root, scText.GetStr()) && root.type == MMJSON_OBJECT)
        {
            double nid = MMJson::ObjNum(&root, "nextId", 1.0);
            if (nid >= 1.0 && nid < 1e9)
            {
                s.nextScriptId = (uint32_t)nid;
            }
            const MMJsonValue* arr = MMJson::Find(&root, "scripts");
            if (arr && arr->type == MMJSON_ARRAY)
            {
                size_t n = arr->arr.size();
                if (n > (size_t)kMaxUserScripts) n = (size_t)kMaxUserScripts;
                s.scriptCount = 0;
                for (size_t i = 0; i < n; ++i)
                {
                    const MMJsonValue* item = &arr->arr[i];
                    if (item->type != MMJSON_OBJECT) continue;
                    MMString idStr = MMJson::ObjStr(item, "id", "");
                    MMString titleStr = MMJson::ObjStr(item, "title", "");
                    MMString codeStr = MMJson::ObjStr(item, "code", "");
                    if (idStr.IsEmpty()) continue;
                    s.scripts[s.scriptCount].id = idStr;
                    s.scripts[s.scriptCount].title = titleStr;
                    s.scripts[s.scriptCount].code = codeStr;
                    ++s.scriptCount;
                }
            }
        }
    }
}

static const char* _StateName(MMRunState st)
{
    switch (st)
    {
        case MM_STATE_READY:
            return "ready";
        case MM_STATE_PAUSED:
            return "paused";
        case MM_STATE_BREAKPOINT:
            return "breakpoint";
        case MM_STATE_HALTED:
            return "halted";
        case MM_STATE_ERROR:
            return "error";
    }
    return "ready";
}

}  // namespace

void MMStore::Init()
{
    MMStoreData& s = _S();
    if (s.inited) return;
    s.inited = true;
    MMString dir = DataDir();
    if (!dir.IsEmpty()) MMStorage::MakeDir(dir.GetStr());
    _LoadPersisted();

    // Load preset 0 by default so IDE opens ready to step/run immediately
    const MMPreset* p0 = MMTaocpPresets::At(0);
    if (p0)
    {
        s.currentSource = p0->code;
        s.currentStdIn = p0->defaultStdIn;
        s.currentArgs = p0->defaultArgs;
        AssembleAndLoad(s.currentSource.GetStr(), false);
    }
}

void MMStore::Clear()
{
    delete g_store;
    g_store = nullptr;
}

MMString MMStore::DataDir()
{
    return MMStorage::AppDir(MM_DATA_DIR);
}

MMString MMStore::ConfigPath()
{
    return MMStorage::PathJoin(DataDir(), MMString("config.json"));
}

MMString MMStore::GetLangTag()
{
    return _S().langTag;
}

bool MMStore::SetLangTag(const char* tag)
{
    _S().langTag = (tag && tag[0] != 0) ? tag : "auto";
    return _SaveConfigFile();
}

int32_t MMStore::GetPresetCount()
{
    return MMTaocpPresets::Count() + MMTaocpExercises::Count() + MMTaocpExercises2::Count() +
           MMTaocpExercises3::Count();
}

const MMPreset* MMStore::GetPreset(int32_t idx)
{
    int32_t nMain = MMTaocpPresets::Count();
    if (idx >= 0 && idx < nMain) return MMTaocpPresets::At(idx);
    int32_t nEx1 = MMTaocpExercises::Count();
    if (idx >= nMain && idx < nMain + nEx1) return MMTaocpExercises::At(idx - nMain);
    int32_t nEx2 = MMTaocpExercises2::Count();
    if (idx >= nMain + nEx1 && idx < nMain + nEx1 + nEx2) return MMTaocpExercises2::At(idx - nMain - nEx1);
    return MMTaocpExercises3::At(idx - nMain - nEx1 - nEx2);
}

int32_t MMStore::GetUserScriptCount()
{
    return _S().scriptCount;
}

MMString MMStore::SaveUserScript(const char* id, const char* title, const char* code)
{
    MMStoreData& s = _S();
    MMString cleanTitle = (title && title[0] != 0) ? MMString(title) : MMString("Untitled.mms");
    MMString cleanCode = code ? MMString(code) : MMString("");

    if (id && id[0] != 0)
    {
        for (int32_t i = 0; i < s.scriptCount; ++i)
        {
            if (s.scripts[i].id == id)
            {
                s.scripts[i].title = cleanTitle;
                s.scripts[i].code = cleanCode;
                _SaveScriptsFile();
                return s.scripts[i].id;
            }
        }
    }

    if (s.scriptCount >= kMaxUserScripts) return MMString("");
    char idBuf[32];
    std::snprintf(idBuf, sizeof(idBuf), "usr_%u", (unsigned)s.nextScriptId++);
    s.scripts[s.scriptCount].id = idBuf;
    s.scripts[s.scriptCount].title = cleanTitle;
    s.scripts[s.scriptCount].code = cleanCode;
    ++s.scriptCount;
    _SaveScriptsFile();
    return MMString(idBuf);
}

bool MMStore::RemoveUserScript(const char* id)
{
    if (!id || id[0] == 0) return false;
    MMStoreData& s = _S();
    for (int32_t i = 0; i < s.scriptCount; ++i)
    {
        if (s.scripts[i].id == id)
        {
            for (int32_t j = i; j + 1 < s.scriptCount; ++j)
            {
                s.scripts[j] = s.scripts[j + 1];
            }
            --s.scriptCount;
            _SaveScriptsFile();
            return true;
        }
    }
    return false;
}

MMMachine& MMStore::VM()
{
    return _S().vm;
}

const MMAsmResult& MMStore::LastAsm()
{
    return _S().lastAsm;
}

const MMString& MMStore::CurrentSource()
{
    return _S().currentSource;
}

void MMStore::SetCurrentSource(const char* src)
{
    _S().currentSource = src ? src : "";
}

void MMStore::SetStdIn(const char* text)
{
    _S().currentStdIn = text ? text : "";
    _S().vm.SetStdIn(_S().currentStdIn.GetStr());
}

const MMString& MMStore::GetStdIn()
{
    return _S().currentStdIn;
}

void MMStore::SetArgs(const char* args)
{
    _S().currentArgs = args ? args : "";
}

const MMString& MMStore::GetArgs()
{
    return _S().currentArgs;
}

bool MMStore::AssembleAndLoad(const char* src, bool keepBreakpoints)
{
    MMStoreData& s = _S();
    s.currentSource = src ? src : "";
    if (!MMAssembler::Assemble(s.currentSource.GetStr(), s.lastAsm))
    {
        return false;
    }
    bool loaded = s.lastAsm.LoadInto(s.vm, keepBreakpoints);
    s.vm.SetStdIn(s.currentStdIn.GetStr());
    if (loaded && !s.currentArgs.IsEmpty())
    {
        s.vm.InitCommandLineArgs(s.currentArgs.GetStr());
    }
    return loaded;
}

bool MMStore::LoadMmoBytes(const uint8_t* data, size_t len)
{
    MMStoreData& s = _S();
    if (!MMObject::LoadMmo(data, len, s.lastAsm))
    {
        return false;
    }
    char hdr[256];
    std::snprintf(hdr, sizeof(hdr),
                      "%% Loaded Knuth .mmo object binary (%u bytes, %d instructions, entry #%016llx, rG=%u)\n"
                      "%% Use Disassembly / Registers / Memory / Symbols tabs to inspect & debug.\n",
                      (unsigned)len, s.lastAsm.InstrCount(), (unsigned long long)s.lastAsm.entryPoint,
                      (unsigned)s.lastAsm.globalThreshold);
    s.currentSource = hdr;
    bool loaded = s.lastAsm.LoadInto(s.vm, false);
    s.vm.SetStdIn(s.currentStdIn.GetStr());
    if (loaded && !s.currentArgs.IsEmpty())
    {
        s.vm.InitCommandLineArgs(s.currentArgs.GetStr());
    }
    return loaded;
}

bool MMStore::ExportMmoBytes(MMBuffer& outBuf)
{
    MMStoreData& s = _S();
    if (!s.lastAsm.ok) return false;
    return MMObject::WriteMmo(s.lastAsm, outBuf);
}

bool MMStore::ResetToLoaded()
{
    MMStoreData& s = _S();
    if (!s.lastAsm.ok) return false;
    bool ok = s.lastAsm.LoadInto(s.vm, true);
    s.vm.SetStdIn(s.currentStdIn.GetStr());
    if (ok && !s.currentArgs.IsEmpty())
    {
        s.vm.InitCommandLineArgs(s.currentArgs.GetStr());
    }
    return ok;
}

bool MMStore::Step()
{
    return _S().vm.Step();
}

bool MMStore::StepBack()
{
    return _S().vm.StepBack();
}

bool MMStore::EditReg(uint8_t idx, uint64_t val)
{
    return _S().vm.EditReg(idx, val);
}

bool MMStore::EditSpecial(MMSpecialReg reg, uint64_t val)
{
    return _S().vm.EditSpecial(reg, val);
}

bool MMStore::EditMemoryByte(uint64_t addr, uint8_t val)
{
    return _S().vm.EditMemoryByte(addr, val);
}

bool MMStore::StepOver(uint64_t maxSteps, std::atomic<int32_t>* cancelFlag)
{
    return _S().vm.StepOver(maxSteps, cancelFlag);
}

bool MMStore::StepOut(uint64_t maxSteps, std::atomic<int32_t>* cancelFlag)
{
    return _S().vm.StepOut(maxSteps, cancelFlag);
}

uint64_t MMStore::Run(uint64_t maxSteps, std::atomic<int32_t>* cancelFlag)
{
    return _S().vm.Run(maxSteps, cancelFlag);
}

bool MMStore::ToggleBreakpointLine(int32_t line, bool* outEnabled)
{
    MMStoreData& s = _S();
    uint64_t addr = 0;
    if (!s.lastAsm.AddrForLine(line, &addr))
    {
        if (outEnabled) *outEnabled = false;
        return false;
    }
    if (s.vm.HasBreakpoint(addr))
    {
        s.vm.RemoveBreakpoint(addr);
        if (outEnabled) *outEnabled = false;
    }
    else
    {
        s.vm.AddBreakpoint(addr);
        if (outEnabled) *outEnabled = true;
    }
    return true;
}

void MMStore::ClearBreakpoints()
{
    _S().vm.ClearBreakpoints();
}

bool MMStore::AddWatchpoint(uint64_t addr, uint32_t len)
{
    return _S().vm.AddWatchpoint(addr, len);
}

bool MMStore::RemoveWatchpoint(uint64_t addr)
{
    return _S().vm.RemoveWatchpoint(addr);
}

void MMStore::ClearWatchpoints()
{
    _S().vm.ClearWatchpoints();
}

MMString MMStore::ExportMemoryJson(uint64_t memBase, uint32_t memLen)
{
    return _S().vm.Memory().ExportDumpJson(memBase, memLen);
}

MMString MMStore::BuildRuntimeSnapshotJson(uint64_t memBase, uint32_t memLen)
{
    MMStoreData& s = _S();
    int32_t pcLine = s.lastAsm.LineForAddr(s.vm.GetPC());

    MMString j("{");
    j.Append("\"state\":\"");
    j.Append(_StateName(s.vm.GetState()));
    j.Append("\",\"error\":\"");
    j.Append(MMJson::Esc(s.vm.GetLastError()));
    j.Append("\",\"breakReason\":\"");
    j.Append(MMJson::Esc(s.vm.GetBreakReason()));
    j.Append("\",\"watchHitAddr\":\"");
    j.Append(MMOpcodes::FormatHex64(s.vm.GetWatchHitAddr()));
    j.Append("\",\"exitCode\":");
    j.Append(MMJson::Num(s.vm.GetExitCode()));
    j.Append(",\"pcLine\":");
    j.Append(MMJson::Num(pcLine));
    j.Append(",\"steps\":");
    j.Append(MMJson::Num(s.vm.GetStepCount()));
    j.Append(",\"mems\":");
    j.Append(MMJson::Num(s.vm.GetMems()));
    j.Append(",\"oops\":");
    j.Append(MMJson::Num(s.vm.GetOops()));
    j.Append(",\"undoDepth\":");
    j.Append(MMJson::Num(s.vm.GetUndoDepth()));
    j.Append(",\"stdout\":\"");
    j.Append(MMJson::Esc(s.vm.GetStdOut()));
    j.Append("\",\"stderr\":\"");
    j.Append(MMJson::Esc(s.vm.GetStdErr()));

    // Breakpoint lines
    j.Append("\",\"bpLines\":[");
    bool firstBp = true;
    for (int32_t i = 0; i < s.vm.GetBreakpointCount(); ++i)
    {
        int32_t ln = s.lastAsm.LineForAddr(s.vm.GetBreakpoint(i));
        if (ln > 0)
        {
            if (!firstBp) j.Append(",");
            firstBp = false;
            j.Append(MMJson::Num(ln));
        }
    }
    j.Append("],\"regs\":");
    j.Append(s.vm.ExportRegistersJson());
    j.Append(",\"callStack\":");
    j.Append(s.vm.ExportCallStackJson());
    j.Append(",\"watchpoints\":");
    j.Append(s.vm.ExportWatchpointsJson());
    j.Append(",\"profile\":");
    j.Append(s.vm.ExportProfileJson(256));
    j.Append(",\"trace\":");
    j.Append(s.vm.ExportTraceJson());
    j.Append(",\"mem\":");
    j.Append(s.vm.Memory().ExportDumpJson(memBase, memLen));
    j.Append("}");
    return j;
}

MMString MMStore::BuildFullStateJson(uint64_t memBase, uint32_t memLen)
{
    MMStoreData& s = _S();
    MMString j("{");
    j.Append("\"source\":\"");
    j.Append(MMJson::Esc(s.currentSource));
    j.Append("\",\"stdin\":\"");
    j.Append(MMJson::Esc(s.currentStdIn));
    j.Append("\",\"args\":\"");
    j.Append(MMJson::Esc(s.currentArgs));
    j.Append("\",\"asm\":");
    j.Append(s.lastAsm.ExportJson());
    j.Append(",\"runtime\":");
    j.Append(BuildRuntimeSnapshotJson(memBase, memLen));
    j.Append(",\"presets\":[");
    int32_t nPresets = MMStore::GetPresetCount();
    for (int32_t i = 0; i < nPresets; ++i)
    {
        const MMPreset* p = MMStore::GetPreset(i);
        if (!p) continue;
        if (i > 0) j.Append(",");
        j.Append("{\"idx\":");
        j.Append(MMJson::Num(i));
        j.Append(",\"id\":\"");
        j.Append(MMJson::Esc(p->id));
        j.Append("\",\"title\":\"");
        j.Append(MMJson::Esc(p->title));
        j.Append("\",\"titleEn\":\"");
        j.Append(MMJson::Esc(p->titleEn));
        j.Append("\",\"category\":\"");
        j.Append(MMJson::Esc(p->category));
        j.Append("\",\"difficulty\":\"");
        j.Append(MMJson::Esc(p->difficulty ? p->difficulty : ""));
        j.Append("\",\"stdin\":\"");
        j.Append(MMJson::Esc(p->defaultStdIn));
        j.Append("\",\"args\":\"");
        j.Append(MMJson::Esc(p->defaultArgs));
        j.Append("\"}");
    }
    j.Append("],\"scripts\":[");
    for (int32_t i = 0; i < s.scriptCount; ++i)
    {
        if (i > 0) j.Append(",");
        j.Append("{\"id\":\"");
        j.Append(MMJson::Esc(s.scripts[i].id));
        j.Append("\",\"title\":\"");
        j.Append(MMJson::Esc(s.scripts[i].title));
        j.Append("\",\"code\":\"");
        j.Append(MMJson::Esc(s.scripts[i].code));
        j.Append("\"}");
    }
    j.Append("],\"isa\":");
    j.Append(MMOpcodes::ExportIsaReferenceJson());
    j.Append("}");
    return j;
}
