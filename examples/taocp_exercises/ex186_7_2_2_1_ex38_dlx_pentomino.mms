% TAOCP Vol. 4B, Section 7.2.2.1 Exercise 38 [34]
% Pentominoes Exact Tiling of the 3x10 Board via Knuth's Dancing Links (DLX Algorithm X)!
%   Tiles a 3x10 = 30-cell rectangle using the 6 classic free pentominoes {F, I, L, N, P, U}:
%     - 36 primary columns: Cols 1..6 = 6 pieces, Cols 7..36 = 30 board cells (r*10 + c + 7)!
%     - Generates ALL distinct dihedral orientations (rotations & reflections) directly in MMIXAL!
%     - Breaks ALL 4 rectangle symmetries (D2: id, 180-deg, H-flip, V-flip) by restricting chiral
%       piece F to its 2 orbit representatives (tr=0: 0-deg, tr=1: 90-deg) -> 1 UNIQUE tiling!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2.1-38 [34] DLX Pentominoes 3x10 (F,I,L,N,P,U): placements=",0
M1      BYTE    ", unique_sols=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
H       IS      3
W       IS      10
NPcs    IS      6
NCols   IS      36              % 6 pieces + 30 cells
% 6 canonical pentominoes: F, I, L, N, P, U (5 (r,c) pairs each = 10 bytes)
Shapes  BYTE    0,1, 0,2, 1,0, 1,1, 2,1   % 0: F
        BYTE    0,0, 0,1, 0,2, 0,3, 0,4   % 1: I
        BYTE    0,0, 1,0, 2,0, 3,0, 3,1   % 2: L
        BYTE    0,1, 1,1, 2,0, 2,1, 3,0   % 3: N
        BYTE    0,0, 0,1, 1,0, 1,1, 2,0   % 4: P
        BYTE    0,0, 0,2, 1,0, 1,1, 1,2   % 5: U
        LOC     (@+7)&-8
        GREG    @
NextId  OCTA    37
SolCnt  OCTA    0
RowCnt  OCTA    0
CurR    LOC     @+40
CurC    LOC     @+40
SeenO   LOC     @+64
RowCols LOC     @+48
        GREG    @
% 458 placements * 6 + 37 = 2785 nodes -> allocate 3200 TETRAs = 12800 bytes each!
DL      LOC     @+12800
        GREG    @
DR      LOC     @+12800
        GREG    @
DU      LOC     @+12800
        GREG    @
DD      LOC     @+12800
        GREG    @
DC      LOC     @+12800
        GREG    @
DS      LOC     @+160

        LOC     #100
Main    % 1) Init 36 primary column headers (0..36)
        LDA     $0,DL
        LDA     $1,DR
        LDA     $2,DU
        LDA     $3,DD
        LDA     $4,DC
        LDA     $5,DS
        SET     $6,0
        SET     $9,NCols
1H      SL      $7,$6,2
        STT     $6,$2,$7
        STT     $6,$3,$7
        STT     $6,$4,$7
        SET     $8,0
        STT     $8,$5,$7
        SUB     $8,$6,1
        BNN     $8,2F
        SET     $8,$9
2H      STT     $8,$0,$7
        ADD     $8,$6,1
        CMP     $255,$8,$9
        BNP     $255,3F
        SET     $8,0
3H      STT     $8,$1,$7
        ADD     $6,$6,1
        CMP     $255,$6,$9
        BNP     $255,1B

        SET     $6,0
        STO     $6,SolCnt
        STO     $6,RowCnt

        % 2) Generate all unique orientations & valid 3x10 placements for {F, I, L, N, P, U}
        SET     $10,0           % p = 0..5
PieceLp SET     $11,0           % nUniqueOrient = 0
        SET     $12,0           % tr = 0..7
TrLp    % Break full D2 rectangle symmetry on chiral piece 0 ('F'): keep tr=0 (0-deg) & tr=1 (90-deg)!
        BNZ     $10,DoTrF
        CMP     $255,$12,2
        BNN     $255,NxtTr
DoTrF   LDA     $13,Shapes
        MUL     $14,$10,10
        ADD     $13,$13,$14
        LDA     $15,CurR
        LDA     $16,CurC

        SET     $17,99          % minR
        SET     $18,99          % minC
        SET     $19,0           % k = 0..4
PtLp    SL      $20,$19,1
        LDBU    $21,$13,$20
        ADD     $20,$20,1
        LDBU    $22,$13,$20
        AND     $23,$12,4
        BZ      $23,NoFlp
        NEG     $22,0,$22
NoFlp   AND     $23,$12,3
RotLp   BZ      $23,RotDn
        SET     $24,$21
        SET     $21,$22
        NEG     $22,0,$24
        SUB     $23,$23,1
        JMP     RotLp
