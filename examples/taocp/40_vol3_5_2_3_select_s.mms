% TAOCP Vol. 3, Section 5.2.3 - Program S (Straight Selection Sort)
% Knuth's exact Algorithm 5.2.3S: for j = N down to 2, finds index i maximizing
% K[1..j] and swaps K[i] <-> K[j], sorting Knuth's 16-key Chapter 5 table.

        LOC     Data_Segment
        GREG    @
N       IS      16
Arr     OCTA    0,503,87,512,61,908,170,897,275,653,426,154,509,612,677,765,703
        GREG    @
Lbl     BYTE    "5.2.3S Selection: ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $0,Arr          % base (1-based)
        SET     $1,N            % S1: j = N down to 2

S2      CMP     $255,$1,2
        BN      $255,Done
        % S2: Find max K[i] over 1 <= i <= j
        SET     $2,$1           % maxIdx i = j
        SLU     $3,$1,3
        LDO     $4,$0,$3        % maxVal = K[j]
        SUB     $5,$1,1         % k = j - 1 down to 1
FindMax SLU     $6,$5,3
        LDO     $7,$0,$6
        CMP     $255,$7,$4
        BNP     $255,1F
        SET     $4,$7           % new maxVal
        SET     $2,$5           % new maxIdx
1H      SUB     $5,$5,1
        PBP     $5,FindMax

        % S3: Exchange K[i] <-> K[j]
        SLU     $8,$2,3
        LDO     $9,$0,$3        % K[j]
        STO     $4,$0,$3        % K[j] <- maxVal
        STO     $9,$0,$8        % K[i] <- old K[j]
        SUB     $1,$1,1
        JMP     S2

Done    LDA     $255,Lbl; TRAP 0,Fputs,StdOut
        SET     $1,1
PrLp    SLU     $3,$1,3
        LDO     $11,$0,$3
        PUSHJ   $10,PrintUInt
        CMP     $255,$1,N
        BZ      $255,PrEnd
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
        ADDU    $1,$1,1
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
