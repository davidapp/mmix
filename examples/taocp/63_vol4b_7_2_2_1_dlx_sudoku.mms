% TAOCP Vol. 4B, Section 7.2.2.1 - Dancing Links (DLX) Applied to 4x4 Sudoku!
% Encodes a 4x4 Sudoku puzzle into a 64-column Exact Cover matrix:
%   Cols 1..16  : Cell(r,c) filled      Cols 17..32 : Row r has digit d
%   Cols 33..48 : Col c has digit d     Cols 49..64 : 2x2 Box b has digit d
% Puzzle clues:  1 . . 4 / . 4 . 2 / 2 . . . / . 3 . 1
% Solved via Knuth's 4-way toroidal DLX (Cover/Uncover/MRV):
%   1 2 3 4 / 3 4 1 2 / 2 1 4 3 / 4 3 2 1

LEFT    IS      0
RIGHT   IS      8
UP      IS      16
DOWN    IS      24
COL     IS      32
AUX     IS      40
NSZ     IS      48
NCOLS   IS      64

        LOC     Data_Segment
        GREG    @
% 4x4 Sudoku clues (0 = blank)
Clues   BYTE    1,0,0,4
        BYTE    0,4,0,2
        BYTE    2,0,0,0
        BYTE    0,3,0,1
Grid    LOC     @+16            % solved 4x4 grid (bytes 1..4)
Hdr     BYTE    "7.2.2.1 DLX 4x4 Sudoku (sols=",0
Hdr2    BYTE    "):",10,0
Sp      BYTE    " ",0
NL      BYTE    10,0
DigBuf  BYTE    "0",0
        LOC     (@+7)&-8
        GREG    @
SolCnt  OCTA    0
SolPath LOC     @+128           % 16 chosen rowCodes = (r<<4)|(c<<2)|(d-1)
Avail   OCTA    Nodes+65*NSZ    % Nodes[0]=Root, Nodes[1..64]=Cols, Nodes[65..]=Items
        LOC     (@+7)&-8
        GREG    @
Nodes   LOC     @+12288         % 256 nodes x 48 bytes

        LOC     #100
Main    % --- 1. Initialize Root (Nodes[0]) and 64 Column Headers (Nodes[1..64]) ---
        LDA     $0,Nodes
        SET     $1,0            % i = 0..64
InitH   MUL     $2,$1,NSZ; ADDU $3,$0,$2
        BNZ     $1,1F
        SET     $4,NCOLS; JMP 2F
1H      SUB     $4,$1,1
2H      MUL     $4,$4,NSZ; ADDU $4,$0,$4
        CMP     $255,$1,NCOLS
        BNZ     $255,3F
        SET     $5,0; JMP 4F
3H      ADDU    $5,$1,1
4H      MUL     $5,$5,NSZ; ADDU $5,$0,$5
        STO     $4,$3,LEFT; STO $5,$3,RIGHT
        STO     $3,$3,UP;   STO $3,$3,DOWN; STO $3,$3,COL
        SET     $255,0; STO $255,$3,AUX
        ADDU    $1,$1,1
        CMP     $255,$1,NCOLS+1
        PBN     $255,InitH

        % --- 2. Build Exact Cover rows for every allowed (r, c, d) ---
        LDA     $1,Clues
        SET     $2,0            % r = 0..3
LpR     SET     $3,0            % c = 0..3
LpC     SLU     $4,$2,2; ADDU $4,$4,$3
        LDBU    $5,$1,$4        % clue = Clues[4*r + c]
        SET     $6,1            % d = 1..4
LpD     BZ      $5,AddOpt       % blank -> allow all d=1..4
        CMP     $255,$5,$6      % clue -> allow ONLY d == clue
        BNZ     $255,NxtD
AddOpt  SET     $8,$2; SET $9,$3; SET $10,$6
        PUSHJ   $7,AddRow4
NxtD    ADDU    $6,$6,1; CMP $255,$6,4; BNP $255,LpD
        ADDU    $3,$3,1; CMP $255,$3,4; PBN $255,LpC
        ADDU    $2,$2,1; CMP $255,$2,4; PBN $255,LpR

        % --- 3. Solve with Knuth DLX Search(0) ---
        SET     $2,0; PUSHJ $1,Search

        % --- 4. Print solved 4x4 Sudoku grid ---
        LDA     $255,Hdr; TRAP 0,Fputs,StdOut
        LDO     $2,SolCnt; ADDU $2,$2,'0'
        LDA     $3,DigBuf; STBU $2,$3,0
        SET     $255,$3; TRAP 0,Fputs,StdOut
        LDA     $255,Hdr2; TRAP 0,Fputs,StdOut

        LDA     $4,Grid
        SET     $2,0            % r = 0..3
