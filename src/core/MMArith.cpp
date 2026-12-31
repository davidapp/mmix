//
//  MMArith.cpp - Pure-integer, bit-exact TAOCP MMIX 64/128-bit & IEEE-754 arithmetic.
//

#include "MMTypes.h"
#include "MMArith.h"
namespace
{
static const uint64_t kSignBit = 0x8000000000000000ULL;
static const uint64_t kAbsMask = 0x7FFFFFFFFFFFFFFFULL;
static const uint64_t kExpMask = 0x7FF0000000000000ULL;
static const uint64_t kFracMask = 0x000FFFFFFFFFFFFFULL;
static const uint64_t kImplicit1 = 0x0010000000000000ULL;
static const uint64_t kQuietBit = 0x0008000000000000ULL;
static const uint64_t kPosInf = 0x7FF0000000000000ULL;
static const uint64_t kMaxFinite = 0x7FEFFFFFFFFFFFFFULL;
static const uint64_t kStdNaN = 0x7FF8000000000000ULL;
static const uint64_t kBit54 = 0x0040000000000000ULL;
static const uint64_t kBit55 = 0x0080000000000000ULL;

static const uint32_t kSFSignBit = 0x80000000U;
static const uint32_t kSFPosInf = 0x7F800000U;
static const uint32_t kSFMaxFin = 0x7F7FFFFFU;
static const uint32_t kSFQuietBit = 0x00400000U;
static const uint32_t kSFFracMask = 0x007FFFFFU;
static const uint32_t kSFBit25 = 0x02000000U;
static const uint32_t kSFBit26 = 0x04000000U;

struct UnpackedFP
{
    MMFloatType type;
    int32_t sign;     // 0 or 1
    int32_t exp;      // biased exp (1..2046 normal, <= 0 normalized subnormal, 2047 inf/nan)
    uint64_t frac55;  // bit 54 set for MM_FP_NUM; raw 52-bit payload for MM_FP_NAN
};

static UnpackedFP _UnpackDouble(uint64_t u)
{
    UnpackedFP r;
    r.sign = (u & kSignBit) ? 1 : 0;
    int32_t exp = (int32_t)((u >> 52) & 0x7FFULL);
    uint64_t frac = u & kFracMask;
    if (exp == 0x7FF)
    {
        r.exp = 0x7FF;
        if (frac == 0)
        {
            r.type = MM_FP_INF;
            r.frac55 = 0;
        }
        else
        {
            r.type = MM_FP_NAN;
            r.frac55 = frac;
        }
        return r;
    }
    if (exp == 0)
    {
        if (frac == 0)
        {
            r.type = MM_FP_ZRO;
            r.exp = 0;
            r.frac55 = 0;
            return r;
        }
        exp = 1;
        while ((frac & kImplicit1) == 0)
        {
            frac <<= 1;
            --exp;
        }
        r.type = MM_FP_NUM;
        r.exp = exp;
        r.frac55 = frac << 2;
        return r;
    }
    r.type = MM_FP_NUM;
    r.exp = exp;
    r.frac55 = (frac | kImplicit1) << 2;
    return r;
}

static bool _IsSNaN(uint64_t u)
{
    return ((u & kExpMask) == kExpMask) && ((u & kFracMask) != 0) && ((u & kQuietBit) == 0);
}

static uint64_t _HandleNaN2(uint64_t y, const UnpackedFP& uy, uint64_t z, const UnpackedFP& uz, uint32_t* outExc)
{
    if ((uy.type == MM_FP_NAN && _IsSNaN(y)) || (uz.type == MM_FP_NAN && _IsSNaN(z)))
    {
        *outExc |= MM_EXC_I;
    }
    if (uy.type == MM_FP_NAN)
    {
        return y | kQuietBit;
    }
    return z | kQuietBit;
}

static uint64_t _PackDouble(uint64_t frac, int32_t exp, int32_t sign, int32_t roundMode, uint32_t* outExc)
{
    uint64_t signBit = (uint64_t)sign << 63;
    if (frac == 0)
    {
        return signBit;
    }
    while (frac >= kBit55)
    {
        uint64_t lost = frac & 1ULL;
        frac = (frac >> 1) | lost;
        ++exp;
    }
    while (frac < kBit54)
    {
        frac <<= 1;
        --exp;
    }

    bool tiny = false;
    if (exp <= 0)
    {
        tiny = true;
        int32_t shift = 1 - exp;
        if (shift >= 56)
        {
            frac = 1ULL;  // non-zero sticky
        }
        else
        {
            uint64_t mask = (1ULL << shift) - 1ULL;
            uint64_t sticky = (frac & mask) ? 1ULL : 0ULL;
            frac = (frac >> shift) | sticky;
        }
        exp = 0;
    }

    uint64_t rem2 = frac & 3ULL;
    bool inexact = (rem2 != 0);
    bool roundUp = false;
    if (roundMode == MM_ROUND_NEAR)
    {
        roundUp = (rem2 > 2ULL) || (rem2 == 2ULL && ((frac & 4ULL) != 0));
    }
    else if (roundMode == MM_ROUND_UP)
    {
        roundUp = (sign == 0) && inexact;
    }
    else if (roundMode == MM_ROUND_DOWN)
    {
        roundUp = (sign != 0) && inexact;
    }

    uint64_t sig = frac >> 2;
    if (roundUp)
    {
        ++sig;
    }

    if (exp == 0)
    {
        if (sig >= kImplicit1)
        {
            exp = 1;
        }
    }
    else
    {
        if (sig >= (kImplicit1 << 1))
        {
            sig >>= 1;
            ++exp;
        }
    }

    if (exp >= 2047)
    {
        *outExc |= MM_EXC_O | MM_EXC_X;
        if (roundMode == MM_ROUND_OFF)
        {
            return signBit | kMaxFinite;
        }
        if (roundMode == MM_ROUND_UP)
        {
            return (sign == 0) ? (signBit | kPosInf) : (signBit | kMaxFinite);
        }
        if (roundMode == MM_ROUND_DOWN)
        {
            return (sign != 0) ? (signBit | kPosInf) : (signBit | kMaxFinite);
        }
        return signBit | kPosInf;
    }

    if (inexact)
    {
        *outExc |= MM_EXC_X;
        if (tiny)
        {
            *outExc |= MM_EXC_U;
        }
    }

    return signBit | ((uint64_t)exp << 52) | (sig & kFracMask);
}

static uint32_t _PackShort(uint32_t frac26, int32_t exp, int32_t sign, int32_t roundMode, uint32_t* outExc)
{
    uint32_t signBit = (uint32_t)sign << 31;
    if (frac26 == 0)
    {
        return signBit;
    }
    while (frac26 >= kSFBit26)
    {
        uint32_t lost = frac26 & 1U;
        frac26 = (frac26 >> 1) | lost;
        ++exp;
    }
    while (frac26 < kSFBit25)
    {
        frac26 <<= 1;
        --exp;
    }

    bool tiny = false;
    if (exp <= 0)
    {
        tiny = true;
        int32_t shift = 1 - exp;
        if (shift >= 27)
        {
            frac26 = 1U;
        }
        else
        {
            uint32_t mask = (1U << shift) - 1U;
            uint32_t sticky = (frac26 & mask) ? 1U : 0U;
            frac26 = (frac26 >> shift) | sticky;
        }
        exp = 0;
    }

    uint32_t rem2 = frac26 & 3U;
    bool inexact = (rem2 != 0);
    bool roundUp = false;
    if (roundMode == MM_ROUND_NEAR)
    {
        roundUp = (rem2 > 2U) || (rem2 == 2U && ((frac26 & 4U) != 0));
    }
    else if (roundMode == MM_ROUND_UP)
    {
        roundUp = (sign == 0) && inexact;
    }
    else if (roundMode == MM_ROUND_DOWN)
    {
        roundUp = (sign != 0) && inexact;
    }

    uint32_t sig = frac26 >> 2;
    if (roundUp)
    {
        ++sig;
    }

    if (exp == 0)
    {
        if (sig >= 0x00800000U)
        {
            exp = 1;
        }
    }
    else
    {
        if (sig >= 0x01000000U)
        {
            sig >>= 1;
            ++exp;
        }
    }

    if (exp >= 255)
    {
        *outExc |= MM_EXC_O | MM_EXC_X;
        if (roundMode == MM_ROUND_OFF)
        {
            return signBit | kSFMaxFin;
        }
        if (roundMode == MM_ROUND_UP)
        {
            return (sign == 0) ? (signBit | kSFPosInf) : (signBit | kSFMaxFin);
        }
        if (roundMode == MM_ROUND_DOWN)
        {
            return (sign != 0) ? (signBit | kSFPosInf) : (signBit | kSFMaxFin);
        }
        return signBit | kSFPosInf;
    }

    if (inexact)
    {
        *outExc |= MM_EXC_X;
        if (tiny)
        {
            *outExc |= MM_EXC_U;
        }
    }

    return signBit | ((uint32_t)exp << 23) | (sig & kSFFracMask);
}

// Compare exact |y - z| against exact (em * 2^(ee - 1075)) * 2^scaleExp.
// Precondition: y and z are finite (ZRO or NUM), eps is positive finite (NUM).
// Returns true iff |y - z| <= eps * 2^scaleExp.
static bool _AbsDiffLeEpsScale(const UnpackedFP& y, const UnpackedFP& z, const UnpackedFP& e, int32_t scaleExp)
{
    // Express |y - z| as exact (dm_hi, dm_lo) * 2^(dExp - 1075) or detect huge exponent gap.
    // Wait: both y and z have 53-bit significands ym = frac55 >> 2, zm = frac55 >> 2.
    uint64_t ym = (y.type == MM_FP_NUM) ? (y.frac55 >> 2) : 0ULL;
    uint64_t zm = (z.type == MM_FP_NUM) ? (z.frac55 >> 2) : 0ULL;
    int32_t ye = y.exp;
    int32_t ze = z.exp;

    // Make |a| >= |b|
    int32_t aSign = y.sign, bSign = z.sign;
    uint64_t am = ym, bm = zm;
    int32_t ae = ye, be = ze;
    if (bm != 0 && (am == 0 || be > ae || (be == ae && bm > am)))
    {
        aSign = z.sign;
        bSign = y.sign;
        am = zm;
        bm = ym;
        ae = ze;
        be = ye;
    }

    if (am == 0)
    {
        // |0 - 0| = 0 <= anything >= 0
        return true;
    }

    // Effective threshold T = em * 2^(tExp - 1075), where em is 53-bit [2^52, 2^53)
    // and tExp = e.exp + scaleExp.
    uint64_t em = e.frac55 >> 2;
    int32_t tExp = e.exp + scaleExp;

    // Case 1: bm == 0 -> |y - z| = am * 2^(ae - 1075). Direct compare!
    if (bm == 0)
    {
        if (ae != tExp) return ae < tExp;
        return am <= em;
    }

    // Case 2: exact difference when ae - be is large (>= 56)
    int32_t gap = ae - be;
    bool sameSign = (aSign == bSign);
    if (gap >= 56)
    {
        // |y - z| = (am * 2^gap +/- bm) * 2^(be - 1075).
        // Normalized top bits:
        // If sameSign: |a| - |b| is strictly slightly less than am * 2^(ae - 1075).
        //   Wait: if am == 2^52 (exact power of 2), subtracting bm > 0 drops exponent to ae - 1,
        //   with value strictly between (2^53 - 1)*2^(ae - 1 - 1075) and 2^53 * 2^(ae - 1 - 1075)!
        // If !sameSign: |a| + |b| is strictly slightly greater than am * 2^(ae - 1075),
        //   strictly less than (am + 1) * 2^(ae - 1075).
        if (sameSign)
        {
            // Compare (am - epsilon_tiny) * 2^ae vs em * 2^tExp
            if (ae < tExp) return true;
            if (ae > tExp)
            {
                // Even if am == 2^52 and ae == tExp + 1, value is (2^52 - bm/2^gap)*2^(tExp+1)
                // = (2^53 - bm/2^(gap-1))*2^tExp > (2^53 - 1)*2^tExp >= em * 2^tExp since em <= 2^53 - 1!
                return false;
            }
            // ae == tExp: value = am - bm/2^gap < am, and > am - 1.
            // Since em is integer: am - bm/2^gap <= em iff am <= em (since am - 1 < val < am,
            // val <= em iff em >= am).
            return am <= em;
        }
        else
        {
            // Compare (am + tiny) * 2^ae vs em * 2^tExp
            if (ae < tExp) return true;
            if (ae > tExp) return false;
            // ae == tExp: value = am + bm/2^gap > am, and < am + 1.
            // Since em is integer: val <= em iff am < em!
            return am < em;
        }
    }

    // Case 3: 0 <= gap < 56 -> compute exact 128-bit |a - b| in units of 2^(be - 1075)!
    // am << gap fits in 53 + 55 = 108 bits!
    uint64_t aHi = (gap == 0) ? 0ULL : (am >> (64 - gap));
    uint64_t aLo = am << gap;
    uint64_t dHi = aHi;
    uint64_t dLo = aLo;
    if (sameSign)
    {
        if (dLo < bm) --dHi;
        dLo -= bm;
    }
    else
    {
        uint64_t prev = dLo;
        dLo += bm;
        if (dLo < prev) ++dHi;
    }

    if (dHi == 0 && dLo == 0)
    {
        return true;
    }

    // Find highest bit position of (dHi, dLo) (0..127)
    int32_t msb = 0;
    if (dHi != 0)
    {
        msb = 64;
        uint64_t t = dHi;
        while (t >>= 1)
            ++msb;
    }
    else
    {
        uint64_t t = dLo;
        while (t >>= 1)
            ++msb;
    }
    // Value of D = (dHi, dLo) * 2^(be - 1075), so floor(log2(D)) = msb + be - 1075.
    // Value of T = em * 2^(tExp - 1075), and 2^52 <= em < 2^53, so floor(log2(T)) = 52 + tExp - 1075.
    int32_t dFloorLog2 = msb + be;
    int32_t tFloorLog2 = 52 + tExp;
    if (dFloorLog2 != tFloorLog2)
    {
        return dFloorLog2 < tFloorLog2;
    }

    // Same floor(log2): shift em left by (msb - 52) or D left by (52 - msb) to compare exact 128-bit!
    if (msb >= 52)
    {
        int32_t sh = msb - 52;  // 0..56
        uint64_t eHi = (sh == 0) ? 0ULL : (em >> (64 - sh));
        uint64_t eLo = em << sh;
        if (dHi != eHi) return dHi < eHi;
        return dLo <= eLo;
    }
    else
    {
        int32_t sh = 52 - msb;  // 1..52, dHi == 0
        uint64_t dScaled = dLo << sh;
        return dScaled <= em;
    }
}

// Knuth's fepscomp (TAOCP Vol 2 §4.2.2 & mmix-arith.w):
//   isSim == false: FEQLE (approximate equality ≈, returns 1 or 0)
//   isSim == true : FCMPE (epsilon compare ~, returns -1, 0, or +1)
// Returns -2 on invalid/unordered (sets MM_EXC_I).
static int64_t _FEpsComp(uint64_t y, uint64_t z, uint64_t eps, bool isSim, uint32_t* outExc)
{
    UnpackedFP uy = _UnpackDouble(y);
    UnpackedFP uz = _UnpackDouble(z);
    UnpackedFP ue = _UnpackDouble(eps);

    // Invalid if any operand is NaN, or eps has sign bit set (negative per Knuth mmix-arith.w).
    if (uy.type == MM_FP_NAN || uz.type == MM_FP_NAN || ue.type == MM_FP_NAN || (eps & kSignBit) != 0)
    {
        if (outExc) *outExc |= MM_EXC_I;
        return -2;
    }

    // If eps is +0.0, reduces to exact comparison.
    if (ue.type == MM_FP_ZRO)
    {
        int64_t c = MMArith::FCmp(y, z, outExc);
        if (isSim) return c;
        return (c == 0) ? 1 : 0;
    }

    // Check eps >= 2.0 (biased exp >= 1024, or +Inf)
    if (ue.type == MM_FP_INF || ue.exp >= 1024)
    {
        // N_eps(±Inf) = everything! Wait: for finite u, N_eps(0) = {0} STILL!
        // Specifically for FEQLE (approx): 0 ≈ x iff x == 0; for non-zero finite/Inf with eps >= 2:
        // Wait: check N_2(1.0) = [-3, 5], does 100 belong to N_2(1.0)? NO!
        // Only ±Inf has N_eps(±Inf) = everything when eps >= 2!
        if (uy.type == MM_FP_INF && uz.type == MM_FP_INF)
        {
            return isSim ? 0 : 1;
        }
        if (uy.type == MM_FP_INF || uz.type == MM_FP_INF)
        {
            // One is ±Inf, other is finite.
            // Finite u is in N_eps(±Inf), while ±Inf is NOT in N_eps(finite) unless eps == +Inf && u != 0.
            if (isSim) return 0;  // u in N_eps(±Inf) -> compatible (~)!
            // For FEQLE: need ±Inf in N_eps(finite) too -> only if eps == +Inf and finite != 0!
            if (ue.type == MM_FP_INF && uy.type != MM_FP_ZRO && uz.type != MM_FP_ZRO) return 1;
            return 0;
        }
        if (ue.type == MM_FP_INF)
        {
            // Both finite, eps == +Inf
            if (uy.type == MM_FP_ZRO && uz.type == MM_FP_ZRO) return isSim ? 0 : 1;
            if (uy.type == MM_FP_ZRO || uz.type == MM_FP_ZRO) return isSim ? 0 : 0;
            return isSim ? 0 : 1;
        }
    }

    // Handle infinities when 0 < eps < 2.0
    if (uy.type == MM_FP_INF || uz.type == MM_FP_INF)
    {
        bool epsGe1 = (ue.exp >= 1023);  // 1.0 <= eps < 2.0
        if (uy.type == MM_FP_INF && uz.type == MM_FP_INF)
        {
            if (uy.sign == uz.sign) return isSim ? 0 : 1;
            // +Inf vs -Inf with eps < 2.0: neither is in the other's neighborhood!
            if (!isSim) return 0;
            return (uy.sign == 0) ? 1 : -1;
        }
        // Exactly one is Inf, other is finite
        if (epsGe1)
        {
            // N_eps(±Inf) = everything except ∓Inf -> contains all finite numbers!
            // Finite u's N_eps(u) does NOT contain Inf.
            if (isSim) return 0;
            return 0;  // FEQLE is false
        }
        else
        {
            // eps < 1.0: N_eps(±Inf) = {±Inf}
            if (!isSim) return 0;
            if (uy.type == MM_FP_INF) return (uy.sign == 0) ? 1 : -1;
            return (uz.sign == 0) ? -1 : 1;
        }
    }

    // Both y and z are finite (ZRO or NUM), eps is finite positive (NUM).
    if (uy.type == MM_FP_ZRO && uz.type == MM_FP_ZRO)
    {
        return isSim ? 0 : 1;
    }

    // Scale exponent for non-zero u: max(rawExp, 1) - 1022.
    // Note: in our UnpackedFP, normal u has rawExp = u.exp >= 1, and subnormal u has u.exp <= 0 (so rawExp = 0 -> max(0,1)-1022 = -1021).
    int32_t sy = (uy.type == MM_FP_NUM) ? ((uy.exp > 1 ? uy.exp : 1) - 1022) : -1000000;
    int32_t sz = (uz.type == MM_FP_NUM) ? ((uz.exp > 1 ? uz.exp : 1) - 1022) : -1000000;

    if (!isSim)
    {
        // FEQLE: need BOTH y in N_e(z) AND z in N_e(y).
        if (uy.type == MM_FP_ZRO || uz.type == MM_FP_ZRO) return 0;
        int32_t minScale = (sy < sz) ? sy : sz;
        return _AbsDiffLeEpsScale(uy, uz, ue, minScale) ? 1 : 0;
    }
    else
    {
        // FCMPE: compatible (0) iff EITHER y in N_e(z) OR z in N_e(y) -> max(sy, sz)!
        int32_t maxScale = (sy > sz) ? sy : sz;
        if (_AbsDiffLeEpsScale(uy, uz, ue, maxScale))
        {
            return 0;
        }
        return MMArith::FCmp(y, z, nullptr);
    }
}

}  // namespace

