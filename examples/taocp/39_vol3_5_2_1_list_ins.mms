% TAOCP Vol. 3, Section 5.2.1 - Program L (List Insertion Sort)
% Sorts Knuth's 16-key Chapter 5 table purely by relinking LINK[0..16] without
% moving a single data record! Traverses sorted chain starting from LINK[0].

        LOC     Data_Segment
        GREG    @
N       IS      16
Key     OCTA    0,503,87,512,61,908,170,897,275,653,426,154,509,612,677,765,703
        GREG    @
Link    LOC     @+136           % LINK[0..16] (17 octas)
        GREG    @
Lbl     BYTE    "5.2.1L ListIns  : ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $0,Key          % base of Key[1..N]
        LDA     $1,Link         % base of Link[0..N]

        % L1: LINK[0] <- N, LINK[N] <- 0, j <- N - 1
        SET     $2,N
        STO     $2,$1,0         % LINK[0] = N
        SLU     $3,$2,3
        SET     $255,0
        STO     $255,$1,$3      % LINK[N] = 0
        SUB     $2,$2,1         % j = N - 1 down to 1

L2      BZ      $2,PrintList
        SET     $3,0            % p <- 0 (prev)
        LDO     $4,$1,0         % q <- LINK[0]
        SLU     $5,$2,3
        LDO     $6,$0,$5        % K <- Key[j]
L3      SLU     $7,$4,3
        LDO     $8,$0,$7        % Key[q]
        CMP     $255,$6,$8      % if K <= Key[q] -> insert between p and q!
        BNP     $255,L5
        SET     $3,$4           % L4: p <- q
        LDO     $4,$1,$7        % q <- LINK[q]
        PBNZ    $4,L3
L5      SLU     $9,$3,3         % L5: LINK[p] <- j, LINK[j] <- q
        STO     $2,$1,$9
        STO     $4,$1,$5
        SUB     $2,$2,1
        JMP     L2

PrintList LDA   $255,Lbl; TRAP 0,Fputs,StdOut
        LDO     $4,$1,0         % follow LINK[0]
        SET     $10,0
PrLp    BZ      $4,PrDone
        BZ      $10,1F
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
1H      ADDU    $10,$10,1
        SLU     $7,$4,3
        LDO     $12,$0,$7
        PUSHJ   $11,PrintUInt
        LDO     $4,$1,$7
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
