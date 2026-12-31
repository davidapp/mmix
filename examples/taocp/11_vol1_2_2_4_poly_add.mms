% TAOCP Vol. 1, Section 2.2.4 - Program A (Addition of Polynomials in Circular Lists)
% Adds P(x) = 3x^3 + 2x^2 + 1x^1 into Q(x) = 1x^5 + 5x^3 - 2x^2 + 4x^0
% represented as descending-exponent circular linked lists with sentinel EXP = -1.
% Demonstrates merging (3+5=8x^3), insertion (+1x^1), and zero-cancellation deletion
% (2x^2 + (-2x^2) = 0) -> result: 1x^5 + 8x^3 + 1x^1 + 4x^0.

% Node layout (24 bytes): [0]=COEF (signed), [8]=EXP (signed, -1=sentinel), [16]=LINK
COEF    IS      0
EXP     IS      8
LINK    IS      16

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "TAOCP 2.2.4 Program A  P(x)+Q(x) = ",0
SX      BYTE    "x^",0
SPlus   BYTE    " + ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

% Circular list P: PHead -> P3(3,3) -> P2(2,2) -> P1(1,1) -> PHead
        GREG    @
PHead   OCTA    0,-1,P3
P3      OCTA    3,3,P2
P2      OCTA    2,2,P1
P1      OCTA    1,1,PHead

% Circular list Q: QHead -> Q5(1,5) -> Q3(5,3) -> Q2(-2,2) -> Q0(4,0) -> QHead
QHead   OCTA    0,-1,Q5
Q5      OCTA    1,5,Q3
Q3      OCTA    5,3,Q2
Q2      OCTA    -2,2,Q0
Q0      OCTA    4,0,QHead

Pool    LOC     @+192           % free node pool for inserted terms

        LOC     #100
Main    % --- TAOCP Algorithm 2.2.4A: Add P into Q in-place ---
        % P=$0, Q1=$1, Q=$2, AVAIL=$3
        LDA     $0,PHead
        LDO     $0,$0,LINK      % A1: P <- LINK(PHead)
        LDA     $1,QHead        % Q1 <- QHead
        LDO     $2,$1,LINK      % Q  <- LINK(QHead)
        LDA     $3,Pool         % AVAIL pool

A2      LDO     $4,$0,EXP       % EXP(P)
        LDO     $5,$2,EXP       % EXP(Q)
        CMP     $6,$4,$5        % compare EXP(P) vs EXP(Q)
        BZ      $6,A3           % equal exponents -> merge or terminate
        BP      $6,A5           % EXP(P) > EXP(Q) -> insert new node before Q
        % EXP(P) < EXP(Q): advance Q1 <- Q, Q <- LINK(Q)
        SET     $1,$2
        LDO     $2,$2,LINK
        JMP     A2

A3      BN      $4,PrintQ       % EXP(P) == EXP(Q) == -1 -> done!
        LDO     $7,$0,COEF
        LDO     $8,$2,COEF
        ADD     $8,$7,$8        % COEF(Q) <- COEF(P) + COEF(Q)
        BZ      $8,A4           % cancelled to zero -> delete node Q!
        STO     $8,$2,COEF
        LDO     $0,$0,LINK      % P <- LINK(P)
        SET     $1,$2           % Q1 <- Q
        LDO     $2,$2,LINK      % Q <- LINK(Q)
        JMP     A2

A4      % Delete zero term Q from circular list: LINK(Q1) <- LINK(Q)
        LDO     $2,$2,LINK
        STO     $2,$1,LINK
        LDO     $0,$0,LINK      % P <- LINK(P)
        JMP     A2

A5      % Insert copy of P before Q: Q2 = AVAIL
        SET     $9,$3
        ADDU    $3,$3,24
        LDO     $7,$0,COEF
        STO     $7,$9,COEF
        STO     $4,$9,EXP
        STO     $2,$9,LINK      % LINK(Q2) <- Q
        STO     $9,$1,LINK      % LINK(Q1) <- Q2
        SET     $1,$9           % Q1 <- Q2
        LDO     $0,$0,LINK      % P <- LINK(P)
        JMP     A2

% --- Print resulting polynomial Q(x) ---
PrintQ  LDA     $255,Hdr; TRAP 0,Fputs,StdOut
        LDA     $1,QHead
        LDO     $2,$1,LINK
        SET     $10,0           % term index
PrLoop  LDO     $5,$2,EXP
        BN      $5,PrDone
        BZ      $10,1F
        LDA     $255,SPlus; TRAP 0,Fputs,StdOut
1H      ADDU    $10,$10,1
        LDO     $12,$2,COEF
        PUSHJ   $11,PrintUInt
        LDA     $255,SX; TRAP 0,Fputs,StdOut
        SET     $12,$5
        PUSHJ   $11,PrintUInt
        LDO     $2,$2,LINK
        JMP     PrLoop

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