int32_t MMArith::ResolveRoundMode(int32_t yMode, uint64_t rA)
{
    if (yMode == MM_ROUND_CURRENT)
    {
        uint32_t m = (uint32_t)((rA >> 16) & 3ULL);
        switch (m)
        {
            case 0:
                return MM_ROUND_NEAR;
            case 1:
                return MM_ROUND_OFF;
            case 2:
                return MM_ROUND_UP;
            case 3:
                return MM_ROUND_DOWN;
        }
    }
    if (yMode >= MM_ROUND_OFF && yMode <= MM_ROUND_NEAR)
    {
        return yMode;
    }
    return 0;  // illegal
}

int64_t MMArith::AddSigned(int64_t y, int64_t z, uint32_t* outExc)
{
    uint64_t uy = (uint64_t)y;
    uint64_t uz = (uint64_t)z;
    uint64_t sum = uy + uz;
    if ((((uy ^ sum) & (uz ^ sum)) & kSignBit) != 0)
    {
        if (outExc) *outExc |= MM_EXC_V;
    }
    return (int64_t)sum;
}

int64_t MMArith::SubSigned(int64_t y, int64_t z, uint32_t* outExc)
{
    uint64_t uy = (uint64_t)y;
    uint64_t uz = (uint64_t)z;
    uint64_t diff = uy - uz;
    if ((((uy ^ uz) & (uy ^ diff)) & kSignBit) != 0)
    {
        if (outExc) *outExc |= MM_EXC_V;
    }
    return (int64_t)diff;
}

