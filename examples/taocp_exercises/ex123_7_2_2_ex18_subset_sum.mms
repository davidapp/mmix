% TAOCP Vol. 4B, Section 7.2.2 Exercise 18 [24]
% Branch-and-Bound Subset-Sum Counter with Suffix-Sum Cutoff Pruning:
%   Set S = {3, 5, 7, 11, 13, 17, 19, 23, 29, 31} (10 primes, sorted descending for fast cutoff),
%   Target = 50. Prunes immediately whenever curSum > Target OR curSum + suffixSum[i] < Target!
%   Reports exact subset count, pruned branches, and lexicographically first solution!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2-18 [24] Subset-Sum(target=50): sols=",0
M1      BYTE    ", pruned=",0
M2      BYTE    ", first=[",0
Sp      BYTE    " ",0
End     BYTE    "]",10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
N       IS      10
Target  IS      50
% Sorted descending for maximal pruning efficiency
Weights OCTA    31,29,23,19,17,13,11,7,5,3
Suffix  LOC     @+88            % Suffix[i] = sum_{k=i..9} Weights[k], Suffix[10] = 0
        GREG    @
Pick    LOC     @+80
First   LOC     @+80
FirstN  OCTA    0
SolCnt  OCTA    0
Pruned  OCTA    0

        LOC     #100
Main    % Build suffix sums Suffix[10]=0, Suffix[i]=Weights[i]+Suffix[i+1]
        LDA     $0,Weights
        LDA     $1,Suffix
        SET     $2,0
        STO     $2,$1,80        % Suffix[10] = 0
        SET     $3,9
1H      SL      $4,$3,3
        LDO     $5,$0,$4
        ADD     $2,$2,$5
        STO     $2,$1,$4
        SUB     $3,$3,1
        BNN     $3,1B

        SET     $2,0
        STO     $2,SolCnt
        STO     $2,Pruned
        STO     $2,FirstN

        SET     $3,0            % idx = 0
        SET     $4,0            % curSum = 0
        SET     $5,0            % curLen = 0
        PUSHJ   $2,SubBT

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $3,SolCnt
        PUSHJ   $2,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        LDO     $3,Pruned
        PUSHJ   $2,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut

        LDA     $2,First
        LDO     $3,FirstN
        SET     $4,0
2H      BZ      $4,3F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
3H      SL      $5,$4,3
        LDO     $7,$2,$5
        PUSHJ   $6,PrintUInt
        ADD     $4,$4,1
        CMP     $255,$4,$3
        BN      $255,2B

        LDA     $255,End
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% SubBT($0 = idx, $1 = curSum, $2 = curLen)
SubBT   CMP     $255,$1,Target
        BNZ     $255,NotHit
        % Hit target!
        LDO     $3,SolCnt
        ADD     $4,$3,1
        STO     $4,SolCnt
        BNZ     $3,SBRet
        STO     $2,FirstN
        LDA     $4,Pick
        LDA     $5,First
        SET     $6,0
1H      CMP     $255,$6,$2
        BNN     $255,SBRet
        SL      $7,$6,3
        LDO     $8,$4,$7
        STO     $8,$5,$7
        ADD     $6,$6,1
        JMP     1B
SBRet   POP     0,0

NotHit  CMP     $255,$1,Target
        BP      $255,DoPrune
        CMP     $255,$0,N
        BNN     $255,SBRet
        LDA     $3,Suffix
        SL      $4,$0,3
        LDO     $5,$3,$4        % remaining sum
        ADD     $5,$1,$5
        CMP     $255,$5,Target
        BNN     $255,Branch
DoPrune LDO     $6,Pruned
        ADD     $6,$6,1
        STO     $6,Pruned
        POP     0,0

Branch  GET     $3,rJ
        LDA     $4,Weights
        LDA     $5,Pick
        SL      $6,$0,3
        LDO     $7,$4,$6        % w = Weights[idx]
        % Branch 1: include w
        SL      $8,$2,3
        STO     $7,$5,$8        % Pick[curLen] = w
        ADD     $10,$0,1
        ADD     $11,$1,$7
        ADD     $12,$2,1
        PUSHJ   $9,SubBT
        % Branch 2: exclude w
        ADD     $10,$0,1
        SET     $11,$1
        SET     $12,$2
        PUSHJ   $9,SubBT
        PUT     rJ,$3
        POP     0,0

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
