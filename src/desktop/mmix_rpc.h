#pragma once
//
//  mmix_rpc.h - Shared zero-dependency C++20 JSON-RPC dispatcher for Desktop (Win/Mac) and WebAssembly.
//

#include "core/MMObject.h"
#include "core/MMStore.h"
#include "core/MMTypes.h"
#include "core/MMVersion.h"
#include <atomic>
#include <string>

namespace mmix_rpc
{

struct SessionState
{
    uint64_t memBase = MM_DATA_SEGMENT;
    uint32_t memLen = 256U;
    bool initialized = false;
    std::string lang = "zh";
};

inline SessionState& State()
{
    static SessionState s;
    if (!s.initialized)
    {
        s.initialized = true;
        MMStore::Init();
        MMString tag = MMStore::GetLangTag();
        if (tag == "en") s.lang = "en";
    }
    return s;
}

inline uint64_t ParseHexAddr(const char* s, uint64_t fallback)
{
    if (!s || !s[0]) return fallback;
    while (*s == ' ' || *s == '\t') ++s;
    if (*s == '#')
        ++s;
    else if (s[0] == '0' && (s[1] == 'x' || s[1] == 'X'))
        s += 2;
    const char* st = s;
    uint64_t v = 0;
    while (std::isxdigit(static_cast<unsigned char>(*s)))
    {
        char c = *s++;
        uint64_t d = (c >= '0' && c <= '9')   ? static_cast<uint64_t>(c - '0')
                     : (c >= 'a' && c <= 'f') ? static_cast<uint64_t>(c - 'a' + 10)
                                              : static_cast<uint64_t>(c - 'A' + 10);
        v = (v << 4) | d;
    }
    return (s == st) ? fallback : v;
}

inline bool ParseValue64(const char* s, uint64_t* outVal)
{
    if (!s || !outVal) return false;
    while (*s == ' ' || *s == '\t') ++s;
    if (!*s) return false;
    bool neg = false;
    if (*s == '-')
    {
        neg = true;
        ++s;
    }
    else if (*s == '+')
    {
        ++s;
    }
    uint64_t v = 0;
    if (*s == '#' || (s[0] == '0' && (s[1] == 'x' || s[1] == 'X')))
    {
        s += (*s == '#') ? 1 : 2;
        const char* st = s;
        while (std::isxdigit(static_cast<unsigned char>(*s)))
        {
            char c = *s++;
            uint64_t d = (c >= '0' && c <= '9')   ? static_cast<uint64_t>(c - '0')
                         : (c >= 'a' && c <= 'f') ? static_cast<uint64_t>(c - 'a' + 10)
                                                  : static_cast<uint64_t>(c - 'A' + 10);
            v = (v << 4) | d;
        }
        if (s == st) return false;
    }
    else if (std::isdigit(static_cast<unsigned char>(*s)))
    {
        while (std::isdigit(static_cast<unsigned char>(*s)))
        {
            v = v * 10ULL + static_cast<uint64_t>(*s++ - '0');
        }
    }
    else
    {
        return false;
    }
    while (*s == ' ' || *s == '\t') ++s;
    if (*s != '\0') return false;
    *outVal = neg ? (0ULL - v) : v;
    return true;
}

inline void ReadMemParams(const char* args)
{
    auto& st = State();
    MMString b = MMJson::Str(args, "memBase");
    if (!b.IsEmpty()) st.memBase = ParseHexAddr(b.GetStr(), st.memBase);
    int64_t l = MMJson::Int(args, "memLen", static_cast<int64_t>(st.memLen));
    if (l >= 16 && l <= 2048) st.memLen = static_cast<uint32_t>(l);
}

inline bool IsAsyncRunMethod(const std::string& method)
{
    return method == "mm.run" || method == "mm.stepOver" || method == "mm.stepOut";
}

inline std::string ExecuteRunMethod(const std::string& method, const char* args, std::atomic<int32_t>* cancelFlag)
{
    auto& st = State();
    ReadMemParams(args);
    int64_t maxSteps = MMJson::Int(args, "maxSteps", 5000000LL);
    if (maxSteps < 1) maxSteps = 1;
    if (maxSteps > 20000000LL) maxSteps = 20000000LL;
    if (method == "mm.stepOver")
        MMStore::StepOver(static_cast<uint64_t>(maxSteps), cancelFlag);
    else if (method == "mm.stepOut")
        MMStore::StepOut(static_cast<uint64_t>(maxSteps), cancelFlag);
    else
        MMStore::Run(static_cast<uint64_t>(maxSteps), cancelFlag);
    return MMStore::BuildRuntimeSnapshotJson(st.memBase, st.memLen).GetStr();
}

// Handles all synchronous core mm.* and i18n.* RPC methods.
// Returns true if handled; sets outError if an error should be rejected.
inline bool DispatchCore(const std::string& method, const char* argsJson, std::string& outJson, std::string& outError)
{
    auto& st = State();
    const char* args = argsJson ? argsJson : "{}";
    ReadMemParams(args);

    if (method == "i18n.bundle")
    {
        outJson = std::string("{\"eff\":\"") + st.lang + "\",\"dict\":{}}";
        return true;
    }
    if (method == "i18n.setLang")
    {
        MMString tag = MMJson::Str(args, "lang");
        st.lang = (tag == "en") ? "en" : "zh";
        MMStore::SetLangTag(st.lang.c_str());
        outJson = std::string("{\"eff\":\"") + st.lang + "\",\"dict\":{}}";
        return true;
    }
    if (method == "mm.state")
    {
        outJson = MMStore::BuildFullStateJson(st.memBase, st.memLen).GetStr();
        return true;
    }
    if (method == "mm.assemble")
    {
        MMStore::SetStdIn(MMJson::Str(args, "stdin").GetStr());
        if (std::strstr(args, "\"args\"") != nullptr)
        {
            MMStore::SetArgs(MMJson::Str(args, "args").GetStr());
        }
        MMStore::AssembleAndLoad(MMJson::Str(args, "code").GetStr(), MMJson::Flag(args, "keepBreakpoints", true));
        outJson = MMStore::BuildFullStateJson(st.memBase, st.memLen).GetStr();
        return true;
    }
    if (IsAsyncRunMethod(method))
    {
        outJson = ExecuteRunMethod(method, args, nullptr);
        return true;
    }
    if (method == "mm.step")
    {
        MMStore::Step();
        outJson = MMStore::BuildRuntimeSnapshotJson(st.memBase, st.memLen).GetStr();
        return true;
    }
    if (method == "mm.stepBack")
    {
        MMStore::StepBack();
        outJson = MMStore::BuildRuntimeSnapshotJson(st.memBase, st.memLen).GetStr();
        return true;
    }
    if (method == "mm.reset")
    {
        MMStore::SetStdIn(MMJson::Str(args, "stdin").GetStr());
        if (std::strstr(args, "\"args\"") != nullptr)
        {
            MMStore::SetArgs(MMJson::Str(args, "args").GetStr());
        }
        MMStore::ResetToLoaded();
        outJson = MMStore::BuildRuntimeSnapshotJson(st.memBase, st.memLen).GetStr();
        return true;
    }
    if (method == "mm.toggleBp")
    {
        bool en = false;
        bool ok = MMStore::ToggleBreakpointLine(static_cast<int32_t>(MMJson::Int(args, "line", -1)), &en);
        MMString j("{\"ok\":");
        j.Append(MMJson::Bool(ok));
        j.Append(",\"enabled\":");
        j.Append(MMJson::Bool(en));
        j.Append(",\"runtime\":");
        j.Append(MMStore::BuildRuntimeSnapshotJson(st.memBase, st.memLen));
        j.Append("}");
        outJson = j.GetStr();
        return true;
    }
    if (method == "mm.clearBps")
    {
        MMStore::ClearBreakpoints();
        outJson = MMStore::BuildRuntimeSnapshotJson(st.memBase, st.memLen).GetStr();
        return true;
    }
    if (method == "mm.addWatch")
    {
        uint64_t addr = 0;
        if (!ParseValue64(MMJson::Str(args, "addr").GetStr(), &addr))
        {
            outError = "Invalid watchpoint address";
            return true;
        }
        int64_t lenVal = MMJson::Int(args, "len", 8);
        if (lenVal < 1) lenVal = 1;
        if (lenVal > 64) lenVal = 64;
        if (!MMStore::AddWatchpoint(addr, static_cast<uint32_t>(lenVal)))
        {
            outError = "Watchpoint limit reached (max 16)";
            return true;
        }
        outJson = MMStore::BuildRuntimeSnapshotJson(st.memBase, st.memLen).GetStr();
        return true;
    }
    if (method == "mm.removeWatch")
    {
        uint64_t addr = 0;
        if (!ParseValue64(MMJson::Str(args, "addr").GetStr(), &addr))
        {
            outError = "Invalid watchpoint address";
            return true;
        }
        MMStore::RemoveWatchpoint(addr);
        outJson = MMStore::BuildRuntimeSnapshotJson(st.memBase, st.memLen).GetStr();
        return true;
    }
    if (method == "mm.clearWatches")
    {
        MMStore::ClearWatchpoints();
        outJson = MMStore::BuildRuntimeSnapshotJson(st.memBase, st.memLen).GetStr();
        return true;
    }
    if (method == "mm.editReg")
    {
        int64_t idx = MMJson::Int(args, "idx", -1);
        uint64_t val = 0;
        if (idx < 0 || idx > 255 || !ParseValue64(MMJson::Str(args, "val").GetStr(), &val))
        {
            outError = "Invalid register index or 64-bit value";
            return true;
        }
        if (!MMStore::EditReg(static_cast<uint8_t>(idx), val))
        {
            outError = "Failed to edit register";
            return true;
        }
        outJson = MMStore::BuildRuntimeSnapshotJson(st.memBase, st.memLen).GetStr();
        return true;
    }
    if (method == "mm.editSpecial")
    {
        int64_t reg = MMJson::Int(args, "reg", -1);
        uint64_t val = 0;
        if (reg < 0 || reg >= 32 || !ParseValue64(MMJson::Str(args, "val").GetStr(), &val))
        {
            outError = "Invalid special register or 64-bit value";
            return true;
        }
        if (!MMStore::EditSpecial(static_cast<MMSpecialReg>(reg), val))
        {
            outError = "Special register is read-only or out of range";
            return true;
        }
        outJson = MMStore::BuildRuntimeSnapshotJson(st.memBase, st.memLen).GetStr();
        return true;
    }
    if (method == "mm.editMem")
    {
        uint64_t addr = 0, val = 0;
        if (!ParseValue64(MMJson::Str(args, "addr").GetStr(), &addr) ||
            !ParseValue64(MMJson::Str(args, "val").GetStr(), &val) || val > 255ULL)
        {
            outError = "Invalid address or byte value (0..255)";
            return true;
        }
        if (!MMStore::EditMemoryByte(addr, static_cast<uint8_t>(val)))
        {
            outError = "Memory page limit exceeded";
            return true;
        }
        outJson = MMStore::BuildRuntimeSnapshotJson(st.memBase, st.memLen).GetStr();
        return true;
    }
    if (method == "mm.memDump")
    {
        outJson = MMStore::ExportMemoryJson(st.memBase, st.memLen).GetStr();
        return true;
    }
    if (method == "mm.setStdIn")
    {
        MMStore::SetStdIn(MMJson::Str(args, "stdin").GetStr());
        outJson = "{\"ok\":true}";
        return true;
    }
    if (method == "mm.setArgs")
    {
        MMStore::SetArgs(MMJson::Str(args, "args").GetStr());
        outJson = "{\"ok\":true}";
        return true;
    }
    if (method == "mm.loadPreset")
    {
        const MMPreset* p = MMStore::GetPreset(static_cast<int32_t>(MMJson::Int(args, "idx", 0)));
        if (!p)
        {
            outError = "Invalid preset index";
            return true;
        }
        MMStore::SetStdIn(p->defaultStdIn ? p->defaultStdIn : "");
        MMStore::SetArgs(p->defaultArgs ? p->defaultArgs : "");
        MMStore::AssembleAndLoad(p->code, false);
        outJson = MMStore::BuildFullStateJson(st.memBase, st.memLen).GetStr();
        return true;
    }
    if (method == "mm.saveScript")
    {
        MMString sid = MMStore::SaveUserScript(MMJson::Str(args, "id").GetStr(), MMJson::Str(args, "title").GetStr(),
                                               MMJson::Str(args, "code").GetStr());
        if (sid.IsEmpty())
        {
            outError = "Failed to save script";
            return true;
        }
        MMString j("{\"ok\":true,\"id\":\"");
        j.Append(MMJson::Esc(sid));
        j.Append("\",\"state\":");
        j.Append(MMStore::BuildFullStateJson(st.memBase, st.memLen));
        j.Append("}");
        outJson = j.GetStr();
        return true;
    }
    if (method == "mm.removeScript")
    {
        if (!MMStore::RemoveUserScript(MMJson::Str(args, "id").GetStr()))
        {
            outError = "Failed to remove script";
            return true;
        }
        outJson = MMStore::BuildFullStateJson(st.memBase, st.memLen).GetStr();
        return true;
    }
    return false;
}

inline int RunDesktopSelfTest()
{
    MMStore::Init();
    int total = MMStore::GetPresetCount();
    int passed = 0;
    MMStore::VM().SetUndoEnabled(false);
    for (int i = 0; i < total; ++i)
    {
        const MMPreset* p = MMStore::GetPreset(i);
        if (!p) continue;
        MMStore::SetStdIn(p->defaultStdIn ? p->defaultStdIn : "");
        MMStore::SetArgs(p->defaultArgs ? p->defaultArgs : "");
        if (MMStore::AssembleAndLoad(p->code, false))
        {
            MMStore::Run(5000000ULL, nullptr);
            if (MMStore::VM().GetState() == MM_STATE_HALTED && MMStore::VM().GetExitCode() == 0 &&
                !MMStore::VM().GetStdOut().IsEmpty())
            {
                ++passed;
            }
        }
    }
    MMStore::VM().SetUndoEnabled(true);
    std::printf("{\"ok\":%s,\"passed\":%d,\"total\":%d}\n", (passed == total) ? "true" : "false", passed, total);
    MMStore::Clear();
    return (passed == total) ? 0 : 1;
}

}  // namespace mmix_rpc