uint64_t MMArith::MulU128(uint64_t a, uint64_t b, uint64_t* outHi)
{
    uint64_t aLo = a & 0xFFFFFFFFULL;
    uint64_t aHi = a >> 32;
    uint64_t bLo = b & 0xFFFFFFFFULL;
    uint64_t bHi = b >> 32;

    uint64_t p0 = aLo * bLo;
    uint64_t p1 = aLo * bHi;
    uint64_t p2 = aHi * bLo;
    uint64_t p3 = aHi * bHi;

    uint64_t mid = (p0 >> 32) + (p1 & 0xFFFFFFFFULL) + (p2 & 0xFFFFFFFFULL);
    uint64_t lo = (p0 & 0xFFFFFFFFULL) | (mid << 32);
    uint64_t hi = p3 + (p1 >> 32) + (p2 >> 32) + (mid >> 32);
    if (outHi) *outHi = hi;
    return lo;
}

int64_t MMArith::MulSigned(int64_t y, int64_t z, uint32_t* outExc)
{
    uint64_t hi = 0;
    uint64_t lo = MulU128((uint64_t)y, (uint64_t)z, &hi);
    if (y < 0) hi -= (uint64_t)z;
    if (z < 0) hi -= (uint64_t)y;
    uint64_t expectedHi = (lo & kSignBit) ? ~0ULL : 0ULL;
    if (hi != expectedHi)
    {
        if (outExc) *outExc |= MM_EXC_V;
    }
    return (int64_t)lo;
}

