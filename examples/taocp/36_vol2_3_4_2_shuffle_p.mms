% TAOCP Vol. 2, Section 3.4.2 - Algorithm P (Fisher-Yates / Knuth Shuffle)
% Shuffles X[0..9] = [1..10] in-place using Knuth's MMIX 64-bit LCG (seed=12345).
% Exact deterministic output: 2 8 4 10 1 3 5 7 6 9

        LOC     Data_Segment
        GREG    @
N       IS      10
LCG_A   OCTA    6364136223846793005
LCG_C   OCTA    1442695040888963407
Seed    OCTA    12345
Arr     OCTA    1,2,3,4,5,6,7,8,9,10
        GREG    @
Hdr     BYTE    "3.4.2P Knuth Shuffle(seed=12345): ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $0,Arr
        LDO     $1,LCG_A
        LDO     $2,LCG_C
        LDO     $3,Seed         % PRNG state X
        SET     $4,N-1          % P1: j = N-1 down to 1
        PUT     rD,0

P2      MULU    $3,$3,$1        % P2: generate next uniform 64-bit integer
        ADDU    $3,$3,$2
        ADDU    $5,$4,1         % j + 1
        DIVU    $6,$3,$5
        GET     $6,rR           % P3: k = X mod (j + 1) in [0..j]
        SLU     $7,$4,3; LDO $8,$0,$7    % Arr[j]
        SLU     $9,$6,3; LDO $10,$0,$9   % Arr[k]
        STO     $10,$0,$7       % P4: swap Arr[j] <-> Arr[k]
        STO     $8,$0,$9
        SUB     $4,$4,1         % P5: j <- j - 1
        PBP     $4,P2

        LDA     $255,Hdr; TRAP 0,Fputs,StdOut
        SET     $4,0
PrLp    SLU     $7,$4,3; LDO $9,$0,$7
        PUSHJ   $8,PrintUInt
        ADDU    $4,$4,1
        CMP     $255,$4,N
        BNN     $255,PrDone
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
        JMP     PrLp
PrDone  LDA     $255,NL; TRAP 0,Fputs,StdOut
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
