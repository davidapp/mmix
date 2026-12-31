#pragma once
//
//  MMTypes.h - Pure C++20 utility types, JSON helpers, and atomic file storage for MMIX.
//

#include <atomic>
#include <cctype>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <filesystem>
#include <new>
#include <string>
#include <utility>
#include <vector>

#ifndef MM_DISALLOW_COPY_AND_ASSIGN
#define MM_DISALLOW_COPY_AND_ASSIGN(TypeName) \
    TypeName(const TypeName&) = delete;       \
    TypeName& operator=(const TypeName&) = delete
#endif

class MMBuffer
{
public:
    MMBuffer() = default;
    explicit MMBuffer(uint32_t n)
    {
        try
        {
            m_data.resize(static_cast<size_t>(n), 0U);
        }
        catch (...)
        {
            m_data.clear();
        }
    }

    uint8_t* GetBuf()
    {
        return m_data.empty() ? nullptr : m_data.data();
    }
    const uint8_t* GetBuf() const
    {
        return m_data.empty() ? nullptr : m_data.data();
    }
    size_t GetSize() const
    {
        return m_data.size();
    }
    void Clear()
    {
        m_data.clear();
    }

private:
    std::vector<uint8_t> m_data;
};

class MMString
{
public:
    MMString() = default;
    MMString(const char* s) : m_s(s ? s : "") {}
    MMString(const char* s, int32_t len)
    {
        if (s && len > 0) m_s.assign(s, static_cast<size_t>(len));
    }
    explicit MMString(const std::string& s) : m_s(s) {}

    const char* GetStr() const
    {
        return m_s.c_str();
    }
    int32_t GetDataLength() const
    {
        return static_cast<int32_t>(m_s.size());
    }
    bool IsEmpty() const
    {
        return m_s.empty();
    }
    void Clear()
    {
        m_s.clear();
    }

    MMString& Append(const char* s)
    {
        if (s) m_s.append(s);
        return *this;
    }
    MMString& Append(const char* s, int32_t len)
    {
        if (s && len > 0) m_s.append(s, static_cast<size_t>(len));
        return *this;
    }
    MMString& Append(const MMString& other)
    {
        m_s.append(other.m_s);
        return *this;
    }
    MMString& Append(char c)
    {
        m_s.push_back(c);
        return *this;
    }

    int32_t Find(const char* sub) const
    {
        if (!sub) return -1;
        size_t p = m_s.find(sub);
        return (p == std::string::npos) ? -1 : static_cast<int32_t>(p);
    }

    MMString Left(int32_t n) const
    {
        if (n <= 0) return MMString();
        if (static_cast<size_t>(n) >= m_s.size()) return *this;
        return MMString(m_s.substr(0, static_cast<size_t>(n)));
    }

    MMString& operator=(const char* s)
    {
        m_s = s ? s : "";
        return *this;
    }

    char operator[](size_t idx) const
    {
        return (idx < m_s.size()) ? m_s[idx] : '\0';
    }

    bool operator==(const MMString& o) const
    {
        return m_s == o.m_s;
    }
    bool operator!=(const MMString& o) const
    {
        return m_s != o.m_s;
    }
    bool operator==(const char* s) const
    {
        return m_s == (s ? s : "");
    }
    bool operator!=(const char* s) const
    {
        return m_s != (s ? s : "");
    }

    friend MMString operator+(const MMString& a, const MMString& b)
    {
        return MMString(a.m_s + b.m_s);
    }
    friend MMString operator+(const MMString& a, const char* b)
    {
        return MMString(a.m_s + (b ? b : ""));
    }
    friend MMString operator+(const char* a, const MMString& b)
    {
        return MMString(std::string(a ? a : "") + b.m_s);
    }

private:
    std::string m_s;
};

enum MMJsonType
{
    MMJSON_NULL = 0,
    MMJSON_BOOL,
    MMJSON_NUMBER,
    MMJSON_STRING,
    MMJSON_ARRAY,
    MMJSON_OBJECT
};