uint64_t MMArith::DivU128(uint64_t hi, uint64_t lo, uint64_t d, uint64_t* outRem)
{
    if (hi >= d)
    {
        if (outRem) *outRem = lo;
        return hi;
    }
    uint64_t rem = hi;
    uint64_t quo = lo;
    for (int32_t i = 0; i < 64; ++i)
    {
        uint64_t carry = rem >> 63;
        rem = (rem << 1) | (quo >> 63);
        quo <<= 1;
        if (carry || rem >= d)
        {
            rem -= d;
            quo |= 1ULL;
        }
    }
    if (outRem) *outRem = rem;
    return quo;
}

int64_t MMArith::DivSignedFloor(int64_t y, int64_t z, int64_t* outRem, uint32_t* outExc)
{
    if (z == 0)
    {
        if (outExc) *outExc |= MM_EXC_D;
        if (outRem) *outRem = y;
        return 0;
    }
    if ((uint64_t)y == kSignBit && z == -1)
    {
        if (outExc) *outExc |= MM_EXC_V;
        if (outRem) *outRem = 0;
        return y;
    }
    bool yNeg = (y < 0);
    bool zNeg = (z < 0);
    uint64_t uy = yNeg ? (0ULL - (uint64_t)y) : (uint64_t)y;
    uint64_t uz = zNeg ? (0ULL - (uint64_t)z) : (uint64_t)z;
    uint64_t q = uy / uz;
    uint64_t r = uy % uz;
    if (yNeg == zNeg)
    {
        if (outRem) *outRem = zNeg ? (int64_t)(0ULL - r) : (int64_t)r;
        return (int64_t)q;
    }
    else
    {
        if (r == 0)
        {
            if (outRem) *outRem = 0;
            return (int64_t)(0ULL - q);
        }
        uint64_t qFloor = q + 1ULL;
        uint64_t rFloor = uz - r;
        if (outRem) *outRem = zNeg ? (int64_t)(0ULL - rFloor) : (int64_t)rFloor;
        return (int64_t)(0ULL - qFloor);
    }
}

int64_t MMArith::ShiftLeftSigned(int64_t y, uint64_t z, uint32_t* outExc)
{
    if (z >= 64ULL)
    {
        if (y != 0 && outExc) *outExc |= MM_EXC_V;
        return 0;
    }
    if (z == 0ULL)
    {
        return y;
    }
    uint64_t shifted = (uint64_t)y << z;
    int64_t back = ShiftRightSigned((int64_t)shifted, z);
    if (back != y && outExc)
    {
        *outExc |= MM_EXC_V;
    }
    return (int64_t)shifted;
}

uint64_t MMArith::ShiftLeftUnsigned(uint64_t y, uint64_t z)
{
    if (z >= 64ULL) return 0ULL;
    return y << z;
}

int64_t MMArith::ShiftRightSigned(int64_t y, uint64_t z)
{
    if (z >= 64ULL) return (y < 0) ? -1 : 0;
    if (z == 0ULL) return y;
    uint64_t u = (uint64_t)y;
    uint64_t signExt = (y < 0) ? (~0ULL << (64ULL - z)) : 0ULL;
    return (int64_t)((u >> z) | signExt);
}

uint64_t MMArith::ShiftRightUnsigned(uint64_t y, uint64_t z)
{
    if (z >= 64ULL) return 0ULL;
    return y >> z;
}

uint64_t MMArith::ByteDiff(uint64_t y, uint64_t z)
{
    uint64_t res = 0;
    for (int32_t i = 0; i < 64; i += 8)
    {
        uint64_t yb = (y >> i) & 0xFFULL;
        uint64_t zb = (z >> i) & 0xFFULL;
        if (yb > zb) res |= (yb - zb) << i;
    }
    return res;
}

uint64_t MMArith::WydeDiff(uint64_t y, uint64_t z)
{
    uint64_t res = 0;
    for (int32_t i = 0; i < 64; i += 16)
    {
        uint64_t yw = (y >> i) & 0xFFFFULL;
        uint64_t zw = (z >> i) & 0xFFFFULL;
        if (yw > zw) res |= (yw - zw) << i;
    }
    return res;
}

uint64_t MMArith::TetraDiff(uint64_t y, uint64_t z)
{
    uint64_t res = 0;
    uint64_t y0 = y & 0xFFFFFFFFULL;
    uint64_t z0 = z & 0xFFFFFFFFULL;
    if (y0 > z0) res |= (y0 - z0);
    uint64_t y1 = y >> 32;
    uint64_t z1 = z >> 32;
    if (y1 > z1) res |= (y1 - z1) << 32;
    return res;
}

