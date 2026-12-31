#pragma once
#include "MMTypes.h"
//
//  MMArith.h - Pure-integer, bit-exact TAOCP MMIX 64/128-bit & IEEE-754 arithmetic.
//
//  Follows Donald E. Knuth's TAOCP Volume 1 Fascicle 1 & mmix-arith.w:
//    - Zero dependency on host FPU rounding, <fenv.h>, or <cmath>
//    - Exact 128-bit unsigned multiply/divide (MULU, DIVU)
//    - Exact signed floor division (DIV) and signed overflow detection (ADD/SUB/MUL/SL)
//    - Exact 8x8 bit-matrix multiplication (MOR/MXOR), saturating diffs (B/W/T/ODIF), SADD
//    - Bit-exact IEEE-754 double/single arithmetic with all 4 rounding modes,
//      subnormals, exact DVWIOUZX exception flags, NaN propagation, FREM, FSQRT,
//      FINT, FIX/FIXU, FLOT/FLOTU/SFLOT/SFLOTU, LDSF/STSF, and rE epsilon comparisons.
//

// Arithmetic exception flags (bits 0..7 of special register rA; enables are bits 8..15).
enum MMExcBit : uint32_t
{
    MM_EXC_NONE = 0x00U,
    MM_EXC_X = 0x01U,  // Floating inexact
    MM_EXC_Z = 0x02U,  // Floating division by zero
    MM_EXC_U = 0x04U,  // Floating underflow
    MM_EXC_O = 0x08U,  // Floating overflow
    MM_EXC_I = 0x10U,  // Floating invalid operation
    MM_EXC_W = 0x20U,  // Float-to-fix overflow
    MM_EXC_V = 0x40U,  // Integer overflow
    MM_EXC_D = 0x80U   // Integer divide check
};

// Rounding mode encoding used in the Y field of MMIX float instructions.
enum MMRoundMode : int32_t
{
    MM_ROUND_CURRENT = 0,  // Use rA bits 17..16 (0=NEAR, 1=OFF, 2=UP, 3=DOWN)
    MM_ROUND_OFF = 1,      // Toward zero
    MM_ROUND_UP = 2,       // Toward +infinity
    MM_ROUND_DOWN = 3,     // Toward -infinity
    MM_ROUND_NEAR = 4      // To nearest, ties to even
};

// IEEE-754 value classification.
enum MMFloatType : int32_t
{
    MM_FP_ZRO = 0,
    MM_FP_NUM = 1,
    MM_FP_INF = 2,
    MM_FP_NAN = 3
};

class MMArith
{
public:
    // Resolve effective rounding mode (1..4) from instruction Y field and rA.
    // Returns 0 if yMode > 4 (illegal rounding mode).
    static int32_t ResolveRoundMode(int32_t yMode, uint64_t rA);

    // ---- Integer 64-bit / 128-bit arithmetic ----
    static int64_t AddSigned(int64_t y, int64_t z, uint32_t* outExc);
    static int64_t SubSigned(int64_t y, int64_t z, uint32_t* outExc);
    static int64_t MulSigned(int64_t y, int64_t z, uint32_t* outExc);
    static uint64_t MulU128(uint64_t a, uint64_t b, uint64_t* outHi);
    static uint64_t DivU128(uint64_t hi, uint64_t lo, uint64_t d, uint64_t* outRem);
    static int64_t DivSignedFloor(int64_t y, int64_t z, int64_t* outRem, uint32_t* outExc);

    static int64_t ShiftLeftSigned(int64_t y, uint64_t z, uint32_t* outExc);
    static uint64_t ShiftLeftUnsigned(uint64_t y, uint64_t z);
    static int64_t ShiftRightSigned(int64_t y, uint64_t z);
    static uint64_t ShiftRightUnsigned(uint64_t y, uint64_t z);

    // ---- Bytewise / Bitwise / Bit-matrix operations ----
    static uint64_t ByteDiff(uint64_t y, uint64_t z);
    static uint64_t WydeDiff(uint64_t y, uint64_t z);
    static uint64_t TetraDiff(uint64_t y, uint64_t z);
    static uint64_t OctaDiff(uint64_t y, uint64_t z);
    static uint64_t SidewaysAdd(uint64_t y, uint64_t z);             // popcount(y & ~z)
    static uint64_t BoolMult(uint64_t y, uint64_t z, bool useXor);  // MOR / MXOR

    // ---- Bit-exact IEEE-754 double & short-float operations ----
    static uint64_t FAdd(uint64_t y, uint64_t z, int32_t roundMode, uint32_t* outExc);
    static uint64_t FSub(uint64_t y, uint64_t z, int32_t roundMode, uint32_t* outExc);
    static uint64_t FMul(uint64_t y, uint64_t z, int32_t roundMode, uint32_t* outExc);
    static uint64_t FDiv(uint64_t y, uint64_t z, int32_t roundMode, uint32_t* outExc);
    static uint64_t FSqrt(uint64_t z, int32_t roundMode, uint32_t* outExc);
    static uint64_t FRem(uint64_t y, uint64_t z, uint32_t* outExc);
    static uint64_t FInt(uint64_t z, int32_t roundMode, uint32_t* outExc);

    static int64_t FCmp(uint64_t y, uint64_t z, uint32_t* outExc);
    static int64_t FEql(uint64_t y, uint64_t z, uint32_t* outExc);
    static int64_t FUn(uint64_t y, uint64_t z, uint32_t* outExc);

    static int64_t FCmpE(uint64_t y, uint64_t z, uint64_t eps, uint32_t* outExc);
    static int64_t FEqlE(uint64_t y, uint64_t z, uint64_t eps, uint32_t* outExc);
    static int64_t FUnE(uint64_t y, uint64_t z, uint64_t eps);

    static uint64_t Fix(uint64_t z, int32_t roundMode, bool isUnsigned, uint32_t* outExc);
    static uint64_t Flot(uint64_t z, int32_t roundMode, bool isUnsigned, bool isShort, uint32_t* outExc);

    static uint64_t LoadSF(uint32_t sf);
    static uint32_t StoreSF(uint64_t x, int32_t roundMode, uint32_t* outExc);

    // Helper for UI display: unpack 64-bit IEEE double bits to host double safely.
    static double BitsToDouble(uint64_t bits);
    static uint64_t DoubleToBits(double val);
};
