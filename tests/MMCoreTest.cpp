//
//  MMCoreTest.cpp - Comprehensive TAOCP MMIX Virtual Machine & MMIXAL Assembler unit tests.
//

#include "core/MMTypes.h"
#include "core/MMArith.h"
#include "core/MMAssembler.h"
#include "core/MMMachine.h"
#include "core/MMMemory.h"
#include "core/MMObject.h"
#include "core/MMOpcodes.h"
#include "core/MMStore.h"

namespace
{

static int32_t g_pass = 0;
static int32_t g_fail = 0;

static void _Check(bool cond, const char* name, int32_t line)
{
    if (cond)
    {
        ++g_pass;
    }
    else
    {
        ++g_fail;
        std::printf("[FAIL] line %d: %s\n", line, name);
    }
}

#define CHECK(expr) _Check((expr), #expr, __LINE__)

static bool _RunAsm(const char* code, MMMachine& vm, uint64_t maxSteps = 500000ULL, const char* stdinTxt = nullptr,
                     const char* argsTxt = nullptr)
{
    MMAsmResult res;
    if (!MMAssembler::Assemble(code, res))
    {
        for (int32_t i = 0; i < res.ErrorCount(); ++i)
        {
            std::printf("  asm err line %d: %s\n", res.ErrorAt(i)->line, res.ErrorAt(i)->message.GetStr());
        }
        return false;
    }
    if (!res.LoadInto(vm, false)) return false;
    if (stdinTxt) vm.SetStdIn(stdinTxt);
    if (argsTxt && argsTxt[0] != 0) vm.InitCommandLineArgs(argsTxt);
    vm.Run(maxSteps, nullptr);
    return (vm.GetState() == MM_STATE_HALTED);
}

static void TestIntArith()
{
    MMMachine vm;
    const char* src =
        "        LOC     #100\n"
        "Main    SET     $0,7\n"
        "        NEG     $1,0,$0         % -7\n"
        "        SET     $2,3\n"
        "        NEG     $3,0,$2         % -3\n"
        "        DIV     $4,$1,$2        % floor(-7 / 3) = -3, rR = +2\n"
        "        GET     $5,rR\n"
        "        DIV     $6,$0,$3        % floor(7 / -3) = -3, rR = -2\n"
        "        GET     $7,rR\n"
        "        DIV     $8,$1,$3        % floor(-7 / -3) = +2, rR = -1\n"
        "        GET     $9,rR\n"
        "        % 128-bit MULU & DIVU\n"
        "        SETH    $10,#8000\n"
        "        MULU    $11,$10,$10     % (2^63)*(2^63) = 2^126 -> rH=#4000000000000000, lo=0\n"
        "        GET     $12,rH\n"
        "        PUT     rD,1            % (1*2^64 + 10) / 3 = #5555555555555558, rem=2\n"
        "        SET     $13,10\n"
        "        DIVU    $14,$13,3\n"
        "        GET     $15,rR\n"
        "        % 2ADDU/4ADDU/8ADDU/16ADDU\n"
        "        2ADDU   $16,$0,$2       % 2*7 + 3 = 17\n"
        "        4ADDU   $17,$0,$2       % 4*7 + 3 = 31\n"
        "        8ADDU   $18,$0,$2       % 8*7 + 3 = 59\n"
        "        16ADDU  $19,$0,$2       % 16*7 + 3 = 115\n"
        "        % Signed ADD overflow sets V_BIT (#40)\n"
        "        SETH    $20,#7fff\n"
        "        ORMH    $20,#ffff\n"
        "        ORML    $20,#ffff\n"
        "        ORL     $20,#ffff       % INT64_MAX\n"
        "        ADD     $21,$20,1       % wraps to INT64_MIN, sets V\n"
        "        % DIV by zero sets D_BIT (#80)\n"
        "        DIV     $22,$0,0        % $22=0, rR=7, sets D\n"
        "        GET     $23,rR\n"
        "        % Signed shift left overflow & arithmetic right shift\n"
        "        SL      $24,$20,1       % overflows V\n"
        "        SR      $25,$1,1        % -7 >> 1 = -4\n"
        "        SRU     $26,$1,60       % #f\n"
        "        TRAP    0,Halt,0\n";

    CHECK(_RunAsm(src, vm));
    CHECK((int64_t)vm.ReadReg(4) == -3);
    CHECK((int64_t)vm.ReadReg(5) == 2);
    CHECK((int64_t)vm.ReadReg(6) == -3);
    CHECK((int64_t)vm.ReadReg(7) == -2);
    CHECK((int64_t)vm.ReadReg(8) == 2);
    CHECK((int64_t)vm.ReadReg(9) == -1);
    CHECK(vm.ReadReg(11) == 0ULL);
    CHECK(vm.ReadReg(12) == 0x4000000000000000ULL);
    CHECK(vm.ReadReg(14) == 0x5555555555555558ULL);
    CHECK(vm.ReadReg(15) == 2ULL);
    CHECK(vm.ReadReg(16) == 17ULL);
    CHECK(vm.ReadReg(17) == 31ULL);
    CHECK(vm.ReadReg(18) == 59ULL);
    CHECK(vm.ReadReg(19) == 115ULL);
    CHECK(vm.ReadReg(21) == 0x8000000000000000ULL);
    CHECK(vm.ReadReg(22) == 0ULL);
    CHECK(vm.ReadReg(23) == 7ULL);
    CHECK((int64_t)vm.ReadReg(25) == -4);
    CHECK(vm.ReadReg(26) == 0xFULL);
    CHECK((vm.GetSpecial(MM_rA) & (MM_EXC_V | MM_EXC_D)) == (MM_EXC_V | MM_EXC_D));

    // Direct test of DIVU overflow rule (rD >= Z -> $X = rD, rR = $Y, no exception)
    uint64_t rem = 0;
    CHECK(MMArith::DivU128(5, 99, 5, &rem) == 5 && rem == 99);
    CHECK(MMArith::DivU128(0, 99, 0, &rem) == 0 && rem == 99);

    // MIN_INT64 / -1 sets V_BIT, returns MIN_INT64, rem = 0
    uint32_t exc = 0;
    int64_t srem = 99;
    int64_t q = MMArith::DivSignedFloor((int64_t)0x8000000000000000ULL, -1, &srem, &exc);
    CHECK((uint64_t)q == 0x8000000000000000ULL && srem == 0 && (exc & MM_EXC_V) != 0);
}

static void TestFloatIEEE()
{
    uint32_t exc = 0;
    uint64_t one = 0x3FF0000000000000ULL;    // 1.0
    uint64_t two = 0x4000000000000000ULL;    // 2.0
    uint64_t three = 0x4008000000000000ULL;  // 3.0
    uint64_t five = 0x4014000000000000ULL;   // 5.0

    // Exact FSQRT(2.0) = #3ff6a09e667f3bcd
    exc = 0;
    uint64_t sq2 = MMArith::FSqrt(two, MM_ROUND_NEAR, &exc);
    CHECK(sq2 == 0x3FF6A09E667F3BCDULL);
    CHECK((exc & MM_EXC_X) != 0);

    // Exact FSQRT(4.0) = 2.0, inexact == 0
    exc = 0;
    uint64_t sq4 = MMArith::FSqrt(0x4010000000000000ULL, MM_ROUND_NEAR, &exc);
    CHECK(sq4 == two && exc == 0);

    // Critical 3-guard-bit subtraction: 1.0 - 3 * 2^-55 (strictly < midpoint 1.0 - 2^-54)
    // Must round DOWN to 1.0 - 2^-53 (#3fefffffffffffff) in ROUND_NEAR!
    uint64_t threeOver2_55 = 0x3C98000000000000ULL;  // 1.5 * 2^-54 = 3 * 2^-55
    exc = 0;
    uint64_t subNear = MMArith::FSub(one, threeOver2_55, MM_ROUND_NEAR, &exc);
    CHECK(subNear == 0x3FEFFFFFFFFFFFFFULL);
    CHECK((exc & MM_EXC_X) != 0);

    // Exact midpoint: 1.0 - 2^-54 -> ties to even -> 1.0 (#3ff0000000000000)
    uint64_t halfUlp = 0x3C90000000000000ULL;  // 2^-54
    exc = 0;
    CHECK(MMArith::FSub(one, halfUlp, MM_ROUND_NEAR, &exc) == one);
    CHECK(MMArith::FSub(one, halfUlp, MM_ROUND_OFF, &exc) == 0x3FEFFFFFFFFFFFFFULL);
    CHECK(MMArith::FSub(one, halfUlp, MM_ROUND_DOWN, &exc) == 0x3FEFFFFFFFFFFFFFULL);
    CHECK(MMArith::FSub(one, halfUlp, MM_ROUND_UP, &exc) == one);

    // FDIV 1.0 / 3.0 in all 4 rounding modes
    exc = 0;
    uint64_t thirdNear = MMArith::FDiv(one, three, MM_ROUND_NEAR, &exc);
    uint64_t thirdUp = MMArith::FDiv(one, three, MM_ROUND_UP, &exc);
    CHECK(thirdNear == 0x3FD5555555555555ULL);
    CHECK(thirdUp == 0x3FD5555555555556ULL);

    // FREM IEEE ties-to-even
    exc = 0;
    CHECK(MMArith::FRem(five, two, &exc) == one && exc == 0);                             // 5 rem 2 = +1 (q=2 even)
    CHECK(MMArith::FRem(three, two, &exc) == (one | 0x8000000000000000ULL) && exc == 0);  // 3 rem 2 = -1 (q=2 even)

    // FINT rounding modes on 2.5 (#4004000000000000)
    uint64_t twoHalf = 0x4004000000000000ULL;
    CHECK(MMArith::FInt(twoHalf, MM_ROUND_NEAR, &exc) == two);  // ties to even -> 2.0
    CHECK(MMArith::FInt(twoHalf, MM_ROUND_UP, &exc) == three);  // -> 3.0
    CHECK(MMArith::FInt(twoHalf, MM_ROUND_DOWN, &exc) == two);  // -> 2.0

    // FIX / FIXU & overflow W_BIT
    exc = 0;
    CHECK(MMArith::Fix(0xC004000000000000ULL, MM_ROUND_OFF, false, &exc) == (uint64_t)(int64_t)(-2));
    exc = 0;
    CHECK(MMArith::Fix(0xC000000000000000ULL, MM_ROUND_NEAR, true, &exc) ==
          (uint64_t)(int64_t)(-2));  // FIXU(-2.0) = -2 mod 2^64
    exc = 0;
    MMArith::Fix(0x43E0000000000000ULL, MM_ROUND_NEAR, false, &exc);  // +2^63 overflows signed 64-bit
    CHECK((exc & MM_EXC_W) != 0);

    // LDSF / STSF roundtrip (including subnormal single)
    uint32_t sfSub = 0x00000001U;  // 2^-149
    uint64_t dSub = MMArith::LoadSF(sfSub);
    exc = 0;
    CHECK(MMArith::StoreSF(dSub, MM_ROUND_NEAR, &exc) == sfSub && exc == 0);

    // TAOCP FCMPE / FEQLE / FUNE with epsilon rE
    uint64_t epsHalf = 0x3FE0000000000000ULL;  // 0.5
    exc = 0;
    CHECK(MMArith::FCmpE(0ULL, one, epsHalf, &exc) == 0);        // 0 in N_0.5(1.0) -> compatible (~)
    CHECK(MMArith::FEqlE(0ULL, one, epsHalf, &exc) == 0);        // 1.0 not in N_0.5(0) -> NOT approx equal
    CHECK(MMArith::FUnE(one, two, 0xBFF0000000000000ULL) == 1);  // negative rE -> unordered!
}

static void TestBitMatrix()
{
    uint64_t matA = 0x0123456789ABCDEFULL;
    uint64_t revM = 0x0102040810204080ULL;
    uint64_t idM = 0x8040201008040201ULL;
    CHECK(MMArith::BoolMult(idM, matA, false) == matA);
    CHECK(MMArith::BoolMult(idM, matA, true) == matA);
    CHECK(MMArith::BoolMult(revM, matA, false) == 0x80C4A2E691D5B3F7ULL);
    // Double reversal == original
    CHECK(MMArith::BoolMult(revM, MMArith::BoolMult(revM, matA, false), false) == matA);
    // GF(2) cancellation: all-1s rows XOR'd twice -> 0
    CHECK(MMArith::BoolMult(0x0303000000000000ULL, 0x000000000000FFFFULL, true) == 0ULL);
    CHECK(MMArith::SidewaysAdd(matA, 0ULL) == 32ULL);
    CHECK(MMArith::ByteDiff(0x1020304050607080ULL, 0x0525104060208010ULL) == 0x0B00200000400070ULL);
    CHECK(MMArith::WydeDiff(0x0010002000300040ULL, 0x0005003000300010ULL) == 0x000B000000000030ULL);
    CHECK(MMArith::TetraDiff(0x0000001000000005ULL, 0x0000000500000010ULL) == 0x0000000B00000000ULL);
    CHECK(MMArith::OctaDiff(100ULL, 30ULL) == 70ULL && MMArith::OctaDiff(30ULL, 100ULL) == 0ULL);
}

static void TestMemoryAndLoads()
{
    MMMachine vm;
    const char* src =
        "        LOC     Data_Segment\n"
        "        GREG    @\n"
        "Slot    OCTA    #0123456789abcdef\n"
        "CasVar  OCTA    42\n"
        "StoreV  OCTA    0\n"
        "        LOC     #100\n"
        "Main    LDB     $0,Slot+7       % #ef signed = -17\n"
        "        LDBU    $1,Slot+7       % #ef unsigned = 239\n"
        "        LDW     $2,Slot+6       % #cdef signed\n"
        "        LDWU    $3,Slot+7       % unaligned +7 masks to +6 -> #cdef\n"
        "        LDT     $4,Slot+4       % #89abcdef signed\n"
        "        LDTU    $5,Slot+5       % unaligned +5 masks to +4 -> #89abcdef\n"
        "        LDHT    $6,Slot         % #0123456700000000\n"
        "        STCO    77,StoreV       % store constant 77 as octa\n"
        "        LDO     $7,StoreV\n"
        "        % CSWAP mismatch then match\n"
        "        PUT     rP,10\n"
        "        SET     $8,99\n"
        "        CSWAP   $8,CasVar       % mismatch: $8=0, rP=42\n"
        "        GET     $9,rP\n"
        "        SET     $10,99\n"
        "        CSWAP   $10,CasVar      % match: CasVar=99, $10=1\n"
        "        LDO     $11,CasVar\n"
        "        % Signed STB overflow check\n"
        "        SET     $12,300\n"
        "        STB     $12,StoreV      % 300 > 127 -> V_BIT\n"
        "        TRAP    0,Halt,0\n";

    CHECK(_RunAsm(src, vm));
    CHECK((int64_t)vm.ReadReg(0) == -17);
    CHECK(vm.ReadReg(1) == 0xEFULL);
    CHECK((int64_t)vm.ReadReg(2) == (int64_t)(int16_t)0xCDEFU);
    CHECK(vm.ReadReg(3) == 0xCDEFULL);
    CHECK((int64_t)vm.ReadReg(4) == (int64_t)(int32_t)0x89ABCDEFU);
    CHECK(vm.ReadReg(5) == 0x89ABCDEFULL);
    CHECK(vm.ReadReg(6) == 0x0123456700000000ULL);
    CHECK(vm.ReadReg(7) == 77ULL);
    CHECK(vm.ReadReg(8) == 0ULL);
    CHECK(vm.ReadReg(9) == 42ULL);
    CHECK(vm.ReadReg(10) == 1ULL);
    CHECK(vm.ReadReg(11) == 99ULL);
    CHECK((vm.GetSpecial(MM_rA) & MM_EXC_V) != 0);

    // Sparse page cap DoS protection
    MMMemory mem;
    mem.SetMaxPages(16);
    bool allOk = true;
    for (uint64_t i = 0; i < 32; ++i)
    {
        if (!mem.WriteByte(i * 4096ULL, 0xAA))
        {
            allOk = false;
            break;
        }
    }
    CHECK(!allOk && mem.HadOverflow() && mem.GetPageCount() == 16);
}

static void TestRegisterStackDeepAndSave()
{
    // 1. Deep recursion (320 frames) forcing ring-buffer spill to Stack_Segment memory (rS > Stack_Segment)
    //    and complete unwind via POP! Computes Sum(1..320) = 51360.
    MMMachine vm;
    const char* deepSrc =
        "        LOC     #100\n"
        "Main    SET     $0,12345        % caller local sentinel\n"
        "        SET     $2,320          % arg n = 320 (> 256 ring size!)\n"
        "        PUSHJ   $1,SumRec       % $1 <- SumRec(320)\n"
        "        TRAP    0,Halt,0\n"
        "SumRec  BZ      $0,1F           % if n == 0 return 0\n"
        "        GET     $1,rJ\n"
        "        SUBU    $3,$0,1\n"
        "        PUSHJ   $2,SumRec\n"
        "        ADDU    $0,$0,$2\n"
        "        PUT     rJ,$1\n"
        "1H      POP     1,0\n";

    CHECK(_RunAsm(deepSrc, vm, 500000ULL));
    CHECK(vm.ReadReg(0) == 12345ULL);  // caller local intact after 320 spills & reloads!
    CHECK(vm.ReadReg(1) == 51360ULL);  // 320 * 321 / 2 == 51360!
    CHECK(vm.GetSpecial(MM_rO) == MM_STACK_SEGMENT);
    CHECK(vm.GetSpecial(MM_rS) == MM_STACK_SEGMENT);

    // 2. SAVE / UNSAVE full context roundtrip (locals + globals + specials rM/rE/rA/rJ)
    MMMachine vm2;
    const char* saveSrc =
        "        LOC     #100\n"
        "gCtx    GREG    0\n"
        "gVal    GREG    #1122334455667788\n"
        "Main    SET     $0,111\n"
        "        SET     $1,222\n"
        "        SET     $2,333\n"
        "        SET     $3,#CAFE\n"
        "        PUT     rM,$3\n"
        "        SETML   $4,#0002\n"
        "        ORL     $4,#0003\n"
        "        PUT     rA,$4           % ROUND_UP + U/X flags\n"
        "        SAVE    gCtx,0          % save full context -> gCtx\n"
        "        % Clobber locals, globals, specials!\n"
        "        SET     $0,999\n"
        "        SET     $1,888\n"
        "        SET     gVal,0\n"
        "        PUT     rM,0\n"
        "        PUT     rA,0\n"
        "        UNSAVE  gCtx            % restore exact saved context!\n"
        "        GET     $10,rM\n"
        "        GET     $11,rA\n"
        "        SET     $12,gVal\n"
        "        TRAP    0,Halt,0\n";

    CHECK(_RunAsm(saveSrc, vm2));
    CHECK(vm2.ReadReg(0) == 111ULL);
    CHECK(vm2.ReadReg(1) == 222ULL);
    CHECK(vm2.ReadReg(2) == 333ULL);
    CHECK(vm2.ReadReg(10) == 0xCAFEULL);
    CHECK(vm2.ReadReg(11) == 0x20003ULL);
    CHECK(vm2.ReadReg(12) == 0x1122334455667788ULL);

    // 3. Multi-value return POP 2,0
    MMMachine vm3;
    const char* pop2Src =
        "        LOC     #100\n"
        "Main    SET     $0,777\n"
        "        PUSHJ   $1,Pair         % $1 <- second return ($1 of callee), $2 <- first ($0 of callee)\n"
        "        TRAP    0,Halt,0\n"
        "Pair    SET     $0,100\n"
        "        SET     $1,200\n"
        "        POP     2,0\n";

    CHECK(_RunAsm(pop2Src, vm3));
    CHECK(vm3.ReadReg(0) == 777ULL);
    CHECK(vm3.ReadReg(1) == 200ULL);
    CHECK(vm3.ReadReg(2) == 100ULL);
}

static void TestTripAndResume()
{
    // Enable integer overflow trip (V enable = #4000) -> V_Handler (#20) uses RESUME 0 ropcode 2 to substitute 999!
    MMMachine vm;
    const char* src =
        "        LOC     V_Handler       % #20\n"
        "        GET     $255,rX\n"
        "        ANDNH   $255,#ff00      % clear top byte\n"
        "        ORH     $255,#0200      % set ropcode = 2 (insert rZ into dest reg X)\n"
        "        PUT     rX,$255\n"
        "        SET     $255,999\n"
        "        PUT     rZ,$255\n"
        "        GET     $255,rB         % restore $255\n"
        "        RESUME  0\n"
        "\n"
        "        LOC     #100\n"
        "Main    SET     $0,#4000        % enable V trip\n"
        "        PUT     rA,$0\n"
        "        SETH    $1,#7fff\n"
        "        ORMH    $1,#ffff\n"
        "        ORML    $1,#ffff\n"
        "        ORL     $1,#ffff        % INT64_MAX\n"
        "        ADD     $2,$1,1         % triggers V_Handler -> substitutes $2 = 999!\n"
        "        ADDU    $3,$2,1         % 1000\n"
        "        TRAP    0,Halt,0\n";

    CHECK(_RunAsm(src, vm));
    CHECK(vm.ReadReg(2) == 999ULL);
    CHECK(vm.ReadReg(3) == 1000ULL);

    // Illegal PUT to read-only rC must fail cleanly
    MMMachine vmBad;
    const char* badPut =
        "        LOC     #100\n"
        "Main    PUT     rC,0\n"
        "        TRAP    0,Halt,0\n";
    CHECK(!_RunAsm(badPut, vmBad));
    CHECK(vmBad.GetState() == MM_STATE_ERROR);
}

static void TestTrapVfsIO()
{
    MMMachine vm;
    const char* src =
        "        LOC     Data_Segment\n"
        "        GREG    @\n"
        "FName   BYTE    \"taocp.txt\",0\n"
        "DataOut BYTE    \"MMIX-VFS-OK\",10,0\n"
        "ArgOpenW OCTA   FName,TextWrite\n"
        "ArgOpenR OCTA   FName,TextRead\n"
        "ReadBuf LOC     @+32\n"
        "ArgGets OCTA    ReadBuf,32\n"
        "\n"
        "        LOC     #100\n"
        "Main    LDA     $255,ArgOpenW\n"
        "        TRAP    0,Fopen,3\n"
        "        LDA     $255,DataOut\n"
        "        TRAP    0,Fputs,3\n"
        "        TRAP    0,Fclose,3\n"
        "        LDA     $255,ArgOpenR\n"
        "        TRAP    0,Fopen,3\n"
        "        LDA     $255,ArgGets\n"
        "        TRAP    0,Fgets,3\n"
        "        SET     $0,$255         % bytes read = 12\n"
        "        TRAP    0,Ftell,3\n"
        "        SET     $1,$255         % pos = 12\n"
        "        SET     $255,0\n"
        "        TRAP    0,Fseek,3       % rewind to 0\n"
        "        TRAP    0,Ftell,3\n"
        "        SET     $2,$255         % pos = 0\n"
        "        TRAP    0,Fclose,3\n"
        "        LDA     $255,ReadBuf\n"
        "        TRAP    0,Fputs,StdOut\n"
        "        SET     $255,0\n"
        "        TRAP    0,Halt,0\n";

    CHECK(_RunAsm(src, vm));
    CHECK(vm.ReadReg(0) == 12ULL);
    CHECK(vm.ReadReg(1) == 12ULL);
    CHECK(vm.ReadReg(2) == 0ULL);
    CHECK(vm.GetStdOut() == "MMIX-VFS-OK\n");
}

static void TestAssemblerErrorsAndPrefix()
{
    MMAsmResult res;
    // PREFIX scoping test
    const char* prefSrc =
        "        LOC     #100\n"
        "Main    JMP     Foo:Entry\n"
        "        PREFIX  Foo:\n"
        "Entry   SET     $1,55\n"
        "        JMP     :Done\n"
        "        PREFIX  :\n"
        "Done    TRAP    0,Halt,0\n";
    MMMachine vm;
    CHECK(_RunAsm(prefSrc, vm));
    CHECK(vm.ReadReg(1) == 55ULL);

    // Negative diagnostic tests
    CHECK(!MMAssembler::Assemble("        LOC #100\n        ADD $1,$2,UndefinedSym\n", res));
    CHECK(res.ErrorCount() >= 1 && res.ErrorAt(0)->line == 2);

    CHECK(!MMAssembler::Assemble("        LOC #100\n        BADOP $1,$2,$3\n", res));
    CHECK(res.ErrorCount() >= 1 && res.ErrorAt(0)->line == 2);

    CHECK(!MMAssembler::Assemble("        LOC #100\n        ADD $1,$2,300\n", res));
    CHECK(res.ErrorCount() >= 1 && res.ErrorAt(0)->line == 2);
}

static void TestAllPresetsAndDebugger()
{
    int32_t n = MMStore::GetPresetCount();
    CHECK(n == 256);

    const char* kSorted16 = "61 87 154 170 275 426 503 509 512 612 653 677 703 765 897 908";

    for (int32_t i = 0; i < n; ++i)
    {
        const MMPreset* p = MMStore::GetPreset(i);
        CHECK(p != nullptr);
        if (!p) continue;

        // 1. Assemble & execute directly from .mms source
        MMAsmResult asmRes;
        CHECK(MMAssembler::Assemble(p->code, asmRes));
        MMMachine vm;
        CHECK(asmRes.LoadInto(vm, false));
        if (p->defaultStdIn && p->defaultStdIn[0] != 0) vm.SetStdIn(p->defaultStdIn);
        if (p->defaultArgs && p->defaultArgs[0] != 0) vm.InitCommandLineArgs(p->defaultArgs);
        vm.Run(5000000ULL, nullptr);
        CHECK(vm.GetState() == MM_STATE_HALTED);
        CHECK(vm.GetExitCode() == 0);
        const MMString& out = vm.GetStdOut();
        MMString id(p->id);

        // 2. Round-trip every TAOCP program through Knuth .mmo binary format and verify bit-identical StdOut!
        MMBuffer mmoBuf;
        CHECK(MMObject::WriteMmo(asmRes, mmoBuf));
        CHECK(MMObject::IsMmoBinary(mmoBuf.GetBuf(), mmoBuf.GetSize()));
        MMAsmResult mmoLoaded;
        CHECK(MMObject::LoadMmo(mmoBuf.GetBuf(), mmoBuf.GetSize(), mmoLoaded));
        MMMachine mmoVm;
        CHECK(mmoLoaded.LoadInto(mmoVm, false));
        if (p->defaultStdIn && p->defaultStdIn[0] != 0) mmoVm.SetStdIn(p->defaultStdIn);
        if (p->defaultArgs && p->defaultArgs[0] != 0) mmoVm.InitCommandLineArgs(p->defaultArgs);
        mmoVm.Run(5000000ULL, nullptr);
        CHECK(mmoVm.GetState() == MM_STATE_HALTED && mmoVm.GetExitCode() == 0);
        CHECK(mmoVm.GetStdOut() == out);

        // 3. Verify difficulty metadata (empty for textbook examples 0..63, Knuth [rating] for exercises 64..255)
        if (i < 64)
        {
            CHECK(p->difficulty != nullptr && p->difficulty[0] == 0);
        }
        else
        {
            CHECK(p->difficulty != nullptr && p->difficulty[0] == '[');
        }

        // 4. Exact mathematical output assertions for all 256 TAOCP programs (64 examples + 192 exercises)
        if (i < 64)
        {
            if (id == "hello")
            {
                CHECK(out == "Hello, MMIX World! (TAOCP Vol.1 Fasc.1)\n");
            }
            else if (id == "max_m")
            {
                CHECK(out == "Max value = 7950, index = 9\n");
            }
            else if (id == "primes_p")
            {
                CHECK(out.Find("0002") >= 0 && out.Find("3571") >= 0);
            }
            else if (id == "saddle")
            {
                CHECK(out == "TAOCP 1.3.2' Saddle Point: row=1, col=2, val=7\n");
            }
            else if (id == "fib_stack")
            {
                CHECK(out.Find("DivMod(1234, 57) = q=21, r=37") >= 0);
                CHECK(out.Find("0 1 1 2 3 5 8 13 21 34 55 89 144 233 377 610") >= 0);
            }
            else if (id == "coroutines")
            {
                CHECK(out == "AAA BBB BBB CCC C.\n");
            }
            else if (id == "interpreter")
            {
                CHECK(out.Find("sum(1..10) = 55") >= 0 && out.Find("fact(6)    = 720") >= 0);
            }
            else if (id == "euclid_e")
            {
                CHECK(out.Find("gcd(544, 119)   = 17") >= 0);
                CHECK(out.Find("gcd(2166, 6099) = 57") >= 0);
                CHECK(out.Find("5*1769 + (-16)*551 = 29") >= 0);
            }
            else if (id == "perm_a")
            {
                CHECK(out.Find("= (adg)(ceb)\n") >= 0);
            }
            else if (id == "perm_ij")
            {
                CHECK(out.Find("1.3.3I inverse: 3 2 6 5 4 1\n") >= 0);
                CHECK(out.Find("1.3.3J inverse: 3 2 6 5 4 1\n") >= 0);
            }
            else if (id == "deque_stack")
            {
                CHECK(out.Find("10 20 30 40 50 60 70\n") >= 0);
                CHECK(out.Find("= 40\n") >= 0);
            }
            else if (id == "toposort_t")
            {
                CHECK(out.Find("1 9 3 2 7 4 5 8 6\n") >= 0);
            }
            else if (id == "poly_add")
            {
                CHECK(out.Find("= 1x^5 + 8x^3 + 1x^1 + 4x^0\n") >= 0);
            }
            else if (id == "sparse_mat")
            {
                CHECK(out.Find("0 2 8 0\n3 20 0 13\n0 0 20 0\n0 47 0 7\n") >= 0);
            }
            else if (id == "tree_inorder" || id == "threaded_tree")
            {
                CHECK(out.Find("D B A G E C H F J\n") >= 0);
            }
            else if (id == "tree_diff")
            {
                CHECK(out == "2.3.2D f(x)=3x^2+5x+7: f(4)=75, f'(4)=29; f(10)=357, f'(10)=65\n");
            }
            else if (id == "gc_mark")
            {
                CHECK(out == "2.3.5E Mark-Sweep GC (10 objs, w/ cycles): live=4, swept=6\n");
            }
            else if (id == "buddy_rs")
            {
                CHECK(out.Find("offsets: 0 32 16 64\n") >= 0);
                CHECK(out.Find("Avail[8]=0 (coalesced=256B)\n") >= 0);
            }
            else if (id == "prng_lcg")
            {
                CHECK(out.Find("#14057b7ef767814f") >= 0);
                CHECK(out.Find("#62354cda6226d1f3") >= 0);
                CHECK(out.Find("682617331 993712823 27002667 604121487") >= 0);
            }
            else if (id == "reservoir_r")
            {
                CHECK(out.Find("1 82 27 96 89\n") >= 0 && out.Find("sum=1000\n") >= 0);
            }
            else if (id == "shuffle_p")
            {
                CHECK(out == "3.4.2P Knuth Shuffle(seed=12345): 2 8 4 10 1 3 5 7 6 9\n");
            }
            else if (id == "ieee_float")
            {
                CHECK(out.Find("1414213562") >= 0 && out.Find("MATCH (1)") >= 0);
            }
            else if (id == "bignum_amd")
            {
                CHECK(out.Find("#123456789abcdef1fedcba98765432120123456789abcdf30000000000000004") >= 0);
                CHECK(out.Find("#123456789abcdef0fedcba98765432100123456789abcdefffffffffffffffff") >= 0);
                CHECK(out.Find("#0000000000000000000000000000000300000000000000068000000000000003") >= 0);
                CHECK(out.Find("#000000004e2fff8a480a8f072d1e6e9ad0ab52ef9ba6344cb0b456748e09a499 rem 986826192") >= 0);
            }
            else if (id == "crt_garner")
            {
                CHECK(out.Find("(2%3, 3%5, 2%7)    = 23\n") >= 0);
                CHECK(out.Find("(1%7, 4%11, 12%13) = 246\n") >= 0);
            }
            else if (id == "radix_conv")
            {
                CHECK(out.Find("111010110111100110100010101\n") >= 0);
                CHECK(out.Find("726746425\n") >= 0 && out.Find("75bcd15\n") >= 0);
                CHECK(out.Find("21i3v9\n") >= 0 && out.Find("Parse36 : 123456789\n") >= 0);
            }
            else if (id == "binary_gcd")
            {
                CHECK(out.Find("binary_gcd(40902, 24140)       = 34") >= 0);
                CHECK(out.Find("binary_gcd(27182818, 31415926) = 2") >= 0);
            }
            else if (id == "contfrac")
            {
                CHECK(out.Find("[3, 7, 16]\n") >= 0);
                CHECK(out.Find("[3, 7, 15, 1, 288, 1]\n") >= 0);
                CHECK(out.Find("= 355/113\n") >= 0);
            }
            else if (id == "factor_rho")
            {
                CHECK(out.Find("83 * 97\n") >= 0 && out.Find("101 * 103\n") >= 0);
                CHECK(out.Find("2 * 2 * 2 * 3 * 3 * 5 * 7 * 11 * 13\n") >= 0);
            }
            else if (id == "modpow_a")
            {
                CHECK(out.Find("= 1024\n") >= 0);
                CHECK(out.Find("= 56888193\n") >= 0);
                CHECK(out.Find("= 1\n") >= 0);
            }
            else if (id == "horner_poly")
            {
                CHECK(out == "4.6.4 Horner P(5)=976, P'(5)=818; P(-2)=101, P'(-2)=-127\n");
            }
            else if (id == "shellsort_sd")
            {
                CHECK(out.Find("5.2.1S Insertion: ") >= 0 && out.Find("5.2.1D Shellsort: ") >= 0);
                CHECK(out.Find(kSorted16) >= 0);
            }
            else if (id == "comp_cnt_c" || id == "list_ins_l" || id == "bubble_b" || id == "quicksort_q" ||
                     id == "radix_ex_r" || id == "select_s" || id == "heapsort_h" || id == "mergesort_s" ||
                     id == "radix_r")
            {
                CHECK(out.Find(kSorted16) >= 0);
            }
            else if (id == "search_qb")
            {
                CHECK(out.Find("6.1Q   SeqSearch(61,503,908,500): 1 7 16 -1") >= 0);
                CHECK(out.Find("6.2.1B BinSearch(61,503,908,500): 1 7 16 -1") >= 0);
            }
            else if (id == "fib_search")
            {
                CHECK(out.Find("6.2.1F FibSearch(61,503,908,500): 1 7 16 -1") >= 0);
            }
            else if (id == "bst_t")
            {
                CHECK(out.Find("6.2.2T Find(653,500): 1 0\n") >= 0);
                CHECK(out.Find(kSorted16) >= 0);
            }
            else if (id == "avl_a")
            {
                CHECK(out.Find("6.2.3A AVL height=5, singleRot=1, doubleRot=4\n") >= 0);
                CHECK(out.Find(kSorted16) >= 0);
            }
            else if (id == "btree_23")
            {
                CHECK(out.Find("6.2.4 B-Tree(2-3) height=3, Find(653,500)=1 0\n") >= 0);
                CHECK(out.Find(kSorted16) >= 0);
            }
            else if (id == "trie_t")
            {
                CHECK(out.Find(": 1 1 1 0 0 0\n") >= 0);
            }
            else if (id == "hash_l")
            {
                CHECK(out == "6.4L Hash(M=19) inserted=16, found=16/16, miss(500)=-1, totalProbes=25\n");
            }
            else if (id == "hash_d")
            {
                CHECK(out == "6.4D DoubleHash(M=19) found=16/16, miss(500)=-1, totalProbes=31\n");
            }
            else if (id == "bit_matrix")
            {
                CHECK(out.Find("#80c4a2e691d5b3f7") >= 0);
                CHECK(out.Find("#0b00200000400070") >= 0);
                CHECK(out.Find("#0000000000000020") >= 0);
                CHECK(out.Find("#0000000000000010") >= 0);
            }
            else if (id == "bdd_robdd")
            {
                CHECK(out == "7.1.4C ROBDD #SAT(x1+x2+x3+x4>=2) = 11, f(1,0,1,0)=1, f(0,0,1,0)=0\n");
            }
            else if (id == "gray_g")
            {
                CHECK(out.Find("0000 0001 0011 0010 0110 0111 0101 0100\n") >= 0);
                CHECK(out.Find("1100 1101 1111 1110 1010 1011 1001 1000\n") >= 0);
            }
            else if (id == "lex_perm_l")
            {
                CHECK(out.Find("1234 1243 1324 1342 1423 1432 2134 2143\n") >= 0);
                CHECK(out.Find("3412 3421 4123 4132 4213 4231 4312 4321\n") >= 0);
            }
            else if (id == "comb_l")
            {
                CHECK(out == "7.2.1.3L Combinations C(5,3): 012 013 023 123 014 024 124 034 134 234\n");
            }
            else if (id == "intpart_p")
            {
                CHECK(out.Find("6, 5+1, 4+2, 4+1+1, 3+3, 3+2+1, 3+1+1+1, 2+2+2, 2+2+1+1, 2+1+1+1+1, 1+1+1+1+1+1\n") >=
                      0);
            }
            else if (id == "setpart_h")
            {
                CHECK(out.Find("0000 0001 0010 0011 0012 0100 0101 0102 0110 0111 0112 0120 0121 0122 0123\n") >= 0);
            }
            else if (id == "catalan_p")
            {
                CHECK(out.Find("()()()() ()()(()) ()(())() ()(()()) ()((())) (())()() (())(())\n") >= 0);
                CHECK(out.Find("(()())() (()()()) (()(())) ((()))() ((())()) ((()())) (((())))\n") >= 0);
            }
            else if (id == "nqueens")
            {
                CHECK(out == "7.2.2 N-Queens: N=4 -> 2, N=6 -> 4, N=8 -> 92\n");
            }
            else if (id == "dlx_x")
            {
                CHECK(out == "7.2.2.1 DLX Exact Cover: sols=1, rows=1 4 5\n");
            }
            else if (id == "dlx_sudoku")
            {
                CHECK(out.Find("sols=1):\n1 2 3 4\n3 4 1 2\n2 1 4 3\n4 3 2 1\n") >= 0);
            }
            else if (id == "sat_rivest")
            {
                CHECK(out.Find("Rivest R'(7 clauses): sols=2, first=0101\n") >= 0);
                CHECK(out.Find("Rivest R (8 clauses): sols=0\n") >= 0);
            }
            else if (id == "knuth_kmp")
            {
                CHECK(out == "Knuth-Morris-Pratt KMP('ababa'): matches at 5 7 13 15\n");
            }
            else if (id == "stdin_rev")
            {
                CHECK(out.Find("Output: 9002 XIMM PCOAT htunK\n") >= 0);
            }
            else if (id == "argc_argv")
            {
                CHECK(out.Find("argc = 4") >= 0 && out.Find("argv[0] = mmix") >= 0 &&
                      out.Find("argv[1] = TAOCP") >= 0 && out.Find("argv[2] = MMIX") >= 0 &&
                      out.Find("argv[3] = 2009") >= 0);
            }
            else
            {
                CHECK(false);
            }
        }
        // --- 64 Difficulty-Rated TAOCP Coding Exercises Part 1 (ex01..ex64) ---
        else if (i < 128)
        {
            if (id == "ex01_pow13")
            {
                CHECK(out == "Ex 1.3.1'-15 [15] x^13 in 5 MULs: 3^13=1594323, 5^13=1220703125\n");
            }
            else if (id == "ex02_memzero")
            {
                CHECK(out == "Ex 1.3.1'-16 [18] FastZero(73B unaligned): guards=170/85, cleared=73\n");
            }
            else if (id == "ex03_sadd_pop")
            {
                CHECK(out == "Ex 1.3.1'-21 [17] SADD popcnt=32 (SWAR=32), HammingDist=64\n");
            }
            else if (id == "ex04_bdif_swar")
            {
                CHECK(out == "Ex 1.3.1'-25 [20] BDIF upper='KNUTH-MMIX-2005!', sat=[50,0,150,0]\n");
            }
            else if (id == "ex05_mor_rev")
            {
                CHECK(out == "Ex 1.3.1'-28 [22] MOR bswap=#EFCDAB8967452301, bitrev(#B4)=#2D\n");
            }
            else if (id == "ex06_easter")
            {
                CHECK(out == "Ex 1.3.2'-3 [22] Easter: 1950-04-09 2000-04-23 2024-03-31 2025-04-20 2026-04-05\n");
            }
            else if (id == "ex07_josephus")
            {
                CHECK(out == "Ex 1.3.2'-9 [20] Josephus: J(41,3)=31 (sim=31), J(10,3)=4\n");
            }
            else if (id == "ex08_farey")
            {
                CHECK(out == "Ex 1.3.2'-10 [21] Farey F_5: 0/1 1/5 1/4 1/3 2/5 1/2 3/5 2/3 3/4 4/5 1/1 (n=11)\n");
            }
            else if (id == "ex09_cryptarithm")
            {
                CHECK(out == "Ex 1.3.2'-14 [25] SEND+MORE=MONEY: 9567 + 1085 = 10652\n");
            }
            else if (id == "ex10_life_swar")
            {
                CHECK(out ==
                      "Ex 1.3.2'-19 [28] Life 8x8 SWAR: blinker_p2=1, glider_g0=#0020107000000000, "
                      "g4=#0000100838000000, shift_ok=1\n");
            }
            else if (id == "ex11_ackermann")
            {
                CHECK(out == "Ex 1.4.1'-5 [23] Ackermann: A(0,5)=6, A(1,5)=7, A(2,5)=13, A(3,4)=125\n");
            }
            else if (id == "ex12_coro_sieve")
            {
                CHECK(out == "Ex 1.4.2'-6 [26] Coro Pipeline (coprime to 6): 1 5 7 11 13 17 19 23 25 29\n");
            }
            else if (id == "ex13_euclid_f")
            {
                CHECK(out == "Ex 1.1-3 [20] Euclid Alg F: gcd(1769,551)=29, gcd(2166,6099)=57, gcd(1071,462)=21\n");
            }
            else if (id == "ex14_ext_euclid")
            {
                CHECK(out == "Ex 1.1-6 [21] ExtEuclid: 1769*(5) + 551*(-16) = 29; 240*(-9) + 46*(47) = 2\n");
            }
            else if (id == "ex15_stack_perm")
            {
                CHECK(out == "Ex 2.2.1-5 [23] Stack-Permutable: [325641]=1, [312456]=0, [231564]=1\n");
            }
            else if (id == "ex16_list_rev")
            {
                CHECK(out == "Ex 2.2.3-7 [15] In-Place List Reverse: 60 50 40 30 20 10\n");
            }
            else if (id == "ex17_equiv_uf")
            {
                CHECK(out == "Ex 2.2.3-26 [25] Union-Find: classes=3, Same(1,2)=1, Same(1,5)=0, Same(8,10)=1\n");
            }
            else if (id == "ex18_poly_mul")
            {
                CHECK(out == "Ex 2.2.4-10 [24] PolyMul (2x^2+3x+1)(x^2-x+4) = 2x^4 1x^3 6x^2 11x^1 4x^0\n");
            }
            else if (id == "ex19_topo_cycle")
            {
                CHECK(out == "Ex 2.2.3-22 [24] TopoSort Cycle: peeled=2, cycle=2->4->5->2\n");
            }
            else if (id == "ex20_tree_prepost")
            {
                CHECK(out == "Ex 2.3.1-13 [20] Pre: A B D C E G F H J | Post: D B G E H J F C A\n");
            }
            else if (id == "ex21_tree_equiv")
            {
                CHECK(out == "Ex 2.3.1-23 [22] TreeEquiv: T1==T2:1, T1==T3(swap):0, T1==T4(val):0\n");
            }
            else if (id == "ex22_mst_kruskal")
            {
                CHECK(out == "Ex 2.3.4.1-9 [26] Kruskal MST: edges=6, total_weight=39\n");
            }
            else if (id == "ex23_lagged_fib")
            {
                CHECK(out == "Ex 3.2.2-4 [20] LaggedFib(55,24): 104554548 672913923 61585798 209545179 161266529\n");
            }
            else if (id == "ex24_floyd_cyc")
            {
                CHECK(out ==
                      "Ex 3.1-6 [M22] Floyd Cycle: f(x)=(x^2+1)%255 mu=0, lambda=6 | (x^2+3)%100 mu=1, lambda=4\n");
            }
            else if (id == "ex25_runs_up")
            {
                CHECK(out == "Ex 3.3.2-8 [22] Runs-Up (N=64): len1..5+ = 11 10 8 1 1, total_elems=64\n");
            }
            else if (id == "ex26_negabinary")
            {
                CHECK(out ==
                      "Ex 4.1-9 [20] Base(-2): 42=1111110->42 -42=101010->-42 2025=1100000111001->2025 "
                      "-13=110111->-13\n");
            }
            else if (id == "ex27_bal_ternary")
            {
                CHECK(out == "Ex 4.1-18 [20] BalTernary: 42=1TTT0, -17=T101, sum=10T1 (=25)\n");
            }
            else if (id == "ex28_kahan_sum")
            {
                CHECK(out == "Ex 4.2.2-19 [24] Kahan IEEE-754 Sum: naive_ulp_err=3599, kahan_ulp_err=1\n");
            }
            else if (id == "ex29_div_short")
            {
                CHECK(out == "Ex 4.3.1-16 [21] BigDiv/97: Q=1272750412243858985108820, rem=15, check=1\n");
            }
            else if (id == "ex30_ext_bgcd")
            {
                CHECK(out == "Ex 4.5.2-15 [25] ExtBinaryGCD(40902,24140): gcd=34, u=1757, v=-2977, check=1\n");
            }
            else if (id == "ex31_miller_rabin")
            {
                CHECK(out == "Ex 4.5.4-22 [26] Miller-Rabin (561,1105,1729,1000003,9999991,M31): 0 0 0 1 1 1\n");
            }
            else if (id == "ex32_poly_gcd")
            {
                CHECK(out == "Ex 4.6.1-5 [24] PolyGCD over F_17: deg=2, monic_coeffs(c0..cd)= 5 3 1\n");
            }
            else if (id == "ex33_fib_matrix")
            {
                CHECK(out == "Ex 4.6.3-26 [M22] Matrix Fib: F_50=12586269025, F_90=2880067194370816120\n");
            }
            else if (id == "ex34_bin_ins")
            {
                CHECK(out.Find(kSorted16) >= 0);
            }
            else if (id == "ex35_cocktail")
            {
                CHECK(out.Find(kSorted16) >= 0);
            }
            else if (id == "ex36_bitonic")
            {
                CHECK(out.Find(kSorted16) >= 0);
            }
            else if (id == "ex37_dutch_flag")
            {
                CHECK(out == "Ex 5.2.2-41 [21] Dutch National Flag (3-way): 0 0 0 0 0 1 1 1 1 1 2 2 2 2 2\n");
            }
            else if (id == "ex38_priority_q")
            {
                CHECK(out == "Ex 5.2.3-18 [20] Min-Heap PQ drain: 10 5 12 20 25 30 40 50 60\n");
            }
            else if (id == "ex39_quickselect")
            {
                CHECK(out == "Ex 5.3.3-14 [24] Quickselect (k=1,8,9,16): 61 509 512 908\n");
            }
            else if (id == "ex40_kway_merge")
            {
                CHECK(out.Find(kSorted16) >= 0);
            }
            else if (id == "ex41_interp_srch")
            {
                CHECK(out == "Ex 6.2.1-22 [22] InterpSearch(61,503,908,500): 1 7 16 -1\n");
            }
            else if (id == "ex42_self_org")
            {
                CHECK(out ==
                      "Ex 6.1-11 [19] Self-Org List (20 queries): static_probes=145, mtf_probes=72, mtf_head=8\n");
            }
            else if (id == "ex43_obst_dp")
            {
                CHECK(out == "Ex 6.2.2-20 [30] Knuth OBST (Alg K): min_cost=235, root=2, Lroot=1, Rroot=5\n");
            }
            else if (id == "ex44_brent_hash")
            {
                CHECK(out == "Ex 6.4-43 [28] Brent Hash (M=19,N=15): std_probes=32, brent_probes=26, found=15\n");
            }
            else if (id == "ex45_swar_zero")
            {
                CHECK(out == "Ex 7.1.3-10 [20] SWAR BDIF strlen (0,5,13,27): 0 5 13 27\n");
            }
            else if (id == "ex46_gosper_comb")
            {
                CHECK(out == "Ex 7.1.3-38 [21] Gosper C(5,3): 7 11 13 14 19 21 22 25 26 28 (n=10)\n");
            }
            else if (id == "ex47_morton_z")
            {
                CHECK(out ==
                      "Ex 7.1.3-56 [22] Morton Z-Order: (5,9)->147->(5,9) (15,0)->85->(15,0) (12,10)->216->(12,10)\n");
            }
            else if (id == "ex48_walsh_bent")
            {
                CHECK(out == "Ex 7.1.4-24 [25] FWHT Bent(x0x1^x2x3): max|W|=4, min|W|=4, bent=1, W[0..3]= 4 4 4 -4\n");
            }
            else if (id == "ex49_debruijn")
            {
                CHECK(out == "Ex 7.2.1.1-8 [25] De Bruijn B(2,4): 0000111101100101 (unique_4bit=16)\n");
            }
            else if (id == "ex50_mset_perm")
            {
                CHECK(out ==
                      "Ex 7.2.1.2-4 [22] Multiset Perms {1,1,2,3}: 1123 1132 1213 1231 1312 1321 2113 2131 2311 3112 "
                      "3121 "
                      "3211 (n=12)\n");
            }
            else if (id == "ex51_rev_door")
            {
                CHECK(out ==
                      "Ex 7.2.1.3-12 [26] Revolving-Door C(5,3): 012 023 123 013 034 134 234 024 124 014 (n=10, "
                      "all_hamming2=1)\n");
            }
            else if (id == "ex52_pentagonal")
            {
                CHECK(out ==
                      "Ex 7.2.1.4-6 [24] Euler Pentagonal: p(10)=42, p(20)=627, p(30)=5604, q_distinct(10)=10\n");
            }
            else if (id == "ex53_bell_stirl")
            {
                CHECK(out == "Ex 7.2.1.5-9 [20] Stirling & Bell: S(6,3)=90, B_5=52, B_8=4140, B_10=115975\n");
            }
            else if (id == "ex54_prufer")
            {
                CHECK(out ==
                      "Ex 7.2.1.6-15 [24] Prufer [4,4,4,5] -> edges: 1-4 2-4 3-4 4-5 5-6 -> re-encoded: 4 4 4 5\n");
            }
            else if (id == "ex55_knights")
            {
                CHECK(out == "Ex 7.2.2-5 [26] Knight's Tour 5x5: found=1, visited=25, valid_jumps=24\n");
            }
            else if (id == "ex56_langford")
            {
                CHECK(out ==
                      "Ex 7.2.2-12 [25] Langford: L(2,3) sols=2 [3 1 2 1 3 2] | L(2,4) sols=2 [4 1 3 1 2 4 3 2]\n");
            }
            else if (id == "ex57_petersen")
            {
                CHECK(out ==
                      "Ex 7.2.2-21 [24] Petersen Coloring: 2col=0, 3col=1, conflicts=0, colors= 1 2 1 2 3 2 1 3 3 2\n");
            }
            else if (id == "ex58_ham_q3")
            {
                CHECK(out == "Ex 7.2.2-25 [25] Q_3 HamCycles (from 0): count=12, first=0->1->3->2->6->7->5->4->0\n");
            }
            else if (id == "ex59_dlx_sec")
            {
                CHECK(out == "Ex 7.2.2.1-18 [28] DLX Secondary Cols (6-Queens): sols=4, nodes_used=179\n");
            }
            else if (id == "ex60_dlx_domino")
            {
                CHECK(out == "Ex 7.2.2.1-32 [30] DLX Domino Tiling: 2x5=8, 3x4=11\n");
            }
            else if (id == "ex61_latin_sq")
            {
                CHECK(out ==
                      "Ex 7.2.2.1-40 [27] Reduced 4x4 Latin Squares: count=4, total_4x4=576, "
                      "first=[1234/2143/3412/4321]\n");
            }
            else if (id == "ex62_horn_sat")
            {
                CHECK(out == "Ex 7.2.2.2-10 [26] Horn-SAT (Alg C): inst1=1 model=111110 | inst2=0\n");
            }
            else if (id == "ex63_dpll_sat")
            {
                CHECK(out == "Ex 7.2.2.2-18 [30] DPLL 3-SAT: F1_sat=1 (clauses=7/7, model=11111) | F2_unsat=0\n");
            }
            else if (id == "ex64_maxsat_bnb")
            {
                CHECK(out == "Ex 7.2.2.2-45 [35] MAX-2-SAT B&B: max_sat=9/10, assign=1111, pruned=5\n");
            }
            else
            {
                CHECK(false);
            }
        }
        // --- 64 Difficulty-Rated TAOCP Coding Exercises Part 2 (ex65..ex128) ---
        else if (i < 192)
        {
            if (id == "ex65_div_floor")
            {
                CHECK(out ==
                      "Ex 1.3.1'-11 [15] DIV floor: (-17)/5=-4 r=3, 17/(-5)=-4 r=-3 | "
                      "DIVU(2^64/10)=1844674407370955161 r=6\n");
            }
            else if (id == "ex66_wyde_const")
            {
                CHECK(out == "Ex 1.3.1'-13 [16] Wyde Consts: A=#0123456789ABCDEF, B=#FFFFFFFFFFFFFF00\n");
            }
            else if (id == "ex67_mul128")
            {
                CHECK(out == "Ex 1.3.1'-14 [18] 128-bit MULU+Carry: #0FEDCBA987654323:7EDCBA9876543210\n");
            }
            else if (id == "ex68_xaddu_mul")
            {
                CHECK(out ==
                      "Ex 1.3.1'-17 [19] Zero-MUL x=12345: 10x=123450, 25x=308625, 100x=1234500, 1000x=12345000\n");
            }
            else if (id == "ex69_mux_blend")
            {
                CHECK(out == "Ex 1.3.1'-18 [20] MUX(rM): blend=#1030507090B0D0F0, splice=#11223344CAFE7788\n");
            }
            else if (id == "ex70_wtdif_sat")
            {
                CHECK(out == "Ex 1.3.1'-19 [20] WDIF=#0B000000FF000000, TDIF=#00000D0000000000, ODIF=150\n");
            }
            else if (id == "ex71_mxor_gray")
            {
                CHECK(out ==
                      "Ex 1.3.1'-20 [21] MXOR Gray8: in=#0001020304050607 -> gray=#0001030206070504 -> "
                      "dec=#0001020304050607\n");
            }
            else if (id == "ex72_cswap_atom")
            {
                CHECK(out == "Ex 1.3.1'-22 [22] CSWAP: fail_ok=1, rP_loaded=100, atomic_sum=150, atomic_max=99\n");
            }
            else if (id == "ex73_fp_round")
            {
                CHECK(out ==
                      "Ex 1.3.1'-23 [22] rA Rounding: +1/3(UP-DN)=1 ULP, -1/3(DN-UP)=1 ULP, near=#3FD5555555555555\n");
            }
            else if (id == "ex74_fp_ops_ra")
            {
                CHECK(out == "Ex 1.3.1'-24 [24] FP Ops: sqrt(144)=12, 2*FREM(17.5,5)=-5, ceil(2.25)=3, rA_flags=#12\n");
            }
            else if (id == "ex75_fp_eps")
            {
                CHECK(out == "Ex 1.3.1'-26 [24] rE Epsilon: loose(eq,cmp)=1,0 | tight(eq,cmp)=0,-1 | FUNE(NaN)=1\n");
            }
            else if (id == "ex76_trip_res")
            {
                CHECK(out == "Ex 1.3.1'-27 [25] TRIP/RESUME: trip_count=1, captured_sum=42, resumed_val=142\n");
            }
            else if (id == "ex77_minmax3n2")
            {
                CHECK(out == "Ex 1.3.2'-2 [15] MinMax(3n/2-2): min=61, max=908, cmps=22\n");
            }
            else if (id == "ex78_dec_octal")
            {
                CHECK(out ==
                      "Ex 1.3.2'-4 [18] Dec<->Oct: 0=00->0 64=0100->64 511=0777->511 4096=010000->4096 "
                      "123456=0361100->123456\n");
            }
            else if (id == "ex79_pascal")
            {
                CHECK(out == "Ex 1.3.2'-5 [20] Pascal: row6=[1 6 15 20 15 6 1], C(12,6)=924, sum12=4096\n");
            }
            else if (id == "ex80_isqrt")
            {
                CHECK(out == "Ex 1.3.2'-6 [21] Exact ISqrt (no FPU/DIV): 0 1 9 10 35136418\n");
            }
            else if (id == "ex81_mat3x3")
            {
                CHECK(out == "Ex 1.3.2'-7 [22] 3x3 Mat: det(A)=17, det(A^T)=17, det(B)=25, det(AB)=425\n");
            }
            else if (id == "ex82_bit_sieve")
            {
                CHECK(out == "Ex 1.3.2'-8 [22] Bit-Sieve(1000): pi(1000)=168, max_p=997, sum(p<=100)=1060\n");
            }
            else if (id == "ex83_crossword")
            {
                CHECK(out == "Ex 1.3.2'-11 [23] Crossword 5x5: clues=9, across=5, down=5\n");
            }
            else if (id == "ex84_roman")
            {
                CHECK(out ==
                      "Ex 1.3.2'-12 [24] Roman: 444=CDXLIV->444 1999=MCMXCIX->1999 2026=MMXXVI->2026 "
                      "3888=MMMDCCCLXXXVIII->3888\n");
            }
            else if (id == "ex85_wc_text")
            {
                CHECK(out == "Ex 1.3.2'-13 [24] wc: lines=3, words=15, bytes=92, vowels=28\n");
            }
            else if (id == "ex86_fact25")
            {
                CHECK(out == "Ex 1.3.2'-15 [25] BigInt 25! = 15511210043330985984000000\n");
            }
            else if (id == "ex87_floodfill")
            {
                CHECK(out == "Ex 1.3.2'-17 [26] Flood-Fill 8x8: islands=4, max_area=9, total_fg=21\n");
            }
            else if (id == "ex88_magic_sq")
            {
                CHECK(out == "Ex 1.3.2'-20 [30] 5x5 Magic Square: magic_sum=65, lines_ok=12/12, center=13\n");
            }
            else if (id == "ex89_pushgo_hof")
            {
                CHECK(out == "Ex 1.4.1'-2 [20] PUSHGO MapReduce [1..5]: sum_sq=55, sum_cube=225\n");
            }
            else if (id == "ex90_save_ctx")
            {
                CHECK(out == "Ex 1.4.1'-4 [22] SAVE/UNSAVE: before=777, after_unsave=1110, caller_ok=1\n");
            }
            else if (id == "ex91_mutual_m91")
            {
                CHECK(out == "Ex 1.4.1'-6 [23] Mutual/M91: even(42)=1, odd(42)=0 | M(87)=91, M(99)=91, M(105)=95\n");
            }
            else if (id == "ex92_levensht")
            {
                CHECK(out == "Ex 1.4.1'-8 [24] Memoized EditDist: ('kitten','sitting')=3, ('taocp','mmix')=5\n");
            }
            else if (id == "ex93_same_frng")
            {
                CHECK(out == "Ex 1.4.2'-3 [24] Coro Same-Fringe: T1==T2:1, T1==T3:0\n");
            }
            else if (id == "ex94_coro_rle")
            {
                CHECK(out == "Ex 1.4.2'-8 [26] Coro RLE: 3A6B2C4D -> AAABBBBBBCCDDDD (match=1)\n");
            }
            else if (id == "ex95_expr_eval")
            {
                CHECK(out == "Ex 1.4.3'-4 [28] Expr Parser: e1=53, e2=10\n");
            }
            else if (id == "ex96_mmix_vm")
            {
                CHECK(out == "Ex 1.4.3'-7 [32] Mini MMIX-in-MMIX: guest 7!=5040, guest_steps=24\n");
            }
            else if (id == "ex97_dbl_deque")
            {
                CHECK(out == "Ex 2.2.2-7 [22] Doubly-Linked Deque: popped=1 30 | fwd: 5 10 20 40 | bwd: 40 20 10 5\n");
            }
            else if (id == "ex98_elevator")
            {
                CHECK(out == "Ex 2.2.5-4 [26] Elevator Sim (4 calls): finish_t=73, floors=19, total_wait=101\n");
            }
            else if (id == "ex99_forest_bt")
            {
                CHECK(out ==
                      "Ex 2.3.3-12 [25] Forest<->LCRS Pre: A B E F C D G H I J | ForestPost(BinIn): E F B C G D A I J "
                      "H\n");
            }
            else if (id == "ex100_bfs_bip")
            {
                CHECK(out == "Ex 2.3.4.1-6 [24] BFS dist(0->0..5): 0 1 2 1 2 3, bipartite=1\n");
            }
            else if (id == "ex101_dijkstra")
            {
                CHECK(out == "Ex 2.3.4.2-8 [26] Dijkstra(0->0..5): 0 7 9 20 20 11\n");
            }
            else if (id == "ex102_btag_mem")
            {
                CHECK(out ==
                      "Ex 2.5-14 [28] Boundary-Tag Coalesce: peak_free_blks=2, final_blks=1, final_free_words=254\n");
            }
            else if (id == "ex103_hull_dob")
            {
                CHECK(out == "Ex 3.2.1.1-5 [M22] Hull-Dobell (m=4096): good_period=4096, bad_period=2048\n");
            }
            else if (id == "ex104_karatsub")
            {
                CHECK(out == "Ex 4.3.1-21 [24] Karatsuba 128b: #121FA00AD77D7422:236D88FE5618CF00 (exact_match=1)\n");
            }
            else if (id == "ex105_ntt_f17")
            {
                CHECK(out == "Ex 4.3.3-8 [25] NTT(F_17, N=8) A*B: 2 5 10 16 12 11 4\n");
            }
            else if (id == "ex106_stern_br")
            {
                CHECK(out == "Ex 4.5.3-14 [M24] Stern-Brocot sqrt(2) (q<=100): 140/99 (p^2-2q^2=-2)\n");
            }
            else if (id == "ex107_tonelli")
            {
                CHECK(out == "Ex 4.5.4-16 [26] Tonelli-Shanks (mod 1009): sqrt(2)=439 (x^2%p=2), sqrt(11)=-1\n");
            }
            else if (id == "ex108_newton_i")
            {
                CHECK(out == "Ex 4.6.4-18 [25] Newton Interp: dd=[1 2 3 1], P(4)=69, P(5)=131, P(10)=1011\n");
            }
            else if (id == "ex109_inv_tbl")
            {
                CHECK(out == "Ex 5.1.1-6 [20] InvTable b=[2 3 6 4 0 2 2 1 0] (inv=20) -> recon=[5 9 1 8 2 6 4 7 3]\n");
            }
            else if (id == "ex110_rsk_tab")
            {
                CHECK(out == "Ex 5.1.4-10 [26] RSK Young Tableau: shape=[4 4], row0=[1 1 2 6], row1=[3 4 5 9]\n");
            }
            else if (id == "ex111_treap")
            {
                CHECK(out.Find("Ex 5.2.3-28 [26] Treap (heap_ok=1): ") == 0 && out.Find(kSorted16) >= 0);
            }
            else if (id == "ex112_nat_mrg")
            {
                CHECK(out.Find("Ex 5.2.4-12 [25] Natural MergeSort (passes=3): ") == 0 && out.Find(kSorted16) >= 0);
            }
            else if (id == "ex113_rbtree")
            {
                CHECK(out.Find("Ex 6.2.3-18 [28] Red-Black Tree (bh=4, valid=1): ") == 0 && out.Find(kSorted16) >= 0);
            }
            else if (id == "ex114_patricia")
            {
                CHECK(out == "Ex 6.3-18 [25] PATRICIA Trie lookup: 1 1 1 1 0 0 0\n");
            }
            else if (id == "ex115_cuckoo")
            {
                CHECK(out == "Ex 6.4-28 [26] Cuckoo Hash (2x11): found=12/12, absent_ok=1, kicks=7\n");
            }
            else if (id == "ex116_quine_mc")
            {
                CHECK(
                    out ==
                    "Ex 7.1.1-22 [24] Quine-McCluskey (10 minterms): prime_implicants=6, max_cube_dim=2, covered=10\n");
            }
            else if (id == "ex117_anf_mob")
            {
                CHECK(out == "Ex 7.1.2-15 [25] ANF Mobius (maj3/4): terms=5, alg_deg=4, inv_ok=1\n");
            }
            else if (id == "ex118_db_ctz64")
            {
                CHECK(out == "Ex 7.1.3-42 [22] De Bruijn ctz64: verified=64/64, ctz(#0008000000000000)=51\n");
            }
            else if (id == "ex119_bdd_app")
            {
                CHECK(out == "Ex 7.1.4-32 [30] ROBDD Apply: #SAT(f&g)=7, #SAT(f|g)=13, nodes=17, tt_match=1\n");
            }
            else if (id == "ex120_sjt_perm")
            {
                CHECK(out == "Ex 7.2.1.2-18 [26] SJT Plain Changes (N=4): count=24, adj_swaps_ok=1, last=2134\n");
            }
            else if (id == "ex121_ferrers")
            {
                CHECK(out == "Ex 7.2.1.4-20 [25] Ferrers [5,4,2,1]': [4 3 2 2 1], invol_ok=1, SYT_count=5775\n");
            }
            else if (id == "ex122_kirchhof")
            {
                CHECK(out == "Ex 7.2.1.6-28 [27] Kirchhoff Matrix-Tree: tau(K_4)=16, tau(W_5)=45\n");
            }
            else if (id == "ex123_subsum")
            {
                CHECK(out == "Ex 7.2.2-18 [24] Subset-Sum(target=50): sols=9, pruned=69, first=[31 19]\n");
            }
            else if (id == "ex124_bron_k")
            {
                CHECK(out == "Ex 7.2.2-30 [28] Bron-Kerbosch (8v): maximal_cliques=4, omega(G)=4, max_mask=#0F\n");
            }
            else if (id == "ex125_tromino")
            {
                CHECK(out == "Ex 7.2.2.1-26 [30] DLX L-Tromino (4x4-corner): sols=1, placements=33\n");
            }
            else if (id == "ex126_2sat_scc")
            {
                CHECK(out == "Ex 7.2.2.2-14 [27] 2-SAT (Kosaraju SCC): F1_sat=1 (verified=6/6) | F2_unsat=0\n");
            }
            else if (id == "ex127_watched")
            {
                CHECK(out == "Ex 7.2.2.2-28 [32] Watched-Literals SAT (Alg B): sat=1 (clauses=10/10, watch_swaps=3)\n");
            }
            else if (id == "ex128_cdcl_php")
            {
                CHECK(out == "Ex 7.2.2.2-52 [38] CDCL PHP(3,2): sat=0, learned_clauses=1, conflicts=2\n");
            }
            else
            {
                CHECK(false);  // Every preset must have an explicit verification branch!
            }
        }
        // --- 64 Difficulty-Rated TAOCP Coding Exercises Part 3 (ex129..ex192) ---
        else
        {
            if (id == "ex129_chess_bb")
            {
                CHECK(out ==
                      "Ex 1.3.2'-21 [24] Chess Bitboards: N(d4)=8, N(a1)=2, K(e4)=8, R(d4|occ)=10, B(d4|occ)=10, "
                      "Q=20\n");
            }
            else if (id == "ex130_poker")
            {
                CHECK(out == "Ex 1.3.2'-22 [26] Poker Hand Eval (SF..HC): 8 7 6 5 4 3 2 1 0 (exact_9of9=1)\n");
            }
            else if (id == "ex131_calendar")
            {
                CHECK(out ==
                      "Ex 1.3.2'-23 [20] Calendar: Knuth=Mon, Apollo11=Sun, Y2KFeb29=Tue, span_days=32477, "
                      "leaps(1900..2000)=25\n");
            }
            else if (id == "ex132_base64")
            {
                CHECK(out == "Ex 1.3.2'-25 [22] Base64: 'TAOCP MMIX!' -> 'VEFPQ1AgTU1JWCE=' -> roundtrip_ok=1\n");
            }
            else if (id == "ex133_coro_db")
            {
                CHECK(out == "Ex 1.4.2'-10 [27] 3-Coro Double-Buf Pipeline: blocks=4, items=16, sum=1512 (exact=1)\n");
            }
            else if (id == "ex134_disasm")
            {
                CHECK(out ==
                      "Ex 1.4.3'-6 [28] Self-Disasm: SETL $1,42 | ADDU $2,$1,7 | MUL $3,$1,$2 | SUB $4,$3,$1 | "
                      "TRAP 0,0,0\n");
            }
            else if (id == "ex135_mix_vm")
            {
                CHECK(out ==
                      "Ex 1.4.3'-9 [30] MIX-on-MMIX Simulator: MIX_sum(1..100)=5050, MIX_steps=604, MIX_rI1=0\n");
            }
            else if (id == "ex136_full_vm")
            {
                CHECK(out ==
                      "Ex 1.4.3'-10 [40] Extended MMIX-in-MMIX (PUSHJ/POP): guest_Fib(10)=55, guest_calls=177, "
                      "guest_steps=974\n");
            }
            else if (id == "ex137_shunting")
            {
                CHECK(out == "Ex 2.2.1-12 [24] Shunting-Yard: RPN='34+5*62/-897-*+', eval=48\n");
            }
            else if (id == "ex138_garwick")
            {
                CHECK(out ==
                      "Ex 2.2.2-13 [28] Garwick Multi-Stack (4 in 32): rebalances=6, sizes=[16 4 2 6], intact_ok=1\n");
            }
            else if (id == "ex139_ortho_sp")
            {
                CHECK(out ==
                      "Ex 2.2.6-18 [28] Ortho Sparse Mul (4x4): nnz(C)=9, trace(C)=56, sum(C)=150, C[1][2]=42\n");
            }
            else if (id == "ex140_thr_ins")
            {
                CHECK(out ==
                      "Ex 2.3.1-17 [26] Threaded BST Insert: fwd=20 30 40 50 60 70 80 | bwd=80 70 60 50 40 30 20\n");
            }
            else if (id == "ex141_euler_c")
            {
                CHECK(out ==
                      "Ex 2.3.4.1-12 [26] Eulerian Circuit (9 edges): 0->5->4->3->2->4->0->2->1->0 (edges_ok=9/9)\n");
            }
            else if (id == "ex142_tarjan")
            {
                CHECK(out == "Ex 2.3.4.1-15 [28] Tarjan Cut-Verts & Bridges: cuts=3 [2 3 4], bridges=2\n");
            }
            else if (id == "ex143_tree_iso")
            {
                CHECK(out ==
                      "Ex 2.3.4.4-8 [27] Free Tree Center & Iso: center(T1)=2, center(T3)=3 | T1~=T2:1, T1~=T3:0\n");
            }
            else if (id == "ex144_schorr_w")
            {
                CHECK(out == "Ex 2.3.5-7 [32] Schorr-Waite Stackless GC: live=5, swept=5, links_restored=1\n");
            }
            else if (id == "ex145_alloc_cmp")
            {
                CHECK(out == "Ex 2.5-8 [25] Allocators (6 reqs): FF=5 BF=6 NF=5 | probes(FF,BF,NF)=20,36,17\n");
            }
            else if (id == "ex146_floyd_w")
            {
                CHECK(out == "Ex 2.3.4.2-14 [24] Floyd-Warshall (5v, neg edges): row0=[0 1 -3 2 -4], sum=28, min=-5\n");
            }
            else if (id == "ex147_gap_pok")
            {
                CHECK(out == "Ex 3.3.2-4 [24] Gap(200)=[101 46 27 12 14] | Poker(200, d1..5)=[0 1 38 94 67]\n");
            }
            else if (id == "ex148_alias_m")
            {
                CHECK(out ==
                      "Ex 3.4.1-11 [28] Walker Alias O(1): exact_mass=[40 80 120 160] (exact=1) | "
                      "draws(4000)=[370 853 1166 1611]\n");
            }
            else if (id == "ex149_alg_s")
            {
                CHECK(out ==
                      "Ex 3.4.2-8 [22] Alg S Sample(5/20): [9 12 14 18 19] | 1000 trials ok=1000, avg_cnt=250\n");
            }
            else if (id == "ex150_flt_dec")
            {
                CHECK(out ==
                      "Ex 4.4-14 [26] IEEE-754<->Dec: pi=3.141593, v2=-123.750000, v3=0.062500 | parse_pi_ulp_err=0\n");
            }
            else if (id == "ex151_rational")
            {
                CHECK(out == "Ex 4.5.1-6 [22] Exact Rationals: H_10=7381/2520, AltH_8=533/840, H_10-AltH_8=413/180\n");
            }
            else if (id == "ex152_lehmer")
            {
                CHECK(out == "Ex 4.5.2-18 [28] Lehmer GCD: gcd(F90,F89)=1 (full_steps=33 vs euclid=88) | gcd2=388\n");
            }
            else if (id == "ex153_pell_cf")
            {
                CHECK(out ==
                      "Ex 4.5.3-22 [M26] Pell x^2-Dy^2=1: D=13 -> (649,180) | D=61 -> (1766319049,226153980) "
                      "verify=1\n");
            }
            else if (id == "ex154_dixon_f")
            {
                CHECK(out == "Ex 4.5.4-28 [30] Dixon Smooth-Square Factor: 8051=83*97 | 15347=103*149\n");
            }
            else if (id == "ex155_cz_poly")
            {
                CHECK(out == "Ex 4.6.2-16 [34] Cantor-Zassenhaus F_17[x]: roots=[1 3 5 9] (splits=3, prod_ok=1)\n");
            }
            else if (id == "ex156_strassen")
            {
                CHECK(out == "Ex 4.6.4-24 [28] Strassen 4x4 Mul: muls=49 (vs 64), match=16/16, trace=136\n");
            }
            else if (id == "ex157_fft_r2")
            {
                CHECK(out == "Ex 4.6.4-32 [32] Complex Radix-2 FFT (N=8) A*B: 2 5 8 14 10 9 12\n");
            }
            else if (id == "ex158_pow_ser")
            {
                CHECK(out ==
                      "Ex 4.7-10 [28] Power Series: 1/(1-x-x^2)=[1 1 2 3 5 8 13 21] (inv_ok=1) | "
                      "Catalan=[1 1 2 5 14 42 132 429]\n");
            }
            else if (id == "ex159_foata")
            {
                CHECK(out == "Ex 5.1.1-14 [22] Foata Bijection: cycles=4, canon=[3 1 5 2 8 7 9 6 4] -> inv_ok=1\n");
            }
            else if (id == "ex160_oddeven")
            {
                CHECK(out.Find("Ex 5.2.2-44 [26] Batcher Odd-Even Net (cmps=63): ") == 0 && out.Find(kSorted16) >= 0);
            }
            else if (id == "ex161_leftist")
            {
                CHECK(out.Find("Ex 5.2.3-32 [27] Leftist Tree (npl_ok=1): ") == 0 && out.Find(kSorted16) >= 0);
            }
            else if (id == "ex162_list_ms")
            {
                CHECK(out.Find("Ex 5.2.4-18 [24] List MergeSort (keys_untouched=1): ") == 0 &&
                      out.Find(kSorted16) >= 0);
            }
            else if (id == "ex163_sort5")
            {
                CHECK(out ==
                      "Ex 5.3.1-4 [22] Optimal 5-Sort (Ford-Johnson): perms_ok=120/120, max_cmps=7, total_cmps=832\n");
            }
            else if (id == "ex164_repl_sel")
            {
                CHECK(out == "Ex 5.4.1-12 [26] Replacement Selection (P=4): runs=2, lens=[8 8], sorted_ok=1\n");
            }
            else if (id == "ex165_polyph")
            {
                CHECK(out ==
                      "Ex 5.4.2-6 [30] Polyphase Merge (13=8+5, phases=5): "
                      "61 87 154 170 275 426 503 509 512 612 653 897 908\n");
            }
            else if (id == "ex166_avl_del")
            {
                CHECK(out ==
                      "Ex 6.2.3-22 [30] AVL Insert+Delete (ht=4, bal_ok=1): 87 154 170 426 509 612 677 703 765 897\n");
            }
            else if (id == "ex167_splay")
            {
                CHECK(out.Find("Ex 6.2.3-30 [30] Splay Tree (rootAfter653=653): ") == 0 && out.Find(kSorted16) >= 0);
            }
            else if (id == "ex168_coal_h")
            {
                CHECK(out == "Ex 6.4-14 [24] Coalesced Hash (M=19, cellar=3): found=16/16, miss(500)=-1, probes=27\n");
            }
            else if (id == "ex169_mphf")
            {
                CHECK(out ==
                      "Ex 6.4-36 [26] Minimal Perfect Hash (16/16): load=100%, collisions=0, ok=16/16, max_d=21\n");
            }
            else if (id == "ex170_kdtree")
            {
                CHECK(out == "Ex 6.5-6 [28] 2D KD-Tree: range[4..8,1..6]=3 | NN(3,6)=(4,7) d2=2 (visited=5/8)\n");
            }
            else if (id == "ex171_post_cl")
            {
                CHECK(out ==
                      "Ex 7.1.1-30 [24] Post Boolean Clones (MSAHK): maj3=11001, parity4=00100, x0&x1=10011, "
                      "~x0|~x1=00011\n");
            }
            else if (id == "ex172_zdd_alg")
            {
                CHECK(out ==
                      "Ex 7.1.4-40 [32] ZDD Family Algebra: |F|=6, |G|=5 | |FuG|=7, |FnG|=4, |F\\G|=2, nodes=34\n");
            }
            else if (id == "ex173_lyndon")
            {
                CHECK(out ==
                      "Ex 7.2.1.1-16 [26] Duval Lyndon(<=6): total=23, len6=9 | Factor('abacabadabacaba')=4 parts "
                      "[8 4 2 1]\n");
            }
            else if (id == "ex174_dragon")
            {
                CHECK(out == "Ex 7.2.1.1-24 [22] Dragon Curve (n=4): RRLRRLLRRRLLRLL | order8_end=(16,0)\n");
            }
            else if (id == "ex175_bal_gry")
            {
                CHECK(out == "Ex 7.2.1.1-30 [26] Balanced 4-Bit Gray: std=[8 4 2 2] | bal=[4 4 4 4] (cyc_ok=1)\n");
            }
            else if (id == "ex176_heap_eh")
            {
                CHECK(out ==
                      "Ex 7.2.1.2-22 [24] Heap(N=4): unique=24, swaps=23 | Ehrlich Star-Swap: unique=24, "
                      "star_swaps=23\n");
            }
            else if (id == "ex177_twiddle")
            {
                CHECK(out == "Ex 7.2.1.3-18 [26] Chase Twiddle C(6,3): count=20, unique=20, ham2_ok=1, max_dist=2\n");
            }
            else if (id == "ex178_rgs_gry")
            {
                CHECK(out ==
                      "Ex 7.2.1.5-14 [26] RGS Set-Partition Gray (B4=15): count=15, step1_ok=1, first=0000, "
                      "last=0123\n");
            }
            else if (id == "ex179_cat_rnk")
            {
                CHECK(out ==
                      "Ex 7.2.1.6-22 [26] Catalan Rank/Unrank (C4=14): bij_ok=14/14 | r0=(((()))), r7=(())(()), "
                      "r13=()()()()\n");
            }
            else if (id == "ex180_rot_gry")
            {
                CHECK(out ==
                      "Ex 7.2.1.6-34 [28] Associahedron K_5 Rotation Gray: trees=14, rot_edges=21, ham_path_ok=1\n");
            }
            else if (id == "ex181_sag_bit")
            {
                CHECK(out ==
                      "Ex 7.1.3-62 [25] Knuth SAG/PEXT/PDEP: pext=#00000000ECA86420, pdep_rt_ok=1, "
                      "sag=#FDB97531ECA86420\n");
            }
            else if (id == "ex182_ac3_csp")
            {
                CHECK(out ==
                      "Ex 7.2.2-36 [28] AC-3 CSP (Australia): pruned_vals=8, forced_6=6, valid_edges=9/9 | "
                      "sols(WA=R)=6\n");
            }
            else if (id == "ex183_wordsq")
            {
                CHECK(out ==
                      "Ex 7.2.2-42 [27] 4x4 Word Squares (dict=16): sols=4, pruned=267, first=[BALL/AREA/LEAD/LADY]\n");
            }
            else if (id == "ex184_gr_iso")
            {
                CHECK(out == "Ex 7.2.2-48 [30] Graph Isomorphism (cubic 6v): iso(G1,G2)=1 (maps=12) | iso(G1,K33)=0\n");
            }
            else if (id == "ex185_sudoku9")
            {
                CHECK(out == "Ex 7.2.2.1-34 [34] DLX 9x9 Sudoku: sols=1, valid27=27, row0=534678912, diag=578754239\n");
            }
            else if (id == "ex186_pentom")
            {
                CHECK(out == "Ex 7.2.2.1-38 [34] DLX Pentominoes 3x10 (F,I,L,N,P,U): placements=296, unique_sols=1\n");
            }
            else if (id == "ex187_xcc_col")
            {
                CHECK(out == "Ex 7.2.2.1-44 [34] Knuth XCC (Colors Alg C): sols=4, purifies=7, verified=4\n");
            }
            else if (id == "ex188_mcc_mul")
            {
                CHECK(out == "Ex 7.2.2.1-48 [34] Knuth MCC (Multiplicities Alg M): sols=8, audited=8, pruned=56\n");
            }
            else if (id == "ex189_walksat")
            {
                CHECK(out == "Ex 7.2.2.2-32 [28] WalkSAT (Alg W, 10v/20c): sat=1 (verified=20/20, flips=4)\n");
            }
            else if (id == "ex190_xorsat")
            {
                CHECK(out ==
                      "Ex 7.2.2.2-38 [28] GF(2) XOR-SAT (Tseitin): S1_sat=1 (x=#2D, eqs=6/6) | Tseitin_K4_unsat=0\n");
            }
            else if (id == "ex191_wmaxsat")
            {
                CHECK(out == "Ex 7.2.2.2-48 [32] Weighted Partial MAX-SAT: best_w=41/60, hard_ok=4/4, pruned=17\n");
            }
            else if (id == "ex192_cdcl_1u")
            {
                CHECK(out ==
                      "Ex 7.2.2.2-56 [40] Full 1-UIP CDCL (Alg C): PHP(4,3)_sat=0 (1uip_learned=6, backjumps=6) | "
                      "SAT8=1 (14/14)\n");
            }
            else
            {
                CHECK(false);  // Every preset must have an explicit verification branch!
            }
        }
    }

    // Debugger breakpoints, StepOver, StepOut, and CancelFlag
    MMAsmResult asmRes;
    const char* dbgSrc =
        "        LOC     #100\n"
        "Main    SET     $0,1\n"
        "        PUSHJ   $1,Sub\n"
        "        ADDU    $2,$1,10\n"
        "        TRAP    0,Halt,0\n"
        "Sub     SET     $0,32\n"
        "        ADDU    $0,$0,10\n"
        "        POP     1,0\n";
    CHECK(MMAssembler::Assemble(dbgSrc, asmRes));
    MMMachine vm;
    CHECK(asmRes.LoadInto(vm, false));
    // Step over SET $0,1
    CHECK(vm.Step());
    CHECK(vm.ReadReg(0) == 1ULL);
    // Next is PUSHJ $1,Sub -> StepOver should execute entire Sub and stop at ADDU $2,$1,10!
    CHECK(vm.StepOver());
    CHECK(vm.ReadReg(1) == 42ULL);
    CHECK(vm.GetCallDepth() == 0);
    // Breakpoint at TRAP 0,Halt,0 (line 5)
    uint64_t bpAddr = 0;
    CHECK(asmRes.AddrForLine(5, &bpAddr));
    CHECK(vm.AddBreakpoint(bpAddr));
    vm.Run(100ULL, nullptr);
    CHECK(vm.GetState() == MM_STATE_BREAKPOINT && vm.GetPC() == bpAddr);
    // Continue from breakpoint -> halts cleanly
    vm.Run(100ULL, nullptr);
    CHECK(vm.GetState() == MM_STATE_HALTED && vm.ReadReg(2) == 52ULL);

    // Infinite loop interrupted by cancelFlag
    MMAsmResult infRes;
    CHECK(MMAssembler::Assemble("LOC #100\n1H SWYM\n JMP 1B\n", infRes));
    MMMachine infVm;
    CHECK(infRes.LoadInto(infVm, false));
    std::atomic<int32_t> cancel(1);
    CHECK(infVm.Run(1000000ULL, &cancel) == 0ULL);
    CHECK(infVm.GetState() == MM_STATE_PAUSED);
}

static void TestV101AssemblerFeatures()
{
    // 1. Semicolon multi-statement lines, quoted semicolons, and leading ';' legacy comments
    const char* semiSrc =
        "; leading semicolon comment line\n"
        "        LOC     Data_Segment\n"
        "        GREG    @\n"
        "SemiStr BYTE    \"a;b;c\",0\n"
        "        LOC     #100\n"
        "Main    SET $0,10; SET $1,25; ADD $2,$0,$1 % comment; SET $2,999\n"
        "        LDA $255,SemiStr; TRAP 0,Fputs,StdOut\n"
        "        SET $255,0; TRAP 0,Halt,0\n";
    MMMachine vm1;
    CHECK(_RunAsm(semiSrc, vm1));
    CHECK(vm1.ReadReg(0) == 10ULL);
    CHECK(vm1.ReadReg(1) == 25ULL);
    CHECK(vm1.ReadReg(2) == 35ULL);
    CHECK(vm1.GetStdOut() == "a;b;c");

    // 2. Forward-referenced and chained IS constants (Pass 1.5 fixed-point)
    const char* fwdIsSrc =
        "C       IS      B+5\n"
        "B       IS      A*3\n"
        "A       IS      EndBuf-StartBuf\n"
        "        LOC     Data_Segment\n"
        "StartBuf OCTA   1,2,3\n"
        "EndBuf  IS      @\n"
        "        LOC     #100\n"
        "Main    SET     $0,A\n"
        "        SET     $1,B\n"
        "        SET     $2,C\n"
        "        TRAP    0,Halt,0\n";
    MMMachine vm2;
    CHECK(_RunAsm(fwdIsSrc, vm2));
    CHECK(vm2.ReadReg(0) == 24ULL);  // 3 octas = 24 bytes
    CHECK(vm2.ReadReg(1) == 72ULL);  // 24 * 3
    CHECK(vm2.ReadReg(2) == 77ULL);  // 72 + 5

    // 3. Data directive with > 64 operands (dynamic OperandList, 80 bytes on one line)
    MMString bigByteSrc(
        "        LOC     Data_Segment\n"
        "        GREG    @\n"
        "Arr     BYTE    ");
    for (int32_t i = 0; i < 80; ++i)
    {
        if (i > 0) bigByteSrc.Append(",");
        char nb[16];
        std::snprintf(nb, sizeof(nb), "%d", i + 1);
        bigByteSrc.Append(nb);
    }
    bigByteSrc.Append(
        "\n        LOC     #100\n"
        "Main    LDA     $0,Arr\n"
        "        LDBU    $1,$0,0\n"
        "        LDBU    $2,$0,79\n"
        "        TRAP    0,Halt,0\n");
    MMMachine vm3;
    CHECK(_RunAsm(bigByteSrc.GetStr(), vm3));
    CHECK(vm3.ReadReg(1) == 1ULL);
    CHECK(vm3.ReadReg(2) == 80ULL);
}

static void TestMmoBinaryCodec()
{
    // 1. Round-trip Preset 0 (Hello World) and Preset 2 (500 Primes)
    const MMPreset* p0 = MMStore::GetPreset(0);
    const MMPreset* p2 = MMStore::GetPreset(2);
    CHECK(p0 != nullptr && p2 != nullptr);

    MMAsmResult asm0;
    CHECK(MMAssembler::Assemble(p0->code, asm0));
    MMBuffer mmo0;
    CHECK(MMObject::WriteMmo(asm0, mmo0));
    CHECK(MMObject::IsMmoBinary(mmo0.GetBuf(), mmo0.GetSize()));
    MMAsmResult loaded0;
    CHECK(MMObject::LoadMmo(mmo0.GetBuf(), mmo0.GetSize(), loaded0));
    CHECK(loaded0.ok && loaded0.entryPoint == asm0.entryPoint && loaded0.globalThreshold == asm0.globalThreshold);
    MMMachine vm0;
    CHECK(loaded0.LoadInto(vm0, false));
    vm0.Run(100000ULL, nullptr);
    CHECK(vm0.GetState() == MM_STATE_HALTED);
    CHECK(vm0.GetStdOut() == "Hello, MMIX World! (TAOCP Vol.1 Fasc.1)\n");

    MMAsmResult asm2;
    CHECK(MMAssembler::Assemble(p2->code, asm2));
    MMBuffer mmo2;
    CHECK(MMObject::WriteMmo(asm2, mmo2));
    MMAsmResult loaded2;
    CHECK(MMObject::LoadMmo(mmo2.GetBuf(), mmo2.GetSize(), loaded2));
    MMMachine vm2;
    CHECK(loaded2.LoadInto(vm2, false));
    vm2.Run(5000000ULL, nullptr);
    CHECK(vm2.GetState() == MM_STATE_HALTED);
    CHECK(vm2.GetStdOut().Find("3571") >= 0);

    // 2. Program containing 0x98 byte prefix (LDVTS opcode == 0x98, tests lop_quote escaping!)
    const char* quoteSrc =
        "        LOC     Data_Segment\n"
        "        GREG    @\n"
        "Magic   TETRA   #98010203\n"
        "        LOC     #100\n"
        "Main    LDVTS   $0,$1,0\n"
        "        LDTU    $2,Magic\n"
        "        TRAP    0,Halt,0\n";
    MMAsmResult asmQ;
    CHECK(MMAssembler::Assemble(quoteSrc, asmQ));
    MMBuffer mmoQ;
    CHECK(MMObject::WriteMmo(asmQ, mmoQ));
    MMAsmResult loadedQ;
    CHECK(MMObject::LoadMmo(mmoQ.GetBuf(), mmoQ.GetSize(), loadedQ));
    MMMachine vmQ;
    CHECK(loadedQ.LoadInto(vmQ, false));
    vmQ.Run(1000ULL, nullptr);
    CHECK(vmQ.GetState() == MM_STATE_HALTED);
    CHECK(vmQ.ReadReg(2) == 0x98010203ULL);

    // 3. Reject malformed / truncated .mmo payloads cleanly
    const uint8_t bad1[3] = { 0x98, 0x09, 0x01 };
    CHECK(!MMObject::IsMmoBinary(bad1, sizeof(bad1)));
    MMAsmResult badRes;
    CHECK(!MMObject::LoadMmo(bad1, sizeof(bad1), badRes));
    const uint8_t bad2[8] = { 0x98, 0x09, 0x01, 0x00, 0x98, 0x01, 0x02, 0x00 };  // truncated lop_loc
    CHECK(!MMObject::LoadMmo(bad2, sizeof(bad2), badRes));
}

static void TestStepBackArgvAndLiveEdit()
{
    // 1. Time-travel StepBack across arithmetic, memory store, PUSHJ/POP, TRAP Fputs, and Halt!
    const char* revSrc =
        "        LOC     Data_Segment\n"
        "        GREG    @\n"
        "Msg     BYTE    \"Hi!\",0\n"
        "Slot    OCTA    #1122334455667788\n"
        "        LOC     #100\n"
        "Main    SET     $0,42\n"
        "        LDA     $1,Slot\n"
        "        STO     $0,$1,0\n"
        "        PUSHJ   $2,Sub\n"
        "        LDA     $255,Msg\n"
        "        TRAP    0,Fputs,StdOut\n"
        "        TRAP    0,Halt,0\n"
        "Sub     SET     $0,99\n"
        "        POP     1,0\n";
    MMAsmResult revAsm;
    CHECK(MMAssembler::Assemble(revSrc, revAsm));
    MMMachine vm;
    CHECK(revAsm.LoadInto(vm, false));
    CHECK(vm.GetUndoDepth() == 0);
    CHECK(!vm.StepBack());

    uint64_t slotAddr = 0;
    for (int32_t i = 0; i < revAsm.SymbolCount(); ++i)
    {
        if (revAsm.SymbolAt(i)->name == ":Slot" || revAsm.SymbolAt(i)->name == "Slot")
        {
            slotAddr = revAsm.SymbolAt(i)->value;
        }
    }
    CHECK(slotAddr != 0ULL);

    // Run to Halt
    vm.Run(100ULL, nullptr);
    CHECK(vm.GetState() == MM_STATE_HALTED);
    CHECK(vm.GetStdOut() == "Hi!");
    CHECK(vm.Memory().ReadOcta(slotAddr) == 42ULL);
    CHECK(vm.ReadReg(2) == 99ULL);
    int32_t totalSteps = (int32_t)vm.GetStepCount();
    CHECK(totalSteps == 9 && vm.GetUndoDepth() == 9);

    // Step back out of HALTED
    CHECK(vm.StepBack());
    CHECK(vm.GetState() == MM_STATE_PAUSED);
    CHECK(vm.GetStdOut() == "Hi!");

    // Step back across TRAP 0,Fputs,StdOut -> StdOut must rewind to empty!
    CHECK(vm.StepBack());
    CHECK(vm.GetStdOut().IsEmpty());

    // Step back all the way to initial state -> memory Slot & registers must be restored!
    while (vm.GetUndoDepth() > 0)
    {
        CHECK(vm.StepBack());
    }
    CHECK(vm.GetStepCount() == 0ULL);
    CHECK(vm.GetPC() == revAsm.entryPoint);
    CHECK(vm.Memory().ReadOcta(slotAddr) == 0x1122334455667788ULL);
    CHECK(vm.ReadReg(0) == 0ULL && vm.ReadReg(2) == 0ULL);
    CHECK(vm.GetSpecial(MM_rL) == 0ULL);

    // 2. TAOCP InitCommandLineArgs in Pool_Segment
    MMMachine argVm;
    CHECK(argVm.InitCommandLineArgs("alpha \"hello world\" gamma", "demo"));
    CHECK(argVm.ReadReg(0) == 4ULL);
    CHECK(argVm.ReadReg(1) == MM_POOL_SEGMENT);
    CHECK(argVm.GetSpecial(MM_rL) == 2ULL);
    uint64_t p0 = argVm.Memory().ReadOcta(MM_POOL_SEGMENT + 0ULL);
    uint64_t p2 = argVm.Memory().ReadOcta(MM_POOL_SEGMENT + 16ULL);
    uint64_t pEnd = argVm.Memory().ReadOcta(MM_POOL_SEGMENT + 32ULL);
    CHECK(pEnd == 0ULL);
    CHECK(argVm.Memory().ReadByte(p0) == 'd' && argVm.Memory().ReadByte(p0 + 4) == 0);
    CHECK(argVm.Memory().ReadByte(p2) == 'h' && argVm.Memory().ReadByte(p2 + 5) == ' ');

    // 3. Live interactive edits (EditReg, EditSpecial, EditMemoryByte)
    CHECK(argVm.EditReg(5, 0xCAFEBABE12345678ULL));
    CHECK(argVm.ReadReg(5) == 0xCAFEBABE12345678ULL);
    CHECK(argVm.GetSpecial(MM_rL) == 6ULL);
    CHECK(argVm.EditSpecial(MM_rE, 0x3CB0000000000000ULL));
    CHECK(argVm.GetSpecial(MM_rE) == 0x3CB0000000000000ULL);
    CHECK(!argVm.EditSpecial(MM_rC, 123ULL));      // read-only rejected
    CHECK(!argVm.EditSpecial(MM_rN, 123ULL));      // read-only rejected
    CHECK(!argVm.EditSpecial(MM_rO, 123ULL));      // ring invariant rejected
    CHECK(!argVm.EditSpecial(MM_rS, 123ULL));      // ring invariant rejected
    CHECK(!argVm.EditSpecial(MM_rA, 0x40000ULL));  // out-of-range rejected
    CHECK(argVm.EditMemoryByte(MM_DATA_SEGMENT + 7ULL, 0xAB));
    CHECK(argVm.Memory().ReadByte(MM_DATA_SEGMENT + 7ULL) == 0xAB);
}

static void TestV107ProfilerCallStackWatchpointsAndStab()
{
    // 1. Call Stack tracking on nested PUSHJ/POP + exact restoration on StepBack + Per-PC Profiler + Watchpoints
    const char* src =
        "        LOC     Data_Segment\n"
        "Base    GREG    @\n"
        "Target  OCTA    #1111222233334444\n"
        "Magic   IS      #DEADBEEF\n"
        "        LOC     #100\n"
        "Main    SET     $2,5\n"
        "        PUSHJ   $1,Outer\n"
        "        STO     $1,Base,0\n"
        "        TRAP    0,Halt,0\n"
        "Outer   GET     $1,rJ\n"
        "        SET     $4,$0\n"
        "        PUSHJ   $3,Inner\n"
        "        ADD     $0,$3,10\n"
        "        PUT     rJ,$1\n"
        "        POP     1,0\n"
        "Inner   MUL     $0,$0,2\n"
        "        POP     1,0\n";

    MMAsmResult asmRes;
    CHECK(MMAssembler::Assemble(src, asmRes));

    // 1a. Verify Knuth .mmo lop_stab ternary search trie round-trip preserves ALL user symbols!
    MMBuffer mmoBuf;
    CHECK(MMObject::WriteMmo(asmRes, mmoBuf));
    CHECK(MMObject::IsMmoBinary(mmoBuf.GetBuf(), mmoBuf.GetSize()));

    MMAsmResult loadedMmo;
    CHECK(MMObject::LoadMmo(mmoBuf.GetBuf(), mmoBuf.GetSize(), loadedMmo));
    uint64_t val = 0ULL;
    bool isReg = false;
    CHECK(loadedMmo.FindSymbol(":Main", &val, &isReg) && val == 0x100ULL && !isReg);
    CHECK(loadedMmo.FindSymbol(":Outer", &val, &isReg) && val > 0x100ULL && !isReg);
    CHECK(loadedMmo.FindSymbol(":Inner", &val, &isReg) && val > 0x100ULL && !isReg);
    CHECK(loadedMmo.FindSymbol(":Target", &val, &isReg) && val == MM_DATA_SEGMENT && !isReg);
    CHECK(loadedMmo.FindSymbol(":Magic", &val, &isReg) && val == 0xDEADBEEFULL && !isReg);
    CHECK(loadedMmo.FindSymbol(":Base", &val, &isReg) && isReg && val == 254ULL);

    // 1b. Verify Call Stack depth/frames across PUSHJ/POP AND StepBack restoration!
    MMMachine vm;
    CHECK(loadedMmo.LoadInto(vm, false));
    CHECK(vm.GetCallStackDepth() == 0);
    CHECK(vm.Step());  // SET $2,5
    CHECK(vm.GetCallStackDepth() == 0);
    CHECK(vm.Step());  // PUSHJ $1,Outer
    CHECK(vm.GetCallStackDepth() == 1);
    CHECK(vm.GetCallFrame(0) != nullptr && vm.GetCallFrame(0)->holeReg == 1);
    CHECK(vm.Step());  // GET $1,rJ
    CHECK(vm.Step());  // SET $4,$0
    CHECK(vm.Step());  // PUSHJ $3,Inner
    CHECK(vm.GetCallStackDepth() == 2);
    CHECK(vm.GetCallFrame(1) != nullptr && vm.GetCallFrame(1)->holeReg == 3);
    CHECK(vm.Step());  // MUL $0,$0,2
    CHECK(vm.Step());  // POP 1,0 (Inner -> Outer)
    CHECK(vm.GetCallStackDepth() == 1);
    // StepBack across POP must restore Inner's frame onto callStack!
    CHECK(vm.StepBack());
    CHECK(vm.GetCallStackDepth() == 2);
    CHECK(vm.GetCallFrame(1) != nullptr && vm.GetCallFrame(1)->holeReg == 3);
    // Step forward again across Inner POP, Outer ADD, PUT rJ, Outer POP
    CHECK(vm.Step());  // Inner POP
    CHECK(vm.GetCallStackDepth() == 1);
    CHECK(vm.Step());  // ADD $0,$3,10
    CHECK(vm.Step());  // PUT rJ,$1
    CHECK(vm.Step());  // Outer POP
    CHECK(vm.GetCallStackDepth() == 0);

    // 1c. Verify Memory Watchpoint triggers MM_STATE_BREAKPOINT with breakReason="watchpoint"
    CHECK(vm.AddWatchpoint(MM_DATA_SEGMENT, 8U));
    CHECK(vm.GetWatchpointCount() == 1);
    vm.Run(100ULL, nullptr);
    CHECK(vm.GetState() == MM_STATE_BREAKPOINT);
    CHECK(vm.GetBreakReason() == "watchpoint");
    CHECK(vm.GetWatchHitAddr() == MM_DATA_SEGMENT);
    CHECK(vm.Memory().ReadOcta(MM_DATA_SEGMENT) == 20ULL);  // 5*2 + 10

    // Remove watchpoint and continue to Halt
    CHECK(vm.RemoveWatchpoint(MM_DATA_SEGMENT));
    CHECK(vm.GetWatchpointCount() == 0);
    vm.Run(100ULL, nullptr);
    CHECK(vm.GetState() == MM_STATE_HALTED);

    // 1d. Verify Per-PC Profiler collected execution hotspots + SetUndoEnabled(false)
    MMProfileSlot top[16];
    int32_t nProf = vm.CollectTopProfile(top, 16);
    CHECK(nProf >= 6);
    CHECK(top[0].count >= 1ULL && top[0].oops >= 1ULL);

    MMMachine fastVm;
    fastVm.SetUndoEnabled(false);
    CHECK(!fastVm.IsUndoEnabled());
    CHECK(asmRes.LoadInto(fastVm, false));
    fastVm.Run(100ULL, nullptr);
    CHECK(fastVm.GetState() == MM_STATE_HALTED);
    CHECK(fastVm.GetUndoDepth() == 0);
    CHECK(fastVm.Memory().ReadOcta(MM_DATA_SEGMENT) == 20ULL);
}

}  // namespace

int main()
{
    TestIntArith();
    TestFloatIEEE();
    TestBitMatrix();
    TestMemoryAndLoads();
    TestRegisterStackDeepAndSave();
    TestTripAndResume();
    TestTrapVfsIO();
    TestAssemblerErrorsAndPrefix();
    TestAllPresetsAndDebugger();
    TestV101AssemblerFeatures();
    TestMmoBinaryCodec();
    TestStepBackArgvAndLiveEdit();
    TestV107ProfilerCallStackWatchpointsAndStab();

    std::printf("mmix_test: %d passed, %d failed\n", g_pass, g_fail);
    return (g_fail == 0) ? 0 : 1;
}