uint64_t MMArith::OctaDiff(uint64_t y, uint64_t z)
{
    return (y > z) ? (y - z) : 0ULL;
}

uint64_t MMArith::SidewaysAdd(uint64_t y, uint64_t z)
{
    uint64_t v = y & ~z;
    v = v - ((v >> 1) & 0x5555555555555555ULL);
    v = (v & 0x3333333333333333ULL) + ((v >> 2) & 0x3333333333333333ULL);
    v = (v + (v >> 4)) & 0x0F0F0F0F0F0F0F0FULL;
    return (v * 0x0101010101010101ULL) >> 56;
}

uint64_t MMArith::BoolMult(uint64_t y, uint64_t z, bool useXor)
{
    uint64_t x = 0;
    for (int32_t k = 0; k < 8; ++k)
    {
        uint64_t yk = (y >> (k * 8)) & 0xFFULL;
        if (yk != 0)
        {
            uint64_t mask = ((z >> k) & 0x0101010101010101ULL) * 0xFFULL;
            uint64_t rep = yk * 0x0101010101010101ULL;
            if (useXor)
                x ^= (mask & rep);
            else
                x |= (mask & rep);
        }
    }
    return x;
}

uint64_t MMArith::FAdd(uint64_t y, uint64_t z, int32_t roundMode, uint32_t* outExc)
{
    uint32_t localExc = 0;
    uint32_t* exc = outExc ? outExc : &localExc;
    UnpackedFP uy = _UnpackDouble(y);
    UnpackedFP uz = _UnpackDouble(z);

    if (uy.type == MM_FP_NAN || uz.type == MM_FP_NAN)
    {
        return _HandleNaN2(y, uy, z, uz, exc);
    }

    if (uy.type == MM_FP_INF || uz.type == MM_FP_INF)
    {
        if (uy.type == MM_FP_INF && uz.type == MM_FP_INF && uy.sign != uz.sign)
        {
            *exc |= MM_EXC_I;
            return kStdNaN;
        }
        return (uy.type == MM_FP_INF) ? y : z;
    }

    if (uy.type == MM_FP_ZRO && uz.type == MM_FP_ZRO)
    {
        if (uy.sign == uz.sign) return y;
        return (roundMode == MM_ROUND_DOWN) ? kSignBit : 0ULL;
    }
    if (uy.type == MM_FP_ZRO) return z;
    if (uz.type == MM_FP_ZRO) return y;

    // Order by exponent (and magnitude on tie)
    if (uz.exp > uy.exp || (uz.exp == uy.exp && uz.frac55 > uy.frac55))
    {
        UnpackedFP tmp = uy;
        uy = uz;
        uz = tmp;
    }

    int32_t shift = uy.exp - uz.exp;
    // Use 56-bit (guard + round + sticky) alignment so cancellation by 1 bit
    // in opposite-sign subtraction remains 0-ULP exact in all 4 IEEE rounding modes.
    uint64_t yf = uy.frac55 << 1;
    uint64_t zf = uz.frac55 << 1;

    if (shift >= 57)
    {
        zf = 1ULL;  // non-zero sticky
    }
    else if (shift > 0)
    {
        uint64_t mask = (1ULL << shift) - 1ULL;
        uint64_t sticky = (zf & mask) ? 1ULL : 0ULL;
        zf = (zf >> shift) | sticky;
    }

    if (uy.sign == uz.sign)
    {
        uint64_t sum = yf + zf;
        return _PackDouble(sum, uy.exp - 1, uy.sign, roundMode, exc);
    }
    else
    {
        if (yf == zf)
        {
            return (roundMode == MM_ROUND_DOWN) ? kSignBit : 0ULL;
        }
        uint64_t diff = yf - zf;
        return _PackDouble(diff, uy.exp - 1, uy.sign, roundMode, exc);
    }
}

uint64_t MMArith::FSub(uint64_t y, uint64_t z, int32_t roundMode, uint32_t* outExc)
{
    // If z is NaN, do not flip sign of NaN (match Knuth mmix-arith.w: negate only non-NaN or flip sign bit).
    // In mmix-arith.w, FSUB calls fplus(y, z ^ sign_bit) unless z is NaN where quiet NaN payload is preserved.
    UnpackedFP uz = _UnpackDouble(z);
    if (uz.type == MM_FP_NAN)
    {
        uint32_t localExc = 0;
        uint32_t* exc = outExc ? outExc : &localExc;
        UnpackedFP uy = _UnpackDouble(y);
        return _HandleNaN2(y, uy, z, uz, exc);
    }
    return FAdd(y, z ^ kSignBit, roundMode, outExc);
}

uint64_t MMArith::FMul(uint64_t y, uint64_t z, int32_t roundMode, uint32_t* outExc)
{
    uint32_t localExc = 0;
    uint32_t* exc = outExc ? outExc : &localExc;
    UnpackedFP uy = _UnpackDouble(y);
    UnpackedFP uz = _UnpackDouble(z);

    if (uy.type == MM_FP_NAN || uz.type == MM_FP_NAN)
    {
        return _HandleNaN2(y, uy, z, uz, exc);
    }

    int32_t resSign = uy.sign ^ uz.sign;
    if ((uy.type == MM_FP_INF && uz.type == MM_FP_ZRO) || (uy.type == MM_FP_ZRO && uz.type == MM_FP_INF))
    {
        *exc |= MM_EXC_I;
        return kStdNaN;
    }
    if (uy.type == MM_FP_INF || uz.type == MM_FP_INF)
    {
        return ((uint64_t)resSign << 63) | kPosInf;
    }
    if (uy.type == MM_FP_ZRO || uz.type == MM_FP_ZRO)
    {
        return (uint64_t)resSign << 63;
    }

    // 53-bit x 53-bit -> 105 or 106-bit exact product
    uint64_t ym = uy.frac55 >> 2;
    uint64_t zm = uz.frac55 >> 2;
    uint64_t pHi = 0;
    uint64_t pLo = MulU128(ym, zm, &pHi);
    // Value = (pHi * 2^64 + pLo) * 2^(uy.exp + uz.exp - 2150).
    // Bit 104 is bit 40 of pHi; bit 105 is bit 41 of pHi.
    // We want bit 54 aligned with bit 104 (shift right by 50):
    //   frac = (pHi << 14) | (pLo >> 50), sticky = (pLo & ((1ULL << 50) - 1)) != 0.
    // Then frac has bit 54 or bit 55 set!
    // Check exponent: frac * 2^(exp - 1077) = (P / 2^50) * 2^(exp - 1077) = P * 2^(exp - 1127).
    // Wait: P * 2^(uy.exp + uz.exp - 2150) => exp - 1127 = uy.exp + uz.exp - 2150 => exp = uy.exp + uz.exp - 1023!
    uint64_t sticky = (pLo & ((1ULL << 50) - 1ULL)) ? 1ULL : 0ULL;
    uint64_t frac = (pHi << 14) | (pLo >> 50) | sticky;
    int32_t exp = uy.exp + uz.exp - 1023;
    return _PackDouble(frac, exp, resSign, roundMode, exc);
}

