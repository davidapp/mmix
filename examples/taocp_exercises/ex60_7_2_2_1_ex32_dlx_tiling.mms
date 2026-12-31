% TAOCP Vol. 4B, Section 7.2.2.1 Exercise 32 [30]
% Dancing Links (DLX) Exact Domino Tiling Counter:
%   Builds exact-cover incidence matrix for tiling an R x C board with 1x2 dominoes
%   (every cell is a primary column, every horizontal/vertical adjacent pair is a row):
%     1) 2 x 5 board (10 cells, 13 domino placements) -> F_6 = 8 exact tilings!
%     2) 3 x 4 board (12 cells, 17 domino placements) -> 11 exact tilings!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2.1-32 [30] DLX Domino Tiling: 2x5=",0
Mid     BYTE    ", 3x4=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NextId  OCTA    0
SolCnt  OCTA    0
        GREG    @
% Parallel DLX node arrays (64 nodes * 8 bytes = 512 bytes each; max 13 + 34 = 47 nodes)
DL      LOC     @+512
        GREG    @
DR      LOC     @+512
        GREG    @
DU      LOC     @+512
        GREG    @
DD      LOC     @+512
        GREG    @
DC      LOC     @+512
        GREG    @
DS      LOC     @+128

        LOC     #100
Main    % 1) Count 2 x 5 domino tilings (expect 8)
        SET     $1,2
        SET     $2,5
        PUSHJ   $0,CountTiling  % $0 = 8

        % 2) Count 3 x 4 domino tilings (expect 11)
        SET     $2,3
        SET     $3,4
        PUSHJ   $1,CountTiling  % $1 = 11

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $3,$0
        PUSHJ   $2,PrintUInt
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        SET     $3,$1
        PUSHJ   $2,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% CountTiling($0 = R, $1 = C) -> $0 = exact number of domino tilings via DLX
CountTiling GET $2,rJ
        MUL     $3,$0,$1        % NCols = R * C
        ADD     $4,$3,1
        STO     $4,NextId
        SET     $4,0
        STO     $4,SolCnt

        % Initialize header ring 0..NCols
        LDA     $4,DL
        LDA     $5,DR
        LDA     $6,DU
        LDA     $7,DD
        LDA     $8,DC
        LDA     $9,DS
        SET     $10,0
1H      SL      $11,$10,3
        STO     $10,$6,$11      % U[c] = c
        STO     $10,$7,$11      % D[c] = c
        STO     $10,$8,$11      % C[c] = c
        SET     $12,0
        STO     $12,$9,$11      % S[c] = 0
        SUB     $12,$10,1
        BNN     $12,2F
        SET     $12,$3
2H      STO     $12,$4,$11      % L[c]
        ADD     $12,$10,1
        CMP     $255,$12,$3
        BNP     $255,3F
        SET     $12,0
3H      STO     $12,$5,$11      % R[c]
        ADD     $10,$10,1
        CMP     $255,$10,$3
        BNP     $255,1B

        % Add horizontal domino rows: (r, c) & (r, c+1) for r=0..R-1, c=0..C-2
        SET     $10,0           % r
HR      SET     $11,0           % c
HC      ADD     $12,$11,1
        CMP     $255,$12,$1
        BNN     $255,NextHR
        MUL     $14,$10,$1
        ADD     $14,$14,$11
        ADD     $14,$14,1       % col1 = r*C + c + 1
        ADD     $15,$14,1       % col2 = r*C + (c+1) + 1
        PUSHJ   $13,AddRow2
        ADD     $11,$11,1
        JMP     HC
NextHR  ADD     $10,$10,1
        CMP     $255,$10,$0
        BN      $255,HR

        % Add vertical domino rows: (r, c) & (r+1, c) for r=0..R-2, c=0..C-1
        SET     $10,0           % r
VR      ADD     $12,$10,1
        CMP     $255,$12,$0
        BNN     $255,RunDLX
        SET     $11,0           % c
VC      MUL     $14,$10,$1
        ADD     $14,$14,$11
        ADD     $14,$14,1       % col1 = r*C + c + 1
        ADD     $15,$14,$1      % col2 = (r+1)*C + c + 1
        PUSHJ   $13,AddRow2
        ADD     $11,$11,1
        CMP     $255,$11,$1
        BN      $255,VC
        ADD     $10,$10,1
        JMP     VR

RunDLX  PUSHJ   $13,Search
        LDO     $0,SolCnt
        PUT     rJ,$2
        POP     1,0

% AddRow2($0 = c1, $1 = c2)
AddRow2 GET     $2,rJ
        LDO     $3,NextId       % id0
        ADD     $4,$3,1         % id1
        ADD     $5,$3,2
        STO     $5,NextId
        LDA     $6,DL
        LDA     $7,DR
        SL      $8,$3,3
        STO     $4,$6,$8        % L[id0] = id1
        STO     $4,$7,$8        % R[id0] = id1
        SL      $8,$4,3
        STO     $3,$6,$8        % L[id1] = id0
        STO     $3,$7,$8        % R[id1] = id0
        SET     $10,$3
        SET     $11,$0
        PUSHJ   $9,LinkCol
        SET     $10,$4
        SET     $11,$1
        PUSHJ   $9,LinkCol
        PUT     rJ,$2
        POP     0,0

