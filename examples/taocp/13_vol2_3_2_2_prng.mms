% TAOCP Vol. 2, Sections 3.2.1 & 3.2.2 - Knuth MMIX PRNG (LCG & Subtractive)
% 1) Knuth's official 64-bit MMIX Linear Congruential Generator (mod 2^64):
%      X_{n+1} = (6364136223846793005 * X_n + 1442695040888963407) mod 2^64
% 2) Knuth's Section 3.2.2 Lagged-Fibonacci Subtractive Generator:
%      X_n = (X_{n-55} - X_{n-24}) mod 10^9

        LOC     Data_Segment
        GREG    @
LCG_A   OCTA    6364136223846793005
LCG_C   OCTA    1442695040888963407
MOD1E9  OCTA    1000000000
Hdr1    BYTE    "TAOCP 3.2.1 MMIX LCG (seed=0):",10,0
PreLcg  BYTE    "  LCG[",0
MidEq   BYTE    "] = #",0
Hdr2    BYTE    "TAOCP 3.2.2 Subtractive PRNG (mod 10^9): ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
HexDig  BYTE    "0123456789abcdef"
HexBuf  LOC     @+24
NumBuf  LOC     @+32

        GREG    @
LagArr  LOC     @+440           % 55 octas for lagged Fibonacci ring

        LOC     #100
Main    % --- 1. Knuth MMIX 64-bit LCG ---
        LDA     $255,Hdr1; TRAP 0,Fputs,StdOut
        LDO     $0,LCG_A
        LDO     $1,LCG_C
        SET     $2,0            % X_0 = 0
        SET     $3,1            % i = 1..5
LcgLp   MULU    $2,$2,$0        % low 64 bits of A * X
        ADDU    $2,$2,$1        % + C (mod 2^64)
        LDA     $255,PreLcg; TRAP 0,Fputs,StdOut
        SET     $5,$3
        PUSHJ   $4,PrintUInt
        LDA     $255,MidEq; TRAP 0,Fputs,StdOut
        SET     $5,$2
        PUSHJ   $4,PrintHex64
        LDA     $255,NL; TRAP 0,Fputs,StdOut
        ADDU    $3,$3,1
        CMP     $255,$3,5
        BNP     $255,LcgLp

        % --- 2. TAOCP 3.2.2 Subtractive Generator X_n = (X_{n-55} - X_{n-24}) mod 10^9 ---
        LDA     $4,LagArr       % ring base (55 octas)
        LDO     $5,MOD1E9       % m = 10^9
        % Seed LagArr[0..54] from LCG mod 10^9
        SET     $3,0
        PUT     rD,0
SeedLp  MULU    $2,$2,$0
        ADDU    $2,$2,$1
        DIVU    $6,$2,$5
        GET     $6,rR           % X mod 10^9
        SLU     $7,$3,3
        STO     $6,$4,$7
        ADDU    $3,$3,1
        CMP     $255,$3,55
        PBN     $255,SeedLp

        % Run 1 batch of 55 updates (Knuth ran_array) and print first 4 values
        LDA     $255,Hdr2; TRAP 0,Fputs,StdOut
        SET     $8,0            % j = 0 (tracks i-55)
        SET     $9,31           % k = 31 (tracks i-24 mod 55)
        SET     $3,0            % step 0..54
SubLp   SLU     $6,$8,3
        LDO     $10,$4,$6       % A[j]
        SLU     $7,$9,3
        LDO     $11,$4,$7       % A[k]
        SUB     $10,$10,$11     % diff = A[j] - A[k]
        PBNN    $10,1F
        ADD     $10,$10,$5      % if diff < 0 then diff += 10^9
1H      STO     $10,$4,$6       % store back into A[j]
        CMP     $255,$3,4
        BNN     $255,2F
        BZ      $3,3F
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
3H      SET     $13,$10
        PUSHJ   $12,PrintUInt
2H      ADDU    $8,$8,1
        CMP     $255,$8,55
        BN      $255,4F
        SET     $8,0
4H      ADDU    $9,$9,1
        CMP     $255,$9,55
        BN      $255,5F
        SET     $9,0
5H      ADDU    $3,$3,1
        CMP     $255,$3,55
        PBN     $255,SubLp

        LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

PrintHex64 LDA  $1,HexBuf
        LDA     $2,HexDig
        SET     $3,15
1H      AND     $4,$0,#f
        LDBU    $5,$2,$4
        STBU    $5,$1,$3
        SRU     $0,$0,4
        SUB     $3,$3,1
        PBNN    $3,1B
        SET     $4,0
        STBU    $4,$1,16
        SET     $255,$1
        TRAP    0,Fputs,StdOut
        POP     0,0

PrintUInt PUT   rD,0
        LDA     $1,NumBuf+30
        SET     $2,0; STBU $2,$1,1
1H      DIVU    $0,$0,10
        GET     $3,rR; ADDU $3,$3,'0'
        STBU    $3,$1,0; SUBU $1,$1,1
        PBNZ    $0,1B
        ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