uint64_t MMArith::FDiv(uint64_t y, uint64_t z, int32_t roundMode, uint32_t* outExc)
{
    uint32_t localExc = 0;
    uint32_t* exc = outExc ? outExc : &localExc;
    UnpackedFP uy = _UnpackDouble(y);
    UnpackedFP uz = _UnpackDouble(z);

    if (uy.type == MM_FP_NAN || uz.type == MM_FP_NAN)
    {
        return _HandleNaN2(y, uy, z, uz, exc);
    }

    int32_t resSign = uy.sign ^ uz.sign;
    if ((uy.type == MM_FP_INF && uz.type == MM_FP_INF) || (uy.type == MM_FP_ZRO && uz.type == MM_FP_ZRO))
    {
        *exc |= MM_EXC_I;
        return kStdNaN;
    }
    if (uz.type == MM_FP_ZRO)
    {
        *exc |= MM_EXC_Z;
        return ((uint64_t)resSign << 63) | kPosInf;
    }
    if (uy.type == MM_FP_INF || uz.type == MM_FP_INF)
    {
        if (uy.type == MM_FP_INF) return ((uint64_t)resSign << 63) | kPosInf;
        return (uint64_t)resSign << 63;
    }
    if (uy.type == MM_FP_ZRO)
    {
        return (uint64_t)resSign << 63;
    }

    uint64_t ym = uy.frac55 >> 2;  // [2^52, 2^53)
    uint64_t zm = uz.frac55 >> 2;  // [2^52, 2^53)
    int32_t exp = uy.exp - uz.exp + 1023;

    // Ensure ym < zm so quotient of (ym * 2^55) / zm fits in [2^54, 2^55)!
    // Wait: if ym >= zm, divide (ym * 2^54) / zm -> quotient in [2^54, 2^55)!
    // If ym < zm, divide (ym * 2^55) / zm -> quotient in [2^54, 2^55), and --exp!
    uint64_t numHi = 0, numLo = 0;
    if (ym >= zm)
    {
        // ym * 2^54: hi = ym >> 10, lo = ym << 54.
        // Wait: DivU128 requires numHi < zm! Since ym < 2^53, numHi = ym >> 10 < 2^43 < 2^52 <= zm! ALWAYS TRUE!
        numHi = ym >> 10;
        numLo = ym << 54;
    }
    else
    {
        --exp;
        // ym * 2^55: hi = ym >> 9, lo = ym << 55. numHi < 2^44 < zm! ALWAYS TRUE!
        numHi = ym >> 9;
        numLo = ym << 55;
    }

    uint64_t rem = 0;
    uint64_t quo = DivU128(numHi, numLo, zm, &rem);
    // quo has bit 54 set (2^54 <= quo < 2^55), bit 1 is round bit, bit 0 is sticky bit (Wait:
    // we computed quotient to 55 bits, so bit 0 is 1/4 ULP! If rem != 0, we need sticky OR'd into bit 0?
    // Wait: let's check!
    // If quo is in [2^54, 2^55), bit 54 = implicit 1, bits 53..2 = 52 fraction bits, bit 1 = half-ULP round bit,
    // bit 0 = quarter-ULP bit! If rem != 0, true value is strictly > quo, so setting bit 0 to 1 whenever rem != 0
    // keeps bit 0 as a TRUE sticky bit because bit 0 is ONLY tested for nonzero (rem2 = frac & 3)!)
    if (rem != 0)
    {
        quo |= 1ULL;
    }
    return _PackDouble(quo, exp, resSign, roundMode, exc);
}

uint64_t MMArith::FSqrt(uint64_t z, int32_t roundMode, uint32_t* outExc)
{
    uint32_t localExc = 0;
    uint32_t* exc = outExc ? outExc : &localExc;
    UnpackedFP uz = _UnpackDouble(z);

    if (uz.type == MM_FP_NAN)
    {
        if (_IsSNaN(z)) *exc |= MM_EXC_I;
        return z | kQuietBit;
    }
    if (uz.type == MM_FP_ZRO)
    {
        return z;  // sqrt(-0.0) == -0.0, sqrt(+0.0) == +0.0
    }
    if (uz.sign != 0)
    {
        *exc |= MM_EXC_I;
        return kStdNaN;
    }
    if (uz.type == MM_FP_INF)
    {
        return z;
    }

    uint64_t m = uz.frac55 >> 2;  // [2^52, 2^53)
    int32_t e = uz.exp - 1023;    // unbiased exponent
    int32_t resExp = 0;
    uint64_t nHi = 0, nLo = 0;
    if ((e & 1) == 0)
    {
        resExp = (e / 2) + 1023;
        // N = m * 2^54 (107 bits, top bit 106)
        nHi = m >> 10;
        nLo = m << 54;
    }
    else
    {
        resExp = ((e - 1) / 2) + 1023;
        // N = m * 2^55 (108 bits, top bit 107)
        nHi = m >> 9;
        nLo = m << 55;
    }

    // 54-step digit-by-digit binary integer square root of 108-bit N
    uint64_t q = 0;
    uint64_t r = 0;
    for (int32_t step = 53; step >= 0; --step)
    {
        int32_t bitPos = step * 2;
        uint64_t pair = 0;
        if (bitPos >= 64)
        {
            pair = (nHi >> (bitPos - 64)) & 3ULL;
        }
        else
        {
            pair = (nLo >> bitPos) & 3ULL;
        }
        r = (r << 2) | pair;
        uint64_t trial = (q << 2) | 1ULL;
        if (r >= trial)
        {
            r -= trial;
            q = (q << 1) | 1ULL;
        }
        else
        {
            q <<= 1;
        }
    }

    // q is in [2^53, 2^54): bit 53 = implicit 1, bits 52..1 = 52 frac bits, bit 0 = round bit.
    // Shift left 1 and fold remainder into bit 0 sticky!
    uint64_t frac55 = (q << 1) | ((r != 0) ? 1ULL : 0ULL);
    return _PackDouble(frac55, resExp, 0, roundMode, exc);
}

uint64_t MMArith::FRem(uint64_t y, uint64_t z, uint32_t* outExc)
{
    uint32_t localExc = 0;
    uint32_t* exc = outExc ? outExc : &localExc;
    UnpackedFP uy = _UnpackDouble(y);
    UnpackedFP uz = _UnpackDouble(z);

    if (uy.type == MM_FP_NAN || uz.type == MM_FP_NAN)
    {
        return _HandleNaN2(y, uy, z, uz, exc);
    }
    if (uy.type == MM_FP_INF || uz.type == MM_FP_ZRO)
    {
        *exc |= MM_EXC_I;
        return kStdNaN;
    }
    if (uy.type == MM_FP_ZRO || uz.type == MM_FP_INF)
    {
        return y;
    }

    if (uy.exp < uz.exp - 1)
    {
        return y;
    }

    uint64_t rem = uy.frac55 >> 2;
    uint64_t zm = uz.frac55 >> 2;
    int32_t ye = uy.exp;
    int32_t ze = uz.exp;
    int32_t ys = uy.sign;

    while (ye > ze)
    {
        if (rem >= zm) rem -= zm;
        rem <<= 1;
        --ye;
    }

    bool qOdd = false;
    if (rem >= zm)
    {
        rem -= zm;
        qOdd = true;
    }

    if (rem == 0)
    {
        return (uint64_t)ys << 63;
    }

    uint64_t twice = rem << 1;
    if (twice > zm || (twice == zm && qOdd))
    {
        rem = zm - rem;
        ys ^= 1;
    }

    return _PackDouble(rem << 2, ze, ys, MM_ROUND_NEAR, exc);
}