LinkCol LDA     $2,DU
        LDA     $3,DD
        LDA     $4,DC
        LDA     $5,DS
        SL      $6,$0,3
        SL      $7,$1,3
        LDO     $8,$2,$7
        SL      $9,$8,3
        STO     $1,$4,$6
        STO     $8,$2,$6
        STO     $1,$3,$6
        STO     $0,$3,$9
        STO     $0,$2,$7
        LDO     $10,$5,$7
        ADD     $10,$10,1
        STO     $10,$5,$7
        POP     0,0

Cover   LDA     $1,DL
        LDA     $2,DR
        LDA     $3,DU
        LDA     $4,DD
        LDA     $5,DC
        LDA     $6,DS
        SL      $7,$0,3
        LDO     $8,$1,$7
        LDO     $9,$2,$7
        SL      $10,$9,3
        STO     $8,$1,$10
        SL      $10,$8,3
        STO     $9,$2,$10
        LDO     $11,$4,$7
1H      CMP     $255,$11,$0
        BZ      $255,CovDone
        SL      $12,$11,3
        LDO     $13,$2,$12
2H      CMP     $255,$13,$11
        BZ      $255,3F
        SL      $14,$13,3
        LDO     $15,$3,$14
        LDO     $16,$4,$14
        LDO     $17,$5,$14
        SL      $18,$15,3
        STO     $16,$4,$18
        SL      $18,$16,3
        STO     $15,$3,$18
        SL      $18,$17,3
        LDO     $19,$6,$18
        SUB     $19,$19,1
        STO     $19,$6,$18
        LDO     $13,$2,$14
        JMP     2B
3H      LDO     $11,$4,$12
        JMP     1B
CovDone POP     0,0

Uncover LDA     $1,DL
        LDA     $2,DR
        LDA     $3,DU
        LDA     $4,DD
        LDA     $5,DC
        LDA     $6,DS
        SL      $7,$0,3
        LDO     $11,$3,$7
1H      CMP     $255,$11,$0
        BZ      $255,UncDone
        SL      $12,$11,3
        LDO     $13,$1,$12
2H      CMP     $255,$13,$11
        BZ      $255,3F
        SL      $14,$13,3
        LDO     $15,$3,$14
        LDO     $16,$4,$14
        LDO     $17,$5,$14
        SL      $18,$17,3
        LDO     $19,$6,$18
        ADD     $19,$19,1
        STO     $19,$6,$18
        SL      $18,$16,3
        STO     $13,$3,$18
        SL      $18,$15,3
        STO     $13,$4,$18
        LDO     $13,$1,$14
        JMP     2B
3H      LDO     $11,$3,$12
        JMP     1B
UncDone LDO     $8,$1,$7
        LDO     $9,$2,$7
        SL      $10,$9,3
        STO     $0,$1,$10
        SL      $10,$8,3
        STO     $0,$2,$10
        POP     0,0

Search  LDA     $0,DR
        LDO     $1,$0,0
        BNZ     $1,SCont
        LDO     $2,SolCnt
        ADD     $2,$2,1
        STO     $2,SolCnt
        POP     0,0
SCont   GET     $2,rJ
        LDA     $3,DS
        LDA     $4,DD
        LDA     $5,DC
        LDA     $6,DL
        SET     $7,$1
        SL      $8,$7,3
        LDO     $9,$3,$8
        LDO     $10,$0,$8
PickLp  BZ      $10,Picked
        SL      $11,$10,3
        LDO     $12,$3,$11
        CMP     $255,$12,$9
        BNN     $255,PickNxt
        SET     $9,$12
        SET     $7,$10
PickNxt LDO     $10,$0,$11
        JMP     PickLp
Picked  BZ      $9,SRet
        SET     $11,$7
        PUSHJ   $10,Cover
        SL      $8,$7,3
        LDO     $9,$4,$8
RowLp   CMP     $255,$9,$7
        BZ      $255,UnCovC
        SL      $10,$9,3
        LDO     $11,$0,$10
CovRow  CMP     $255,$11,$9
        BZ      $255,RecX
        SL      $12,$11,3
        LDO     $14,$5,$12
        PUSHJ   $13,Cover
        LDO     $11,$0,$12
        JMP     CovRow
RecX    PUSHJ   $13,Search
        SL      $10,$9,3
        LDO     $11,$6,$10
UncRow  CMP     $255,$11,$9
        BZ      $255,NextR
        SL      $12,$11,3
        LDO     $14,$5,$12
        PUSHJ   $13,Uncover
        LDO     $11,$6,$12
        JMP     UncRow
NextR   SL      $10,$9,3
        LDO     $9,$4,$10
        JMP     RowLp
UnCovC  SET     $11,$7
        PUSHJ   $10,Uncover
SRet    PUT     rJ,$2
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
