% TAOCP Vol. 2, Section 3.3.2 Algorithm G & P / Exercise 4 [24]
% Empirical Randomness Testing Suite: Knuth's Gap Test & 5-Tuple Poker Test on MMIX LCG!
%   1) Gap Test (alpha=0, beta=0.5 on uniform u in [0,1000)): collects 200 gaps of lengths r=0,1,2,3,4+
%      Expected theoretical counts for p=1/2: 100, 50, 25, 12.5, 12.5!
%   2) Poker Test (5-tuple of d=10 digits, 200 hands): counts distinct digit counts k=1..5
%      (r=5 all diff ~30.24%, r=4 one pair ~50.40%, r=3 two pair/3K ~18.0%, r<=2 ~1.36%)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 3.3.2-4 [24] Gap(200)=[",0
M1      BYTE    "] | Poker(200, d1..5)=[",0
End     BYTE    "]",10,0
Sp      BYTE    " ",0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% MMIX standard LCG: X_{n+1} = a * X_n + c (mod 2^64)
LcgA    OCTA    #5851F42D4C957F2D
LcgC    OCTA    #14057B7EF767814F
Seed    OCTA    314159265
        GREG    @
GapCnt  OCTA    0,0,0,0,0       % r = 0, 1, 2, 3, >=4
PkrCnt  OCTA    0,0,0,0,0       % distinct digits k = 1, 2, 3, 4, 5

        LOC     #100
Main    % 1) Gap Test: collect 200 gaps for u in [0, 0.5) (top bit == 0!)
        LDA     $0,GapCnt
        SET     $1,0            % gaps collected
GapLp   SET     $2,0            % gap length r = 0
1H      PUSHJ   $3,NextRand     % $3 = 64-bit unsigned random
        SRU     $4,$3,63        % 0 if in [0, 0.5), 1 if in [0.5, 1)
        BZ      $4,HitGap
        ADD     $2,$2,1
        JMP     1B
HitGap  CMP     $255,$2,4
        BNP     $255,2F
        SET     $2,4            % clamp >=4 into bucket 4
2H      SL      $5,$2,3
        LDO     $6,$0,$5
        ADD     $6,$6,1
        STO     $6,$0,$5
        ADD     $1,$1,1
        CMP     $255,$1,200
        BN      $255,GapLp

        % 2) Poker Test: 200 hands of 5 digits in 0..9; count distinct digits via 10-bit mask + SADD!
        LDA     $1,PkrCnt
        SET     $2,0            % hand = 0..199
PkrLp   SET     $3,0            % 10-bit distinct mask
        SET     $4,0            % card = 0..4
3H      PUSHJ   $5,NextRand
        SRU     $5,$5,32        % upper 32 bits (best quality of LCG!)
        DIVU    $6,$5,10
        GET     $6,rR           % digit 0..9
        SET     $7,1
        SLU     $7,$7,$6
        OR      $3,$3,$7
        ADD     $4,$4,1
        CMP     $255,$4,5
        BN      $255,3B
        SADD    $8,$3,0         % distinct count in 1..5!
        SUB     $8,$8,1         % bucket 0..4
        SL      $8,$8,3
        LDO     $9,$1,$8
        ADD     $9,$9,1
        STO     $9,$1,$8
        ADD     $2,$2,1
        CMP     $255,$2,200
        BN      $255,PkrLp

        % Print results
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $2,0
4H      BZ      $2,5F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
5H      SL      $3,$2,3
        LDO     $5,$0,$3
        PUSHJ   $4,PrintUInt
        ADD     $2,$2,1
        CMP     $255,$2,5
        BN      $255,4B

        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $2,0
6H      BZ      $2,7F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
7H      SL      $3,$2,3
        LDO     $5,$1,$3
        PUSHJ   $4,PrintUInt
        ADD     $2,$2,1
        CMP     $255,$2,5
        BN      $255,6B

        LDA     $255,End
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

NextRand LDO    $0,Seed
        LDO     $1,LcgA
        LDO     $2,LcgC
        MULU    $0,$0,$1
        ADDU    $0,$0,$2
        STO     $0,Seed
        POP     1,0

PrintUInt LDA   $1,NumBuf
        ADD     $2,$1,31
        SET     $3,0
        STB     $3,$2,0
1H      DIVU    $0,$0,10
        GET     $4,rR
        ADD     $4,$4,'0'
        SUB     $2,$2,1
        STB     $4,$2,0
        BNZ     $0,1B
        SET     $255,$2
        TRAP    0,Fputs,StdOut
        POP     0,0