uint64_t MMArith::FInt(uint64_t z, int32_t roundMode, uint32_t* outExc)
{
    uint32_t localExc = 0;
    uint32_t* exc = outExc ? outExc : &localExc;
    UnpackedFP uz = _UnpackDouble(z);

    if (uz.type == MM_FP_NAN)
    {
        if (_IsSNaN(z)) *exc |= MM_EXC_I;
        return z | kQuietBit;
    }
    if (uz.type == MM_FP_ZRO || uz.type == MM_FP_INF)
    {
        return z;
    }

    // Already an integer if unbiased exp >= 52 (biased exp >= 1075)
    if (uz.exp >= 1075)
    {
        return z;
    }

    // Unbiased exp = uz.exp - 1023.
    // Value is (-1)^s * m * 2^(uz.exp - 1075) where m = uz.frac55 >> 2 (53-bit).
    int32_t fracBits = 1075 - uz.exp;  // >= 1
    uint64_t m = uz.frac55 >> 2;
    uint64_t intPart = 0;
    bool hasHalf = false;
    bool hasBelowHalf = false;

    if (fracBits >= 54)
    {
        // |z| < 0.5
        intPart = 0;
        hasHalf = false;
        hasBelowHalf = true;
    }
    else if (fracBits == 53)
    {
        // 0.5 <= |z| < 1.0
        intPart = 0;
        hasHalf = true;
        hasBelowHalf = ((m & ((1ULL << 52) - 1ULL)) != 0);
    }
    else
    {
        intPart = m >> fracBits;
        uint64_t halfBit = 1ULL << (fracBits - 1);
        hasHalf = ((m & halfBit) != 0);
        hasBelowHalf = ((m & (halfBit - 1ULL)) != 0);
    }

    bool inexact = hasHalf || hasBelowHalf;
    if (inexact) *exc |= MM_EXC_X;

    bool roundUp = false;
    if (roundMode == MM_ROUND_NEAR)
    {
        roundUp = hasHalf && (hasBelowHalf || ((intPart & 1ULL) != 0));
    }
    else if (roundMode == MM_ROUND_UP)
    {
        roundUp = (uz.sign == 0) && inexact;
    }
    else if (roundMode == MM_ROUND_DOWN)
    {
        roundUp = (uz.sign != 0) && inexact;
    }

    if (roundUp) ++intPart;

    if (intPart == 0)
    {
        return (uint64_t)uz.sign << 63;
    }
    // Pack exact integer intPart (<= 2^52) with sign uz.sign
    return _PackDouble(intPart, 1077, uz.sign, MM_ROUND_NEAR, exc);
}

int64_t MMArith::FCmp(uint64_t y, uint64_t z, uint32_t* outExc)
{
    UnpackedFP uy = _UnpackDouble(y);
    UnpackedFP uz = _UnpackDouble(z);
    if (uy.type == MM_FP_NAN || uz.type == MM_FP_NAN)
    {
        if (outExc && (_IsSNaN(y) || _IsSNaN(z))) *outExc |= MM_EXC_I;
        return 0;
    }
    if (uy.type == MM_FP_ZRO && uz.type == MM_FP_ZRO) return 0;
    if (uy.sign != uz.sign) return (uy.sign != 0) ? -1 : 1;
    if (y == z) return 0;
    bool yMagGreater = (y & kAbsMask) > (z & kAbsMask);
    if (uy.sign == 0) return yMagGreater ? 1 : -1;
    return yMagGreater ? -1 : 1;
}

int64_t MMArith::FEql(uint64_t y, uint64_t z, uint32_t* outExc)
{
    UnpackedFP uy = _UnpackDouble(y);
    UnpackedFP uz = _UnpackDouble(z);
    if (uy.type == MM_FP_NAN || uz.type == MM_FP_NAN)
    {
        if (outExc && (_IsSNaN(y) || _IsSNaN(z))) *outExc |= MM_EXC_I;
        return 0;
    }
    if (uy.type == MM_FP_ZRO && uz.type == MM_FP_ZRO) return 1;
    return (y == z) ? 1 : 0;
}

int64_t MMArith::FUn(uint64_t y, uint64_t z, uint32_t* outExc)
{
    UnpackedFP uy = _UnpackDouble(y);
    UnpackedFP uz = _UnpackDouble(z);
    if (uy.type == MM_FP_NAN || uz.type == MM_FP_NAN)
    {
        if (outExc && (_IsSNaN(y) || _IsSNaN(z))) *outExc |= MM_EXC_I;
        return 1;
    }
    return 0;
}

int64_t MMArith::FCmpE(uint64_t y, uint64_t z, uint64_t eps, uint32_t* outExc)
{
    int64_t r = _FEpsComp(y, z, eps, true, outExc);
    return (r == -2) ? 0 : r;
}

int64_t MMArith::FEqlE(uint64_t y, uint64_t z, uint64_t eps, uint32_t* outExc)
{
    int64_t r = _FEpsComp(y, z, eps, false, outExc);
    return (r == -2) ? 0 : r;
}

int64_t MMArith::FUnE(uint64_t y, uint64_t z, uint64_t eps)
{
    UnpackedFP uy = _UnpackDouble(y);
    UnpackedFP uz = _UnpackDouble(z);
    UnpackedFP ue = _UnpackDouble(eps);
    if (uy.type == MM_FP_NAN || uz.type == MM_FP_NAN || ue.type == MM_FP_NAN || (eps & kSignBit) != 0)
    {
        return 1;
    }
    return 0;
}

