% TAOCP Vol. 1 Fasc. 1, Section 1.3.2' Exercise 2 [15]
% Simultaneous Minimum & Maximum in 3n/2 - 2 Comparisons (Pairwise Tournament Scan):
%   Compares elements in pairs (a, b): winner goes against curMax, loser against curMin.
%   On Knuth's 16 keys: min = 61, max = 908 in EXACTLY 22 comparisons (vs 30 naive)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.2'-2 [15] MinMax(3n/2-2): min=",0
M1      BYTE    ", max=",0
M2      BYTE    ", cmps=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Keys    OCTA    503,87,512,61,908,170,897,275,653,426,154,509,612,677,765,703
N       IS      16

        LOC     #100
Main    LDA     $0,Keys
        LDO     $1,$0,0         % a = K[0]
        LDO     $2,$0,8         % b = K[1]
        SET     $3,1            % cmps = 1
        CMP     $255,$1,$2
        BNP     $255,1F
        SET     $4,$2           % curMin = b
        SET     $5,$1           % curMax = a
        JMP     2F
1H      SET     $4,$1           % curMin = a
        SET     $5,$2           % curMax = b

2H      SET     $6,2            % i = 2, 4, ..., 14 (7 pairs * 3 cmps = 21 -> total 22!)
3H      CMP     $255,$6,N
        BNN     $255,Done
        SL      $7,$6,3
        LDO     $8,$0,$7        % a
        ADD     $7,$7,8
        LDO     $9,$0,$7        % b
        ADD     $3,$3,3         % 3 comparisons per pair
        CMP     $255,$8,$9
        BNP     $255,4F
        % a > b: lo=b, hi=a
        SET     $10,$9
        SET     $11,$8
        JMP     5F
4H      SET     $10,$8
        SET     $11,$9
5H      CMP     $255,$10,$4
        BNN     $255,6F
        SET     $4,$10
6H      CMP     $255,$11,$5
        BNP     $255,7F
        SET     $5,$11
7H      ADD     $6,$6,2
        JMP     3B

Done    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $7,$4
        PUSHJ   $6,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $7,$5
        PUSHJ   $6,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $7,$3
        PUSHJ   $6,PrintUInt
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