RotDn   SL      $24,$19,3
        STO     $21,$15,$24
        STO     $22,$16,$24
        CMP     $255,$21,$17
        BNN     $255,4F
        SET     $17,$21
4H      CMP     $255,$22,$18
        BNN     $255,5F
        SET     $18,$22
5H      ADD     $19,$19,1
        CMP     $255,$19,5
        BN      $255,PtLp

        % Normalize & compute 25-bit signature mask
        SET     $19,0           % maxR
        SET     $20,0           % maxC
        SET     $21,0           % sigMask
        SET     $22,0
NormLp  SL      $23,$22,3
        LDO     $24,$15,$23
        SUB     $24,$24,$17
        STO     $24,$15,$23
        CMP     $255,$24,$19
        BNP     $255,6F
        SET     $19,$24
6H      LDO     $25,$16,$23
        SUB     $25,$25,$18
        STO     $25,$16,$23
        CMP     $255,$25,$20
        BNP     $255,7F
        SET     $20,$25
7H      MUL     $26,$24,5
        ADD     $26,$26,$25
        SET     $27,1
        SLU     $27,$27,$26
        OR      $21,$21,$27
        ADD     $22,$22,1
        CMP     $255,$22,5
        BN      $255,NormLp

        % Skip orientations taller than H (3 rows)!
        CMP     $255,$19,H
        BNN     $255,NxtTr

        % Deduplicate sigMask
        LDA     $22,SeenO
        SET     $23,0
DupLp   CMP     $255,$23,$11
        BNN     $255,NewOri
        SL      $24,$23,3
        LDO     $25,$22,$24
        CMP     $255,$25,$21
        BZ      $255,NxtTr
        ADD     $23,$23,1
        JMP     DupLp

NewOri  SL      $24,$11,3
        STO     $21,$22,$24
        ADD     $11,$11,1

        % Emit all valid placements on 3x10 board!
        SET     $23,H
        SUB     $23,$23,1
        SUB     $23,$23,$19     % maxR0 = 2 - maxR
        SET     $24,W
        SUB     $24,$24,1
        SUB     $24,$24,$20     % maxC0 = 9 - maxC
        SET     $25,0
PlR     CMP     $255,$25,$23
        BP      $255,NxtTr
        SET     $26,0
PlC     CMP     $255,$26,$24
        BP      $255,NxtPlR
        LDA     $27,RowCols
        ADD     $28,$10,1
        STO     $28,$27,0       % col 0 = piece p+1
        SET     $29,0
FillC   SL      $30,$29,3
        LDO     $31,$15,$30
        LDO     $32,$16,$30
        ADD     $31,$31,$25
        ADD     $32,$32,$26
        MUL     $31,$31,W
        ADD     $31,$31,$32
        ADD     $31,$31,7       % cell col 7..36
        ADD     $30,$30,8
        STO     $31,$27,$30
        ADD     $29,$29,1
        CMP     $255,$29,5
        BN      $255,FillC
        PUSHJ   $28,AddRow6
        ADD     $26,$26,1
        JMP     PlC
NxtPlR  ADD     $25,$25,1
        JMP     PlR

NxtTr   ADD     $12,$12,1
        CMP     $255,$12,8
        BN      $255,TrLp
        ADD     $10,$10,1
        CMP     $255,$10,NPcs
        BN      $255,PieceLp

        % 3) Run Knuth DLX Algorithm X!
        PUSHJ   $10,Search

        LDO     $10,SolCnt      % 1 UNIQUE 3x10 tiling up to full D2 rectangle symmetries!

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $13,RowCnt
        PUSHJ   $12,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $13,$10
        PUSHJ   $12,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

AddRow6 LDA     $0,RowCols
        LDA     $1,DL
        LDA     $2,DR
        LDA     $3,DU
        LDA     $4,DD
        LDA     $5,DC
        LDA     $6,DS
        LDO     $7,NextId
        ADD     $8,$7,6
        STO     $8,NextId
        LDO     $8,RowCnt
        ADD     $8,$8,1
        STO     $8,RowCnt
        SET     $9,0
1H      ADD     $10,$7,$9
        SL      $11,$10,2
        SUB     $12,$9,1
        BNN     $12,2F
        SET     $12,5
2H      ADD     $12,$7,$12
        STT     $12,$1,$11
        ADD     $13,$9,1
        CMP     $255,$13,6
        BN      $255,3F
        SET     $13,0