uint64_t MMArith::Fix(uint64_t z, int32_t roundMode, bool isUnsigned, uint32_t* outExc)
{
    uint32_t localExc = 0;
    uint32_t* exc = outExc ? outExc : &localExc;
    UnpackedFP uz = _UnpackDouble(z);

    if (uz.type == MM_FP_NAN)
    {
        *exc |= MM_EXC_I;
        return z | kQuietBit;
    }
    if (uz.type == MM_FP_INF)
    {
        *exc |= MM_EXC_W;
        return z;
    }
    if (uz.type == MM_FP_ZRO)
    {
        return 0ULL;
    }

    // First check exponent bounds before shifting.
    // Value is (-1)^s * m * 2^(uz.exp - 1075), where 2^52 <= m < 2^53.
    // Unbiased exp = uz.exp - 1023.
    int32_t unbExp = uz.exp - 1023;
    if (unbExp >= 64)
    {
        // Magnitude >= 2^64: overflows both FIX and FIXU!
        *exc |= MM_EXC_W;
        return z;
    }

    uint64_t m = uz.frac55 >> 2;
    uint64_t mag = 0;
    bool inexact = false;

    if (unbExp >= 52)
    {
        // Exact integer in [2^52, 2^64)
        mag = m << (unbExp - 52);
    }
    else
    {
        int32_t fracBits = 52 - unbExp;  // >= 1
        bool hasHalf = false;
        bool hasBelowHalf = false;
        if (fracBits >= 54)
        {
            mag = 0;
            hasHalf = false;
            hasBelowHalf = true;
        }
        else if (fracBits == 53)
        {
            mag = 0;
            hasHalf = true;
            hasBelowHalf = ((m & ((1ULL << 52) - 1ULL)) != 0);
        }
        else
        {
            mag = m >> fracBits;
            uint64_t halfBit = 1ULL << (fracBits - 1);
            hasHalf = ((m & halfBit) != 0);
            hasBelowHalf = ((m & (halfBit - 1ULL)) != 0);
        }

        inexact = hasHalf || hasBelowHalf;
        bool roundUp = false;
        if (roundMode == MM_ROUND_NEAR)
        {
            roundUp = hasHalf && (hasBelowHalf || ((mag & 1ULL) != 0));
        }
        else if (roundMode == MM_ROUND_UP)
        {
            roundUp = (uz.sign == 0) && inexact;
        }
        else if (roundMode == MM_ROUND_DOWN)
        {
            roundUp = (uz.sign != 0) && inexact;
        }
        if (roundUp) ++mag;
    }

    if (isUnsigned)
    {
        // Per TAOCP / mmix-arith.w fixit: FIXU accepts any |rounded| < 2^64 and negates mod 2^64 if sign == 1!
        // Note: if mag wrapped? Impossible since unbExp <= 63 and if unbExp >= 52 it's already exact so roundUp=false.
        if (inexact) *exc |= MM_EXC_X;
        return (uz.sign != 0) ? (0ULL - mag) : mag;
    }
    else
    {
        // Signed 64-bit: valid range is [-2^63, 2^63 - 1].
        if (uz.sign == 0)
        {
            if (mag >= kSignBit)
            {
                *exc |= MM_EXC_W;
                return z;
            }
            if (inexact) *exc |= MM_EXC_X;
            return mag;
        }
        else
        {
            if (mag > kSignBit)
            {
                *exc |= MM_EXC_W;
                return z;
            }
            if (inexact) *exc |= MM_EXC_X;
            return 0ULL - mag;
        }
    }
}

uint64_t MMArith::Flot(uint64_t z, int32_t roundMode, bool isUnsigned, bool isShort, uint32_t* outExc)
{
    uint32_t localExc = 0;
    uint32_t* exc = outExc ? outExc : &localExc;
    if (z == 0ULL)
    {
        return 0ULL;
    }
    int32_t sign = 0;
    uint64_t mag = z;
    if (!isUnsigned && (z & kSignBit) != 0)
    {
        sign = 1;
        mag = 0ULL - z;
    }

    if (!isShort)
    {
        // Value = mag * 2^0. In _PackDouble, value = frac * 2^(exp - 1077).
        // So pass exp = 1077 and shift mag down if mag >= 2^55!
        int32_t exp = 1077;
        uint64_t frac = mag;
        while (frac >= kBit55)
        {
            uint64_t lost = frac & 1ULL;
            frac = (frac >> 1) | lost;
            ++exp;
        }
        return _PackDouble(frac, exp, sign, roundMode, exc);
    }
    else
    {
        // Short float: round to 24-bit single-precision first, then widen to double!
        // In _PackShort, value = frac26 * 2^(exp - 152) (since 1.0 has exp=127, frac26=2^25 -> 2^25 * 2^(127-152) = 1.0).
        int32_t exp = 152;
        uint64_t frac = mag;
        while (frac >= (uint64_t)kSFBit26)
        {
            uint64_t lost = frac & 1ULL;
            frac = (frac >> 1) | lost;
            ++exp;
        }
        uint32_t sf = _PackShort((uint32_t)frac, exp, sign, roundMode, exc);
        return LoadSF(sf);
    }
}

uint64_t MMArith::LoadSF(uint32_t sf)
{
    uint64_t signBit = ((uint64_t)(sf >> 31)) << 63;
    uint32_t exp = (sf >> 23) & 0xFFU;
    uint32_t frac = sf & kSFFracMask;

    if (exp == 0xFFU)
    {
        if (frac == 0)
        {
            return signBit | kPosInf;
        }
        // NaN: shift 23-bit payload left 29 bits into 52-bit double payload
        return signBit | kExpMask | ((uint64_t)frac << 29);
    }
    if (exp == 0)
    {
        if (frac == 0)
        {
            return signBit;
        }
        // Subnormal single -> normal double!
        int32_t dExp = 1023 - 126;
        while ((frac & 0x00800000U) == 0)
        {
            frac <<= 1;
            --dExp;
        }
        return signBit | ((uint64_t)dExp << 52) | (((uint64_t)(frac & kSFFracMask)) << 29);
    }
    uint64_t dExp = (uint64_t)exp + (1023ULL - 127ULL);
    return signBit | (dExp << 52) | ((uint64_t)frac << 29);
}

uint32_t MMArith::StoreSF(uint64_t x, int32_t roundMode, uint32_t* outExc)
{
    uint32_t localExc = 0;
    uint32_t* exc = outExc ? outExc : &localExc;
    UnpackedFP ux = _UnpackDouble(x);
    uint32_t signBit = (uint32_t)ux.sign << 31;

    if (ux.type == MM_FP_NAN)
    {
        if (_IsSNaN(x)) *exc |= MM_EXC_I;
        uint32_t payload = (uint32_t)(ux.frac55 >> 29) | kSFQuietBit;
        return signBit | kSFPosInf | (payload & kSFFracMask);
    }
    if (ux.type == MM_FP_INF)
    {
        return signBit | kSFPosInf;
    }
    if (ux.type == MM_FP_ZRO)
    {
        return signBit;
    }

    // ux.frac55 has bit 54 set. We want 26-bit frac26 (bit 25 set, bits 24..2 = 23 frac bits, bit 1 = round, bit 0 = sticky).
    // Shift ux.frac55 right by 29 bits, collapsing bits 28..0 into sticky bit 0!
    uint64_t sticky = (ux.frac55 & ((1ULL << 29) - 1ULL)) ? 1ULL : 0ULL;
    uint32_t frac26 = (uint32_t)((ux.frac55 >> 29) | sticky);
    int32_t sfExp = ux.exp - 1023 + 127;
    return _PackShort(frac26, sfExp, ux.sign, roundMode, exc);
}

double MMArith::BitsToDouble(uint64_t bits)
{
    double d = 0.0;
    std::memcpy(&d, &bits, sizeof(d));
    return d;
}

uint64_t MMArith::DoubleToBits(double val)
{
    uint64_t u = 0;
    std::memcpy(&u, &val, sizeof(u));
    return u;
}
