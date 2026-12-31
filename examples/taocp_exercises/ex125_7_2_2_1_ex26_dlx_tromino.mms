% TAOCP Vol. 4B, Section 7.2.2.1 Exercise 26 [30]
% Dancing Links (DLX) Exact L-Tromino Tiling of a Deficient 4x4 Board (Missing Corner (0,0))!
%   Golomb's classic theorem: any 2^n x 2^n board missing 1 square can be tiled by L-trominoes!
%   15 remaining squares (cols 1..15, mapped from cells 1..15 skipping (0,0)=0):
%   Every 2x2 sub-block (9 sub-blocks) yields up to 4 L-tromino orientations (minus those touching (0,0))
%   = 33 valid L-tromino placements (rows of 3 cells each = 99 internal DLX nodes!).
%   Knuth's Algorithm X (DLX) proves the tiling is UNIQUE -> exact count = 1!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2.1-26 [30] DLX L-Tromino (4x4-corner): sols=",0
Mid     BYTE    ", placements=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NCols   IS      15              % cells 1..15 (cell 0 = missing corner (0,0)!)
NextId  OCTA    16
SolCnt  OCTA    0
RowCnt  OCTA    0
        GREG    @
% Parallel DLX arrays (128 nodes * 8B = 1024B each; 16 headers + 99 nodes = 115)
DL      LOC     @+1024
        GREG    @
DR      LOC     @+1024
        GREG    @
DU      LOC     @+1024
        GREG    @
DD      LOC     @+1024
        GREG    @
DC      LOC     @+1024
        GREG    @
DS      LOC     @+160

        LOC     #100
Main    % Initialize primary column ring 0..15
        LDA     $0,DL
        LDA     $1,DR
        LDA     $2,DU
        LDA     $3,DD
        LDA     $4,DC
        LDA     $5,DS
        SET     $6,0
1H      SL      $7,$6,3
        STO     $6,$2,$7
        STO     $6,$3,$7
        STO     $6,$4,$7
        SET     $8,0
        STO     $8,$5,$7
        SUB     $8,$6,1
        BNN     $8,2F
        SET     $8,NCols
2H      STO     $8,$0,$7
        ADD     $8,$6,1
        CMP     $255,$8,NCols
        BNP     $255,3F
        SET     $8,0
3H      STO     $8,$1,$7
        ADD     $6,$6,1
        CMP     $255,$6,NCols
        BNP     $255,1B

        % Enumerate all 9 2x2 blocks (r=0..2, c=0..2): 4 cells {a, b, c, d} = {r*4+c, +1, +4, +5}
        % Each of the 4 L-trominoes omits one cell from {a,b,c,d}; valid iff none of its 3 cells is 0!
        SET     $6,0            % r = 0..2
LoopR   SET     $7,0            % c = 0..2
LoopC   SL      $8,$6,2
        ADD     $8,$8,$7        % a = r*4 + c
        ADD     $9,$8,1         % b = a + 1
        ADD     $10,$8,4        % c = a + 4
        ADD     $11,$8,5        % d = a + 5

        % Orientation 0: omit a -> {b, c, d} (never touches 0!)
        SET     $13,$9
        SET     $14,$10
        SET     $15,$11
        PUSHJ   $12,AddRow3

        % Orientations 1,2,3 include a -> valid only if a != 0!
        BZ      $8,NextC
        % Omit b -> {a, c, d}
        SET     $13,$8
        SET     $14,$10
        SET     $15,$11
        PUSHJ   $12,AddRow3
        % Omit c -> {a, b, d}
        SET     $13,$8
        SET     $14,$9
        SET     $15,$11
        PUSHJ   $12,AddRow3
        % Omit d -> {a, b, c}
        SET     $13,$8
        SET     $14,$9
        SET     $15,$10
        PUSHJ   $12,AddRow3

NextC   ADD     $7,$7,1
        CMP     $255,$7,3
        BN      $255,LoopC
        ADD     $6,$6,1
        CMP     $255,$6,3
        BN      $255,LoopR

        % Run DLX Algorithm X!
        PUSHJ   $6,Search

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $7,SolCnt
        PUSHJ   $6,PrintUInt
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        LDO     $7,RowCnt
        PUSHJ   $6,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% AddRow3($0 = c1, $1 = c2, $2 = c3)
AddRow3 GET     $3,rJ
        LDO     $4,RowCnt
        ADD     $4,$4,1
        STO     $4,RowCnt
        LDO     $4,NextId       % id0
        ADD     $5,$4,1         % id1
        ADD     $6,$4,2         % id2
        ADD     $7,$4,3
        STO     $7,NextId
        LDA     $8,DL
        LDA     $9,DR
        SL      $10,$4,3
        STO     $6,$8,$10       % L[id0] = id2
        STO     $5,$9,$10       % R[id0] = id1
        SL      $10,$5,3
        STO     $4,$8,$10       % L[id1] = id0
        STO     $6,$9,$10       % R[id1] = id2
        SL      $10,$6,3
        STO     $5,$8,$10       % L[id2] = id1
        STO     $4,$9,$10       % R[id2] = id0
        SET     $12,$4
        SET     $13,$0
        PUSHJ   $11,LinkCol
        SET     $12,$5
        SET     $13,$1
        PUSHJ   $11,LinkCol
        SET     $12,$6
        SET     $13,$2
        PUSHJ   $11,LinkCol
        PUT     rJ,$3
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
