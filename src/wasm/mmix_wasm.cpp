//
//  mmix_wasm.cpp - Emscripten WebAssembly JSON-RPC entrypoints for MMIX Studio browser IDE.
//

#include "desktop/mmix_rpc.h"

#ifdef __EMSCRIPTEN__
#include <emscripten/emscripten.h>
#define MMIX_WASM_API EMSCRIPTEN_KEEPALIVE
#else
#define MMIX_WASM_API
#endif

namespace
{

static std::string g_reply;

static std::string B64Encode(const uint8_t* data, size_t len)
{
    static const char kTbl[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    std::string out;
    out.reserve(((len + 2) / 3) * 4);
    for (size_t i = 0; i < len; i += 3)
    {
        uint32_t n = static_cast<uint32_t>(data[i]) << 16;
        if (i + 1 < len) n |= static_cast<uint32_t>(data[i + 1]) << 8;
        if (i + 2 < len) n |= static_cast<uint32_t>(data[i + 2]);
        out.push_back(kTbl[(n >> 18) & 63]);
        out.push_back(kTbl[(n >> 12) & 63]);
        out.push_back((i + 1 < len) ? kTbl[(n >> 6) & 63] : '=');
        out.push_back((i + 2 < len) ? kTbl[n & 63] : '=');
    }
    return out;
}

static MMBuffer B64Decode(const char* s)
{
    if (!s) return MMBuffer();
    std::vector<uint8_t> bytes;
    int val = 0, valb = -8;
    for (const unsigned char* p = reinterpret_cast<const unsigned char*>(s); *p; ++p)
    {
        unsigned char c = *p;
        int d = -1;
        if (c >= 'A' && c <= 'Z') d = c - 'A';
        else if (c >= 'a' && c <= 'z') d = c - 'a' + 26;
        else if (c >= '0' && c <= '9') d = c - '0' + 52;
        else if (c == '+') d = 62;
        else if (c == '/') d = 63;
        else continue;
        val = (val << 6) + d;
        valb += 6;
        if (valb >= 0)
        {
            bytes.push_back(static_cast<uint8_t>((val >> valb) & 0xFF));
            valb -= 8;
        }
    }
    MMBuffer out(static_cast<uint32_t>(bytes.size()));
    if (!bytes.empty() && out.GetSize() == bytes.size())
    {
        std::memcpy(out.GetBuf(), bytes.data(), bytes.size());
    }
    return out;
}

}  // namespace

extern "C"
{

MMIX_WASM_API const char* mmix_rpc_call(const char* method, const char* argsJson)
{
    std::string outJson, outErr;
    if (!mmix_rpc::DispatchCore(method ? method : "", argsJson ? argsJson : "{}", outJson, outErr))
    {
        g_reply = "{\"ok\":true}";
        return g_reply.c_str();
    }
    if (!outErr.empty())
    {
        g_reply = std::string("{\"__rpcError\":\"") + MMJson::Esc(outErr.c_str()).GetStr() + "\"}";
        return g_reply.c_str();
    }
    g_reply = std::move(outJson);
    return g_reply.c_str();
}

MMIX_WASM_API const char* mmix_export_mmo_b64()
{
    mmix_rpc::State();
    MMBuffer buf;
    if (!MMStore::ExportMmoBytes(buf))
    {
        g_reply.clear();
        return g_reply.c_str();
    }
    g_reply = B64Encode(buf.GetBuf(), buf.GetSize());
    return g_reply.c_str();
}

MMIX_WASM_API const char* mmix_load_mmo_b64(const char* b64)
{
    auto& st = mmix_rpc::State();
    MMBuffer raw = B64Decode(b64);
    MMStore::LoadMmoBytes(raw.GetBuf(), raw.GetSize());
    g_reply = MMStore::BuildFullStateJson(st.memBase, st.memLen).GetStr();
    return g_reply.c_str();
}

}  // extern "C"
