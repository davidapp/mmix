% TAOCP Vol. 3, Section 5.2 - Program C (Sorting by Comparison Counting)
% Knuth's classic Algorithm 5.2C: compares all pairs (i, j) with i > j,
% increments COUNT[i] or COUNT[j] for the larger key, then places each key
% directly at Out[COUNT[k]] in a single scatter pass!

        LOC     Data_Segment
        GREG    @
N       IS      16
Key     OCTA    0,503,87,512,61,908,170,897,275,653,426,154,509,612,677,765,703
        GREG    @
Cnt     LOC     @+136           % COUNT[0..16] (initialized 0)
        GREG    @
Out     LOC     @+136           % Output sorted table Out[0..15]
        GREG    @
Lbl     BYTE    "5.2C  CompCount : ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $0,Key
        LDA     $1,Cnt
        LDA     $2,Out

        % C2: Loop i = N down to 2, j = i-1 down to 1
        SET     $3,N            % i
C2      CMP     $255,$3,2
        BN      $255,Scatter
        SLU     $4,$3,3
        LDO     $5,$0,$4        % K[i]
        SUB     $6,$3,1         % j = i - 1
C3      SLU     $7,$6,3
        LDO     $8,$0,$7        % K[j]
        CMP     $255,$5,$8      % if K[i] < K[j] -> COUNT[j]++, else COUNT[i]++
        BN      $255,IncJ
        LDO     $9,$1,$4; ADDU $9,$9,1; STO $9,$1,$4
        JMP     C3Nxt
IncJ    LDO     $9,$1,$7; ADDU $9,$9,1; STO $9,$1,$7
C3Nxt   SUB     $6,$6,1
        PBP     $6,C3
        SUB     $3,$3,1
        JMP     C2

        % Scatter Key[k] directly into Out[COUNT[k]]
Scatter SET     $3,1
ScLp    SLU     $4,$3,3
        LDO     $5,$0,$4        % Key[k]
        LDO     $6,$1,$4        % pos = COUNT[k] (0..N-1)
        SLU     $6,$6,3
        STO     $5,$2,$6        % Out[pos] <- Key[k]
        ADDU    $3,$3,1
        CMP     $255,$3,N
        BNP     $255,ScLp

        LDA     $255,Lbl; TRAP 0,Fputs,StdOut
        SET     $3,0
PrLp    SLU     $4,$3,3; LDO $11,$2,$4
        PUSHJ   $10,PrintUInt
        ADDU    $3,$3,1
        CMP     $255,$3,N
        BNN     $255,PrEnd
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
        JMP     PrLp
PrEnd   LDA     $255,NL; TRAP 0,Fputs,StdOut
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