struct MMJsonValue
{
    MMJsonType type = MMJSON_NULL;
    bool bVal = false;
    double nVal = 0.0;
    std::string sVal;
    std::vector<MMJsonValue> arr;
    std::vector<std::pair<std::string, MMJsonValue>> obj;
};

namespace MMJson
{

namespace detail
{
struct Parser
{
    const char* p;
    int depth;

    void SkipWs()
    {
        while (*p && (*p == ' ' || *p == '\t' || *p == '\r' || *p == '\n')) ++p;
    }

    bool ParseString(std::string& out)
    {
        if (*p != '"') return false;
        ++p;
        out.clear();
        while (*p && *p != '"')
        {
            if (*p == '\\')
            {
                ++p;
                if (!*p) return false;
                switch (*p)
                {
                    case '"': out.push_back('"'); break;
                    case '\\': out.push_back('\\'); break;
                    case '/': out.push_back('/'); break;
                    case 'b': out.push_back('\b'); break;
                    case 'f': out.push_back('\f'); break;
                    case 'n': out.push_back('\n'); break;
                    case 'r': out.push_back('\r'); break;
                    case 't': out.push_back('\t'); break;
                    case 'u':
                        if (p[1] && p[2] && p[3] && p[4])
                        {
                            char hex[5] = {p[1], p[2], p[3], p[4], 0};
                            unsigned long cp = std::strtoul(hex, nullptr, 16);
                            if (cp < 0x80)
                            {
                                out.push_back(static_cast<char>(cp));
                            }
                            else if (cp < 0x800)
                            {
                                out.push_back(static_cast<char>(0xC0 | (cp >> 6)));
                                out.push_back(static_cast<char>(0x80 | (cp & 0x3F)));
                            }
                            else
                            {
                                out.push_back(static_cast<char>(0xE0 | (cp >> 12)));
                                out.push_back(static_cast<char>(0x80 | ((cp >> 6) & 0x3F)));
                                out.push_back(static_cast<char>(0x80 | (cp & 0x3F)));
                            }
                            p += 4;
                        }
                        break;
                    default: out.push_back(*p); break;
                }
                ++p;
            }
            else
            {
                out.push_back(*p++);
            }
        }
        if (*p != '"') return false;
        ++p;
        return true;
    }

