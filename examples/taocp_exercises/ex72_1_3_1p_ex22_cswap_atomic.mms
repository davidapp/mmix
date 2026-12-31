% TAOCP Vol. 1 Fasc. 1, Section 1.3.1' Exercise 22 [22]
% Atomic Compare-And-Swap (CSWAP with rP) Lock-Free Primitives:
%   Demonstrates both failing CAS (returns $X=0, loads actual M[A] into rP) and
%   succeeding CAS (stores $X into M[A], sets $X=1), implementing a lock-free
%   atomic fetch-and-add loop and lock-free atomic max update!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.1'-22 [22] CSWAP: fail_ok=",0
M1      BYTE    ", rP_loaded=",0
M2      BYTE    ", atomic_sum=",0
M3      BYTE    ", atomic_max=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Shared  OCTA    100
MaxCell OCTA    42
Inputs  OCTA    15,88,37,99,61
NIn     IS      5

        LOC     #100
Main    LDA     $0,Shared
        % 1) Deliberately failing CSWAP: expect rP=50 != 100 -> $1=0, rP becomes 100
        SET     $1,999
        PUT     rP,50
        CSWAP   $1,$0,0         % fails! $1 <- 0, rP <- 100
        GET     $2,rP           % $2 = 100
        ZSZ     $1,$1,1         % fail_ok = 1 iff $1 == 0

        % 2) Lock-free atomic Fetch-And-Add(+10) repeated 5 times on Shared (100 -> 150)
        SET     $3,5
1H      LDO     $4,$0,0         % expected = Shared
        PUT     rP,$4
        ADD     $5,$4,10        % desired = expected + 10
        CSWAP   $5,$0,0
        BZ      $5,1B           % retry if raced
        SUB     $3,$3,1
        PBNZ    $3,1B
        LDO     $3,$0,0         % $3 = 150

        % 3) Lock-free atomic Max update over Inputs {15, 88, 37, 99, 61} starting at 42
        LDA     $4,MaxCell
        LDA     $5,Inputs
        SET     $6,0
2H      SL      $7,$6,3
        LDO     $8,$5,$7        % candidate
3H      LDO     $9,$4,0         % curMax
        CMP     $255,$8,$9
        BNP     $255,4F         % candidate <= curMax -> done
        PUT     rP,$9
        SET     $10,$8
        CSWAP   $10,$4,0
        BZ      $10,3B
4H      ADD     $6,$6,1
        CMP     $255,$6,NIn
        BN      $255,2B
        LDO     $4,$4,0         % $4 = 99

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $6,$1
        PUSHJ   $5,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $6,$2
        PUSHJ   $5,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $6,$3
        PUSHJ   $5,PrintUInt
        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        SET     $6,$4
        PUSHJ   $5,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

PrintUInt PUT   rD,0
        LDA     $1,NumBuf+30
        SET     $2,0
        STBU    $2,$1,1
1H      DIVU    $0,$0,10
        GET     $3,rR
        ADDU    $3,$3,'0'
        STBU    $3,$1,0
        SUBU    $1,$1,1
        PBNZ    $0,1B
        ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
