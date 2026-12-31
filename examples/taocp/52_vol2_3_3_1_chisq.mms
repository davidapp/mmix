% TAOCP Vol. 2, Sections 3.4.2 (Algorithm R) & 3.3.1 - Reservoir Sampling & Chi-Sq
% Knuth's famous Algorithm 3.4.2R (Waterman's Reservoir Sampling):
%   Uniformly samples k = 5 items from stream 1..100 in a single O(n) pass using
%   O(k) memory and Knuth's MMIX 64-bit LCG (seed=42) -> [1, 82, 27, 96, 89].
% Also runs a 10-bucket uniformity count of 1000 LCG draws (sum == 1000).

        LOC     Data_Segment
        GREG    @
K       IS      5
N       IS      100
LCG_A   OCTA    6364136223846793005
LCG_C   OCTA    1442695040888963407
Res     OCTA    1,2,3,4,5
Buckets LOC     @+80            % 10 frequency buckets
        GREG    @
S1      BYTE    "3.4.2R Reservoir(k=5, n=100, seed=42): ",0
S2      BYTE    "3.3.1  10-bucket LCG counts (1000 draws): sum=",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDO     $0,LCG_A
        LDO     $1,LCG_C
        SET     $2,42           % seed = 42
        LDA     $3,Res
        SET     $4,6            % t = 6..100
        PUT     rD,0

ResLp   MULU    $2,$2,$0
        ADDU    $2,$2,$1
        DIVU    $5,$2,$4
        GET     $5,rR           % j = X mod t in [0..t-1]
        CMP     $255,$5,K
        BNN     $255,ResNxt
        SLU     $6,$5,3
        STO     $4,$3,$6        % Res[j] <- t
ResNxt  ADDU    $4,$4,1
        CMP     $255,$4,N
        BNP     $255,ResLp

        % Print 5 reservoir samples
        LDA     $255,S1; TRAP 0,Fputs,StdOut
        SET     $4,0
PrR     SLU     $6,$4,3; LDO $8,$3,$6
        PUSHJ   $7,PrintUInt
        ADDU    $4,$4,1
        CMP     $255,$4,K
        BNN     $255,PrREnd
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
        JMP     PrR
PrREnd  LDA     $255,NL; TRAP 0,Fputs,StdOut

        % 10-bucket uniformity tally over 1000 draws
        LDA     $7,Buckets
        SET     $4,0
        SET     $12,1000
BktLp   MULU    $2,$2,$0
        ADDU    $2,$2,$1
        DIVU    $5,$2,10
        GET     $5,rR           % bucket 0..9
        SLU     $6,$5,3
        LDO     $8,$7,$6; ADDU $8,$8,1; STO $8,$7,$6
        ADDU    $4,$4,1
        CMP     $255,$4,$12
        PBN     $255,BktLp

        SET     $9,0            % verify sum of all 10 buckets == 1000
        SET     $4,0
SumLp   SLU     $6,$4,3; LDO $8,$7,$6; ADDU $9,$9,$8
        ADDU    $4,$4,1; CMP $255,$4,10; PBN $255,SumLp

        LDA     $255,S2; TRAP 0,Fputs,StdOut
        SET     $11,$9; PUSHJ $10,PrintUInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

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