    bool ParseValue(MMJsonValue& out)
    {
        if (depth > 64) return false;
        SkipWs();
        if (*p == '{')
        {
            ++p;
            ++depth;
            out = MMJsonValue();
            out.type = MMJSON_OBJECT;
            SkipWs();
            if (*p == '}')
            {
                ++p;
                --depth;
                return true;
            }
            while (*p)
            {
                SkipWs();
                std::string k;
                if (!ParseString(k)) return false;
                SkipWs();
                if (*p != ':') return false;
                ++p;
                MMJsonValue v;
                if (!ParseValue(v)) return false;
                out.obj.emplace_back(std::move(k), std::move(v));
                SkipWs();
                if (*p == ',')
                {
                    ++p;
                    continue;
                }
                if (*p == '}')
                {
                    ++p;
                    --depth;
                    return true;
                }
                return false;
            }
            return false;
        }
        if (*p == '[')
        {
            ++p;
            ++depth;
            out = MMJsonValue();
            out.type = MMJSON_ARRAY;
            SkipWs();
            if (*p == ']')
            {
                ++p;
                --depth;
                return true;
            }
            while (*p)
            {
                MMJsonValue v;
                if (!ParseValue(v)) return false;
                out.arr.push_back(std::move(v));
                SkipWs();
                if (*p == ',')
                {
                    ++p;
                    continue;
                }
                if (*p == ']')
                {
                    ++p;
                    --depth;
                    return true;
                }
                return false;
            }
            return false;
        }
        if (*p == '"')
        {
            out = MMJsonValue();
            out.type = MMJSON_STRING;
            return ParseString(out.sVal);
        }
        if (std::strncmp(p, "true", 4) == 0)
        {
            p += 4;
            out = MMJsonValue();
            out.type = MMJSON_BOOL;
            out.bVal = true;
            return true;
        }
        if (std::strncmp(p, "false", 5) == 0)
        {
            p += 5;
            out = MMJsonValue();
            out.type = MMJSON_BOOL;
            out.bVal = false;
            return true;
        }
        if (std::strncmp(p, "null", 4) == 0)
        {
            p += 4;
            out = MMJsonValue();
            out.type = MMJSON_NULL;
            return true;
        }
        char* endp = nullptr;
        double d = std::strtod(p, &endp);
        if (endp == p) return false;
        p = endp;
        out = MMJsonValue();
        out.type = MMJSON_NUMBER;
        out.nVal = d;
        return true;
    }
};
}  // namespace detail

inline bool Parse(MMJsonValue& root, const char* text)
{
    if (!text) return false;
    detail::Parser ps{text, 0};
    return ps.ParseValue(root);
}

inline const MMJsonValue* Find(const MMJsonValue* obj, const char* key)
{
    if (!obj || obj->type != MMJSON_OBJECT || !key) return nullptr;
    for (const auto& kv : obj->obj)
    {
        if (kv.first == key) return &kv.second;
    }
    return nullptr;
}

inline MMString Bool(bool b)
{
    return MMString(b ? "true" : "false");
}

template <typename T>
inline MMString Num(T v)
{
    return MMString(std::to_string(v));
}

inline MMString Esc(const char* s)
{
    if (!s) return MMString("");
    std::string out;
    out.reserve(std::strlen(s) + 8U);
    for (const unsigned char* p = reinterpret_cast<const unsigned char*>(s); *p; ++p)
    {
        unsigned char c = *p;
        switch (c)
        {
            case '"': out += "\\\""; break;
            case '\\': out += "\\\\"; break;
            case '\b': out += "\\b"; break;
            case '\f': out += "\\f"; break;
            case '\n': out += "\\n"; break;
            case '\r': out += "\\r"; break;
            case '\t': out += "\\t"; break;
            default:
                if (c < 0x20U)
                {
                    char tmp[8];
                    std::snprintf(tmp, sizeof(tmp), "\\u%04x", static_cast<unsigned>(c));
                    out += tmp;
                }
                else
                {
                    out.push_back(static_cast<char>(c));
                }
                break;
        }
    }
    return MMString(out);
}

inline MMString Esc(const MMString& s)
{
    return Esc(s.GetStr());
}

inline MMString Str(const char* json, const char* key)
{
    MMJsonValue root;
    if (!Parse(root, json)) return MMString("");
    const MMJsonValue* v = Find(&root, key);
    if (!v || v->type != MMJSON_STRING) return MMString("");
    return MMString(v->sVal);
}

inline int64_t Int(const char* json, const char* key, int64_t defVal = 0)
{
    MMJsonValue root;
    if (!Parse(root, json)) return defVal;
    const MMJsonValue* v = Find(&root, key);
    if (!v || v->type != MMJSON_NUMBER) return defVal;
    return static_cast<int64_t>(v->nVal);
}

inline bool Flag(const char* json, const char* key, bool defVal = false)
{
    MMJsonValue root;
    if (!Parse(root, json)) return defVal;
    const MMJsonValue* v = Find(&root, key);
    if (!v || v->type != MMJSON_BOOL) return defVal;
    return v->bVal;
}

inline MMString ObjStr(const MMJsonValue* obj, const char* key, const char* defVal = "")
{
    const MMJsonValue* v = Find(obj, key);
    if (!v || v->type != MMJSON_STRING) return MMString(defVal ? defVal : "");
    return MMString(v->sVal);
}

inline double ObjNum(const MMJsonValue* obj, const char* key, double defVal = 0.0)
{
    const MMJsonValue* v = Find(obj, key);
    if (!v || v->type != MMJSON_NUMBER) return defVal;
    return v->nVal;
}

}  // namespace MMJson