PrR     SET     $3,0            % c = 0..3
PrC     SLU     $5,$2,2; ADDU $5,$5,$3
        LDBU    $6,$4,$5; ADDU $6,$6,'0'
        LDA     $7,DigBuf; STBU $6,$7,0
        SET     $255,$7; TRAP 0,Fputs,StdOut
        ADDU    $3,$3,1; CMP $255,$3,4; BNN $255,PrRNl
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
        JMP     PrC
PrRNl   LDA     $255,NL; TRAP 0,Fputs,StdOut
        ADDU    $2,$2,1; CMP $255,$2,4; PBN $255,PrR
        SET     $255,0
        TRAP    0,Halt,0

% AddRow4($0=r, $1=c, $2=d): appends a 4-item DLX row for placing digit d at (r,c)
AddRow4 LDA     $3,Nodes
        SUB     $4,$2,1         % d0 = d - 1 (0..3)
        % rowCode = (r << 4) | (c << 2) | d0
        SLU     $5,$0,4; SLU $6,$1,2; OR $5,$5,$6; OR $5,$5,$4
        % Compute the 4 constraint column indices (1..64):
        % col1 = 1 + 4*r + c
        SLU     $7,$0,2; ADDU $7,$7,$1; ADDU $7,$7,1
        % col2 = 17 + 4*r + d0
        SLU     $8,$0,2; ADDU $8,$8,$4; ADDU $8,$8,17
        % col3 = 33 + 4*c + d0
        SLU     $9,$1,2; ADDU $9,$9,$4; ADDU $9,$9,33
        % box b = (r/2)*2 + (c/2), col4 = 49 + 4*b + d0
        AND     $10,$0,2; SRU $11,$1,1; ADDU $10,$10,$11
        SLU     $10,$10,2; ADDU $10,$10,$4; ADDU $10,$10,49

        % Allocate 4 contiguous nodes N0, N1, N2, N3
        LDO     $12,Avail
        ADDU    $13,$12,NSZ
        ADDU    $14,$13,NSZ
        ADDU    $15,$14,NSZ
        ADDU    $16,$15,NSZ; STO $16,Avail

        % Link horizontal 4-cycle N0 <-> N1 <-> N2 <-> N3 <-> N0
        STO     $15,$12,LEFT; STO $13,$12,RIGHT
        STO     $12,$13,LEFT; STO $14,$13,RIGHT
        STO     $13,$14,LEFT; STO $15,$14,RIGHT
        STO     $14,$15,LEFT; STO $12,$15,RIGHT

        % Link each of N0..N3 vertically into its column header
        SET     $17,$12; SET $18,$7;  JMP Link1
L1Ret   SET     $17,$13; SET $18,$8;  JMP Link2
L2Ret   SET     $17,$14; SET $18,$9;  JMP Link3
L3Ret   SET     $17,$15; SET $18,$10; JMP Link4

Link1   MUL     $19,$18,NSZ; ADDU $19,$3,$19
        STO     $19,$17,COL; STO $5,$17,AUX
        LDO     $20,$19,UP; STO $20,$17,UP; STO $19,$17,DOWN
        STO     $17,$20,DOWN; STO $17,$19,UP
        LDO     $21,$19,AUX; ADDU $21,$21,1; STO $21,$19,AUX
        JMP     L1Ret
Link2   MUL     $19,$18,NSZ; ADDU $19,$3,$19
        STO     $19,$17,COL; STO $5,$17,AUX
        LDO     $20,$19,UP; STO $20,$17,UP; STO $19,$17,DOWN
        STO     $17,$20,DOWN; STO $17,$19,UP
        LDO     $21,$19,AUX; ADDU $21,$21,1; STO $21,$19,AUX
        JMP     L2Ret
Link3   MUL     $19,$18,NSZ; ADDU $19,$3,$19
        STO     $19,$17,COL; STO $5,$17,AUX
        LDO     $20,$19,UP; STO $20,$17,UP; STO $19,$17,DOWN
        STO     $17,$20,DOWN; STO $17,$19,UP
        LDO     $21,$19,AUX; ADDU $21,$21,1; STO $21,$19,AUX
        JMP     L3Ret