3H      ADD     $13,$7,$13
        STT     $13,$2,$11
        SL      $14,$9,3
        LDO     $15,$0,$14
        SL      $16,$15,2
        STT     $15,$5,$11
        LDTU    $17,$3,$16
        SL      $18,$17,2
        STT     $17,$3,$11
        STT     $15,$4,$11
        STT     $10,$4,$18
        STT     $10,$3,$16
        LDTU    $19,$6,$16
        ADD     $19,$19,1
        STT     $19,$6,$16
        ADD     $9,$9,1
        CMP     $255,$9,6
        BN      $255,1B
        POP     0,0

Cover   LDA     $1,DL
        LDA     $2,DR
        LDA     $3,DU
        LDA     $4,DD
        LDA     $5,DC
        LDA     $6,DS
        SL      $7,$0,2
        LDTU    $8,$1,$7
        LDTU    $9,$2,$7
        SL      $10,$8,2
        SL      $11,$9,2
        STT     $9,$2,$10
        STT     $8,$1,$11
        LDTU    $12,$4,$7
CovI    CMP     $255,$12,$0
        BZ      $255,CovEnd
        SL      $13,$12,2
        LDTU    $14,$2,$13
CovJ    CMP     $255,$14,$12
        BZ      $255,CovNI
        SL      $15,$14,2
        LDTU    $16,$3,$15
        LDTU    $17,$4,$15
        SL      $18,$16,2
        SL      $19,$17,2
        STT     $17,$4,$18
        STT     $16,$3,$19
        LDTU    $20,$5,$15
        SL      $20,$20,2
        LDTU    $21,$6,$20
        SUB     $21,$21,1
        STT     $21,$6,$20
        LDTU    $14,$2,$15
        JMP     CovJ
CovNI   LDTU    $12,$4,$13
        JMP     CovI
CovEnd  POP     0,0

Uncover LDA     $1,DL
        LDA     $2,DR
        LDA     $3,DU
        LDA     $4,DD
        LDA     $5,DC
        LDA     $6,DS
        SL      $7,$0,2
        LDTU    $12,$3,$7
UncI    CMP     $255,$12,$0
        BZ      $255,UncEnd
        SL      $13,$12,2
        LDTU    $14,$1,$13
UncJ    CMP     $255,$14,$12
        BZ      $255,UncNI
        SL      $15,$14,2
        LDTU    $20,$5,$15
        SL      $20,$20,2
        LDTU    $21,$6,$20
        ADD     $21,$21,1
        STT     $21,$6,$20
        LDTU    $16,$3,$15
        LDTU    $17,$4,$15
        SL      $18,$16,2
        SL      $19,$17,2
        STT     $14,$4,$18
        STT     $14,$3,$19
        LDTU    $14,$1,$15
        JMP     UncJ
UncNI   LDTU    $12,$3,$13
        JMP     UncI
UncEnd  LDTU    $8,$1,$7
        LDTU    $9,$2,$7
        SL      $10,$8,2
        SL      $11,$9,2
        STT     $0,$2,$10
        STT     $0,$1,$11
        POP     0,0

Search  LDA     $0,DR
        LDTU    $1,$0,0
        BNZ     $1,PickC
        LDO     $2,SolCnt
        ADD     $2,$2,1
        STO     $2,SolCnt
        POP     0,0
PickC   GET     $2,rJ
        LDA     $3,DS
        SET     $4,$1
        SET     $5,9999
        SET     $6,$1
MrvLp   BZ      $6,GotC
        SL      $7,$6,2
        LDTU    $8,$3,$7
        CMP     $255,$8,$5
        BNN     $255,1F
        SET     $5,$8
        SET     $4,$6
        BZ      $5,GotC
1H      LDTU    $6,$0,$7
        JMP     MrvLp
GotC    BZ      $5,SRet
        SET     $7,$4
        PUSHJ   $6,Cover
        LDA     $6,DD
        LDA     $7,DC
        LDA     $8,DL
        SL      $9,$4,2
        LDTU    $10,$6,$9
RLp     CMP     $255,$10,$4
        BZ      $255,EndR
        SL      $11,$10,2
        LDTU    $12,$0,$11
CRLp    CMP     $255,$12,$10
        BZ      $255,RecS
        SL      $13,$12,2
        LDTU    $15,$7,$13
        PUSHJ   $14,Cover
        LDTU    $12,$0,$13
        JMP     CRLp
RecS    PUSHJ   $14,Search
        SL      $11,$10,2
        LDTU    $12,$8,$11
URLp    CMP     $255,$12,$10
        BZ      $255,NxtR
        SL      $13,$12,2
        LDTU    $15,$7,$13
        PUSHJ   $14,Uncover
        LDTU    $12,$8,$13
        JMP     URLp
NxtR    SL      $11,$10,2
        LDTU    $10,$6,$11
        JMP     RLp
EndR    SET     $7,$4
        PUSHJ   $6,Uncover
SRet    PUT     rJ,$2
        POP     0,0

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