namespace MMStorage
{

inline MMString PathJoin(const MMString& a, const MMString& b)
{
    if (a.IsEmpty()) return b;
    if (b.IsEmpty()) return a;
    std::filesystem::path p = std::filesystem::path(a.GetStr()) / b.GetStr();
    return MMString(p.string());
}

inline bool MakeDir(const char* path)
{
    if (!path || !path[0]) return false;
    std::error_code ec;
    std::filesystem::create_directories(path, ec);
    return !ec;
}

inline MMString AppDir(const char* appName)
{
#ifdef __EMSCRIPTEN__
    return MMString("/tmp/") + (appName ? appName : "mmix-studio");
#else
    const char* home = std::getenv("HOME");
    if (!home || !home[0]) home = std::getenv("USERPROFILE");
    if (!home || !home[0]) return MMString(".") + "/" + (appName ? appName : "mmix-studio");
    std::filesystem::path p = std::filesystem::path(home) / ".config" / (appName ? appName : "mmix-studio");
    return MMString(p.string());
#endif
}

inline bool ReadFileBytes(const char* path, MMBuffer& outBuf, size_t maxBytes = 16 * 1024 * 1024)
{
    if (!path || !path[0]) return false;
    std::FILE* fp = std::fopen(path, "rb");
    if (!fp) return false;
    if (std::fseek(fp, 0, SEEK_END) != 0)
    {
        std::fclose(fp);
        return false;
    }
    long sz = std::ftell(fp);
    if (sz < 0 || static_cast<size_t>(sz) > maxBytes)
    {
        std::fclose(fp);
        return false;
    }
    std::fseek(fp, 0, SEEK_SET);
    if (sz == 0)
    {
        std::fclose(fp);
        outBuf = MMBuffer();
        return true;
    }
    MMBuffer buf(static_cast<uint32_t>(sz));
    if (buf.GetSize() != static_cast<size_t>(sz))
    {
        std::fclose(fp);
        return false;
    }
    size_t got = std::fread(buf.GetBuf(), 1, static_cast<size_t>(sz), fp);
    std::fclose(fp);
    if (got != static_cast<size_t>(sz)) return false;
    outBuf = std::move(buf);
    return true;
}

inline MMString ReadTextFile(const MMString& path, size_t maxBytes = 2 * 1024 * 1024)
{
    MMBuffer buf;
    if (!ReadFileBytes(path.GetStr(), buf, maxBytes) || buf.GetSize() == 0) return MMString("");
    return MMString(reinterpret_cast<const char*>(buf.GetBuf()), static_cast<int32_t>(buf.GetSize()));
}

inline bool WriteBufferAtomic(const MMString& path, const MMBuffer& buf)
{
    if (path.IsEmpty()) return false;
    std::string tmpPath = std::string(path.GetStr()) + ".tmp";
    std::FILE* fp = std::fopen(tmpPath.c_str(), "wb");
    if (!fp) return false;
    bool ok = true;
    if (buf.GetSize() > 0)
    {
        ok = (std::fwrite(buf.GetBuf(), 1, buf.GetSize(), fp) == buf.GetSize());
    }
    if (std::fclose(fp) != 0) ok = false;
    if (!ok)
    {
        std::remove(tmpPath.c_str());
        return false;
    }
    std::error_code ec;
    std::filesystem::rename(tmpPath, path.GetStr(), ec);
    if (ec)
    {
        std::remove(path.GetStr());
        ec.clear();
        std::filesystem::rename(tmpPath, path.GetStr(), ec);
    }
    return !ec;
}

inline bool WriteTextAtomic(const MMString& path, const MMString& text)
{
    MMBuffer buf(static_cast<uint32_t>(text.GetDataLength()));
    if (text.GetDataLength() > 0 && buf.GetSize() == static_cast<size_t>(text.GetDataLength()))
    {
        std::memcpy(buf.GetBuf(), text.GetStr(), static_cast<size_t>(text.GetDataLength()));
    }
    return WriteBufferAtomic(path, buf);
}

}  // namespace MMStorage