Link4   MUL     $19,$18,NSZ; ADDU $19,$3,$19
        STO     $19,$17,COL; STO $5,$17,AUX
        LDO     $20,$19,UP; STO $20,$17,UP; STO $19,$17,DOWN
        STO     $17,$20,DOWN; STO $17,$19,UP
        LDO     $21,$19,AUX; ADDU $21,$21,1; STO $21,$19,AUX
        POP     0,0

% --- Knuth DLX Cover / Uncover / Search ---
Cover   LDO     $1,$0,RIGHT; LDO $2,$0,LEFT
        STO     $1,$2,RIGHT; STO $2,$1,LEFT
        LDO     $3,$0,DOWN
CovI    CMP     $255,$3,$0; BZ $255,CovRet
        LDO     $4,$3,RIGHT
CovJ    CMP     $255,$4,$3; BZ $255,CovIN
        LDO     $5,$4,DOWN; LDO $6,$4,UP
        STO     $5,$6,DOWN; STO $6,$5,UP
        LDO     $7,$4,COL; LDO $8,$7,AUX; SUB $8,$8,1; STO $8,$7,AUX
        LDO     $4,$4,RIGHT; JMP CovJ
CovIN   LDO     $3,$3,DOWN; JMP CovI
CovRet  POP     0,0

Uncover LDO     $3,$0,UP
UncI    CMP     $255,$3,$0; BZ $255,UncH
        LDO     $4,$3,LEFT
UncJ    CMP     $255,$4,$3; BZ $255,UncIN
        LDO     $7,$4,COL; LDO $8,$7,AUX; ADDU $8,$8,1; STO $8,$7,AUX
        LDO     $5,$4,DOWN; LDO $6,$4,UP
        STO     $4,$6,DOWN; STO $4,$5,UP
        LDO     $4,$4,LEFT; JMP UncJ
UncIN   LDO     $3,$3,UP; JMP UncI
UncH    LDO     $1,$0,RIGHT; LDO $2,$0,LEFT
        STO     $0,$1,LEFT; STO $0,$2,RIGHT
        POP     0,0

Search  GET     $1,rJ
        LDA     $2,Nodes
        LDO     $3,$2,RIGHT
        CMP     $255,$3,$2
        BNZ     $255,PickC
        % Exact cover found! Decode all 16 rowCodes from SolPath into Grid[0..15]
        LDO     $4,SolCnt; ADDU $4,$4,1; STO $4,SolCnt
        LDA     $5,SolPath
        LDA     $6,Grid
        SET     $7,0
DecLp   CMP     $255,$7,$0; BNN $255,DecEnd
        SLU     $8,$7,3; LDO $9,$5,$8
        SRU     $10,$9,2        % cell = (r << 2) | c (0..15)
        AND     $11,$9,3; ADDU $11,$11,1   % d = (rowCode & 3) + 1
        STBU    $11,$6,$10
        ADDU    $7,$7,1; JMP DecLp
DecEnd  PUT     rJ,$1; POP 0,0

PickC   SET     $4,$3; LDO $5,$4,AUX; LDO $6,$4,RIGHT
MinLp   CMP     $255,$6,$2; BZ $255,GotC
        LDO     $7,$6,AUX; CMP $255,$7,$5; BNN $255,1F
        SET     $4,$6; SET $5,$7
1H      LDO     $6,$6,RIGHT; JMP MinLp
GotC    BZ      $5,SRet
        SET     $7,$4; PUSHJ $6,Cover
        LDO     $8,$4,DOWN
TryR    CMP     $255,$8,$4; BZ $255,EndR
        LDA     $9,SolPath; SLU $10,$0,3; LDO $11,$8,AUX; STO $11,$9,$10
        LDO     $12,$8,RIGHT
CovR    CMP     $255,$12,$8; BZ $255,RecS
        LDO     $14,$12,COL; PUSHJ $13,Cover
        LDO     $12,$12,RIGHT; JMP CovR
RecS    ADDU    $14,$0,1; PUSHJ $13,Search
        LDO     $12,$8,LEFT
UncR    CMP     $255,$12,$8; BZ $255,NxtR
        LDO     $14,$12,COL; PUSHJ $13,Uncover
        LDO     $12,$12,LEFT; JMP UncR
NxtR    LDO     $8,$8,DOWN; JMP TryR
EndR    SET     $7,$4; PUSHJ $6,Uncover
SRet    PUT     rJ,$1; POP 0,0
