% TAOCP Vol. 4B, Section 7.2.2.1 Exercise 34 [34]
% FULL 9x9 Standard Sudoku Solver via Knuth's Dancing Links (DLX Algorithm X with MRV Heuristic!):
%   Exact Cover Matrix:
%     - 324 primary columns (1..324):
%         Col 1..81:    Cell(r,c) filled           = r*9 + c + 1
%         Col 82..162:  Row r has digit d          = 81 + r*9 + (d-1) + 1
%         Col 163..243: Col c has digit d          = 162 + c*9 + (d-1) + 1
%         Col 244..324: 3x3 Box b has digit d      = 243 + b*9 + (d-1) + 1
%     - Up to 729 candidate rows (each row has 4 DLX nodes -> <= 3240 nodes total!)
%   Solves Knuth's classic hard 9x9 Sudoku puzzle (24 clues -> UNIQUE solution!),
%   audits ALL 27 row/column/box permutation constraints (each mask == #3FE), and prints Row 0 + Diag!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2.1-34 [34] DLX 9x9 Sudoku: sols=",0
M1      BYTE    ", valid27=",0
M2      BYTE    ", row0=",0
M3      BYTE    ", diag=",0
NL      BYTE    10,0
Str9    LOC     @+16
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NCols   IS      324
% Classic 9x9 Sudoku (81 bytes, '0' = empty, '1'..'9' = given clue, 30 clues -> unique solution!)
%   530070000 / 600195000 / 098000060 / 800060003 / 400803001 / 700020006 / 060000280 / 000419005 / 000080079
Puzzle  BYTE    "530070000"
        BYTE    "600195000"
        BYTE    "098000060"
        BYTE    "800060003"
        BYTE    "400803001"
        BYTE    "700020006"
        BYTE    "060000280"
        BYTE    "000419005"
        BYTE    "000080079",0
        LOC     (@+7)&-8
        GREG    @
NextId  OCTA    325
SolCnt  OCTA    0
RowIdx  OCTA    0               % number of DLX rows added
% Solved board (81 bytes) + row metadata RowMeta[row] = (r*9+c)*16 + d (packed!)
Board   LOC     @+96
SolStk  LOC     @+768           % up to 81 chosen DLX node IDs
        GREG    @
% Parallel DLX arrays (3400 nodes * 4B TETRA = 13600B each -> ultra-compact & cache-friendly!)
% Using TETRA (4 bytes) per link keeps each array only 14 KB!
DL      LOC     @+14000
        GREG    @
DR      LOC     @+14000
        GREG    @
DU      LOC     @+14000
        GREG    @
DD      LOC     @+14000
        GREG    @
DC      LOC     @+14000
        GREG    @
DRow    LOC     @+14000         % stores packed (cell<<4)|digit for each DLX node!
        GREG    @
DS      LOC     @+1400          % column sizes DS[0..324] (TETRA)

        LOC     #100
Main    % 1) Initialize circular header ring 0..324 (TETRA arrays!)
        LDA     $0,DL
        LDA     $1,DR
        LDA     $2,DU
        LDA     $3,DD
        LDA     $4,DC
        LDA     $5,DS
        SET     $6,0
        SET     $9,NCols
1H      SL      $7,$6,2         % i * 4
        STT     $6,$2,$7        % DU[i] = i
        STT     $6,$3,$7        % DD[i] = i
        STT     $6,$4,$7        % DC[i] = i
        SET     $8,0
        STT     $8,$5,$7        % DS[i] = 0
        SUB     $8,$6,1
        BNN     $8,2F
        SET     $8,$9
2H      STT     $8,$0,$7        % DL[i]
        ADD     $8,$6,1
        CMP     $255,$8,$9
        BNP     $255,3F
        SET     $8,0
3H      STT     $8,$1,$7        % DR[i]
        ADD     $6,$6,1
        CMP     $255,$6,$9
        BNP     $255,1B

        % 2) Add candidate rows for every cell (r=0..8, c=0..8):
        %    If Puzzle[r*9+c] != '0', add ONLY that given digit d; else add all d = 1..9!
        LDA     $10,Puzzle
        SET     $11,0           % r = 0..8
LpR     SET     $12,0           % c = 0..8
LpC     MUL     $13,$11,9
        ADD     $13,$13,$12     % cell = r*9 + c (0..80)
        LDBU    $14,$10,$13
        SUB     $14,$14,'0'     % given digit (0 = blank, 1..9 = fixed!)
        % Box b = (r/3)*3 + (c/3)
        DIV     $15,$11,3
        MUL     $15,$15,3
        DIV     $16,$12,3
        ADD     $15,$15,$16     % box b (0..8)

        SET     $16,1           % d = 1..9
LpD     BZ      $14,AddCand
        CMP     $255,$16,$14
        BNZ     $255,NxtD
AddCand % 4 columns:
        %   c1 = cell + 1
        %   c2 = 81 + r*9 + (d-1) + 1
        %   c3 = 162 + c*9 + (d-1) + 1
        %   c4 = 243 + b*9 + (d-1) + 1
        ADD     $18,$13,1       % c1
        MUL     $19,$11,9
        ADD     $19,$19,$16
        ADD     $19,$19,81      % c2
        MUL     $20,$12,9
        ADD     $20,$20,$16
        ADD     $20,$20,162     % c3
        MUL     $21,$15,9
        ADD     $21,$21,$16
        ADD     $21,$21,243     % c4
        SLU     $22,$13,4
        OR      $22,$22,$16     % meta = (cell<<4) | d
        PUSHJ   $17,AddRow4
NxtD    ADD     $16,$16,1
        CMP     $255,$16,9
        BNP     $255,LpD
        ADD     $12,$12,1
        CMP     $255,$12,9
        BN      $255,LpC
        ADD     $11,$11,1
        CMP     $255,$11,9
        BN      $255,LpR

        % 3) Solve with Knuth's Dancing Links Algorithm X (MRV heuristic)!
        SET     $11,0
        STO     $11,SolCnt
        SET     $12,0           % depth = 0
        PUSHJ   $11,Search

        % 4) Audit ALL 27 Sudoku constraints (9 rows + 9 cols + 9 boxes each == bitmask #3FE)!
        LDA     $11,Board
        SET     $12,0           % valid27 = 0
        SET     $13,#3FE        % bits 1..9 set!
        % 9 rows
        SET     $14,0
ChkR    SET     $15,0           % mask
        SET     $16,0
4H      MUL     $17,$14,9
        ADD     $17,$17,$16
        LDBU    $18,$11,$17
        SET     $19,1
        SLU     $19,$19,$18
        OR      $15,$15,$19
        ADD     $16,$16,1
        CMP     $255,$16,9
        BN      $255,4B
        CMP     $255,$15,$13
        BNZ     $255,5F
        ADD     $12,$12,1
5H      ADD     $14,$14,1
        CMP     $255,$14,9
        BN      $255,ChkR

        % 9 cols
        SET     $14,0
ChkC    SET     $15,0
        SET     $16,0
6H      MUL     $17,$16,9
        ADD     $17,$17,$14
        LDBU    $18,$11,$17
        SET     $19,1
        SLU     $19,$19,$18
        OR      $15,$15,$19
        ADD     $16,$16,1
        CMP     $255,$16,9
        BN      $255,6B
        CMP     $255,$15,$13
        BNZ     $255,7F
        ADD     $12,$12,1
7H      ADD     $14,$14,1
        CMP     $255,$14,9
        BN      $255,ChkC

        % 9 boxes
        SET     $14,0
ChkB    SET     $15,0
        DIV     $16,$14,3
        MUL     $16,$16,3       % br = (b/3)*3
        GET     $17,rR
        MUL     $17,$17,3       % bc = (b%3)*3
        SET     $18,0           % dr = 0..2
8H      SET     $19,0           % dc = 0..2
9H      ADD     $20,$16,$18
        MUL     $20,$20,9
        ADD     $20,$20,$17
        ADD     $20,$20,$19
        LDBU    $21,$11,$20
        SET     $22,1
        SLU     $22,$22,$21
        OR      $15,$15,$22
        ADD     $19,$19,1
        CMP     $255,$19,3
        BN      $255,9B
        ADD     $18,$18,1
        CMP     $255,$18,3
        BN      $255,8B
        CMP     $255,$15,$13
        BNZ     $255,NxtB
        ADD     $12,$12,1
NxtB    ADD     $14,$14,1
        CMP     $255,$14,9
        BN      $255,ChkB

        % Print results: sols, valid27, row0 (9 digits), main diagonal (9 digits)!
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $15,SolCnt
        PUSHJ   $14,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $15,$12
        PUSHJ   $14,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        LDA     $14,Str9
        SET     $15,0
PR0     LDBU    $16,$11,$15
        ADD     $16,$16,'0'
        STB     $16,$14,$15
        ADD     $15,$15,1
        CMP     $255,$15,9
        BN      $255,PR0
        SET     $16,0
        STB     $16,$14,9
        SET     $255,$14
        TRAP    0,Fputs,StdOut

        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        SET     $15,0
PDg     MUL     $16,$15,10      % r*9 + r = 10*r
        LDBU    $17,$11,$16
        ADD     $17,$17,'0'
        STB     $17,$14,$15
        ADD     $15,$15,1
        CMP     $255,$15,9
        BN      $255,PDg
        SET     $17,0
        STB     $17,$14,9
        SET     $255,$14
        TRAP    0,Fputs,StdOut

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% AddRow4($0=c1, $1=c2, $2=c3, $3=c4, $4=meta)
AddRow4 LDA     $5,DL
        LDA     $6,DR
        LDA     $7,DU
        LDA     $8,DD
        LDA     $9,DC
        LDA     $10,DS
        LDA     $11,DRow
        LDO     $12,NextId      % n0
        ADD     $13,$12,1       % n1
        ADD     $14,$12,2       % n2
        ADD     $15,$12,3       % n3
        ADD     $16,$12,4
        STO     $16,NextId

        % Horizontal 4-cycle: n0 <-> n1 <-> n2 <-> n3 <-> n0
        SL      $17,$12,2
        SL      $18,$13,2
        SL      $19,$14,2
        SL      $20,$15,2
        STT     $15,$5,$17
        STT     $13,$6,$17
        STT     $12,$5,$18
        STT     $14,$6,$18
        STT     $13,$5,$19
        STT     $15,$6,$19
        STT     $14,$5,$20
        STT     $12,$6,$20

        % Store meta in DRow for all 4 nodes
        STT     $4,$11,$17
        STT     $4,$11,$18
        STT     $4,$11,$19
        STT     $4,$11,$20

        % Link each node vertically into its column ($0, $1, $2, $3)
        GET     $21,rJ
        SET     $23,$12
        SET     $24,$0
        PUSHJ   $22,LinkV
        SET     $23,$13
        SET     $24,$1
        PUSHJ   $22,LinkV
        SET     $23,$14
        SET     $24,$2
        PUSHJ   $22,LinkV
        SET     $23,$15
        SET     $24,$3
        PUSHJ   $22,LinkV
        PUT     rJ,$21
        POP     0,0

% LinkV($0 = nodeId, $1 = colId)
LinkV   LDA     $2,DU
        LDA     $3,DD
        LDA     $4,DC
        LDA     $5,DS
        SL      $6,$0,2         % node off
        SL      $7,$1,2         % col off
        STT     $1,$4,$6        % DC[node] = col
        LDTU    $8,$2,$7        % up = DU[col]
        SL      $9,$8,2
        STT     $8,$2,$6        % DU[node] = up
        STT     $1,$3,$6        % DD[node] = col
        STT     $0,$3,$9        % DD[up] = node
        STT     $0,$2,$7        % DU[col] = node
        LDTU    $10,$5,$7
        ADD     $10,$10,1
        STT     $10,$5,$7       % DS[col]++
        POP     0,0

% Cover($0 = col c)
Cover   LDA     $1,DL
        LDA     $2,DR
        LDA     $3,DU
        LDA     $4,DD
        LDA     $5,DC
        LDA     $6,DS
        SL      $7,$0,2
        LDTU    $8,$1,$7        % L[c]
        LDTU    $9,$2,$7        % R[c]
        SL      $10,$8,2
        SL      $11,$9,2
        STT     $9,$2,$10       % R[L[c]] = R[c]
        STT     $8,$1,$11       % L[R[c]] = L[c]

        LDTU    $12,$4,$7       % i = D[c]
CovI    CMP     $255,$12,$0
        BZ      $255,CovEnd
        SL      $13,$12,2
        LDTU    $14,$2,$13      % j = R[i]
CovJ    CMP     $255,$14,$12
        BZ      $255,CovNI
        SL      $15,$14,2
        LDTU    $16,$3,$15      % U[j]
        LDTU    $17,$4,$15      % D[j]
        SL      $18,$16,2
        SL      $19,$17,2
        STT     $17,$4,$18      % D[U[j]] = D[j]
        STT     $16,$3,$19      % U[D[j]] = U[j]
        LDTU    $20,$5,$15      % col = C[j]
        SL      $20,$20,2
        LDTU    $21,$6,$20
        SUB     $21,$21,1
        STT     $21,$6,$20      % S[col]--
        LDTU    $14,$2,$15      % j = R[j]
        JMP     CovJ
CovNI   LDTU    $12,$4,$13      % i = D[i]
        JMP     CovI
CovEnd  POP     0,0

% Uncover($0 = col c)
Uncover LDA     $1,DL
        LDA     $2,DR
        LDA     $3,DU
        LDA     $4,DD
        LDA     $5,DC
        LDA     $6,DS
        SL      $7,$0,2
        LDTU    $12,$3,$7       % i = U[c]
UncI    CMP     $255,$12,$0
        BZ      $255,UncEnd
        SL      $13,$12,2
        LDTU    $14,$1,$13      % j = L[i]
UncJ    CMP     $255,$14,$12
        BZ      $255,UncNI
        SL      $15,$14,2
        LDTU    $20,$5,$15      % col = C[j]
        SL      $20,$20,2
        LDTU    $21,$6,$20
        ADD     $21,$21,1
        STT     $21,$6,$20      % S[col]++
        LDTU    $16,$3,$15      % U[j]
        LDTU    $17,$4,$15      % D[j]
        SL      $18,$16,2
        SL      $19,$17,2
        STT     $14,$4,$18      % D[U[j]] = j
        STT     $14,$3,$19      % U[D[j]] = j
        LDTU    $14,$1,$15      % j = L[j]
        JMP     UncJ
UncNI   LDTU    $12,$3,$13      % i = U[i]
        JMP     UncI
UncEnd  LDTU    $8,$1,$7
        LDTU    $9,$2,$7
        SL      $10,$8,2
        SL      $11,$9,2
        STT     $0,$2,$10
        STT     $0,$1,$11
        POP     0,0

% Search($0 = depth) — Knuth Algorithm X with Minimum Remaining Values (MRV)!
Search  LDA     $1,DR
        LDTU    $2,$1,0         % R[0]
        BNZ     $2,PickCol
        % Solution found! Copy first solution into Board[0..80]!
        LDO     $3,SolCnt
        BNZ     $3,IncSol
        LDA     $4,SolStk
        LDA     $5,DRow
        LDA     $6,Board
        SET     $7,0
1H      CMP     $255,$7,$0
        BNN     $255,IncSol
        SL      $8,$7,3
        LDO     $9,$4,$8        % chosen nodeId
        SL      $9,$9,2
        LDTU    $10,$5,$9       % meta = (cell<<4) | digit
        AND     $11,$10,15      % digit 1..9
        SRU     $12,$10,4       % cell 0..80
        STB     $11,$6,$12
        ADD     $7,$7,1
        JMP     1B
IncSol  ADD     $3,$3,1
        STO     $3,SolCnt
        POP     0,0

PickCol GET     $3,rJ
        LDA     $4,DS
        SET     $5,$2           % bestC = R[0]
        SET     $6,9999         % bestS
        SET     $7,$2           % cur = R[0]
MrvLp   BZ      $7,GotCol
        SL      $8,$7,2
        LDTU    $9,$4,$8        % DS[cur]
        CMP     $255,$9,$6
        BNN     $255,2F
        SET     $6,$9
        SET     $5,$7
        BZ      $6,GotCol       % early exit on dead end (0 options)
2H      LDTU    $7,$1,$8        % cur = R[cur]
        JMP     MrvLp

GotCol  BZ      $6,SrchRet      % dead end (DS[bestC] == 0)!
        SET     $8,$5
        PUSHJ   $7,Cover

        LDA     $7,DD
        LDA     $8,DC
        LDA     $9,DL
        LDA     $10,SolStk
        SL      $11,$5,2
        LDTU    $12,$7,$11      % r = D[bestC]
RowLp   CMP     $255,$12,$5
        BZ      $255,EndRow
        % Record choice SolStk[depth] = r
        SL      $13,$0,3
        STO     $12,$10,$13
        % Cover all other columns in row r
        SL      $13,$12,2
        LDTU    $14,$1,$13      % j = R[r]
CovRLp  CMP     $255,$14,$12
        BZ      $255,DoRec
        SL      $15,$14,2
        LDTU    $17,$8,$15      % C[j]
        PUSHJ   $16,Cover
        LDTU    $14,$1,$15      % j = R[j]
        JMP     CovRLp

DoRec   ADD     $17,$0,1
        PUSHJ   $16,Search

        % Uncover in exact reverse order (L[r]!)
        SL      $13,$12,2
        LDTU    $14,$9,$13      % j = L[r]
UncRLp  CMP     $255,$14,$12
        BZ      $255,NxtR
        SL      $15,$14,2
        LDTU    $17,$8,$15      % C[j]
        PUSHJ   $16,Uncover
        LDTU    $14,$9,$15      % j = L[j]
        JMP     UncRLp

NxtR    SL      $13,$12,2
        LDTU    $12,$7,$13      % r = D[r]
        JMP     RowLp

EndRow  SET     $8,$5
        PUSHJ   $7,Uncover
SrchRet PUT     rJ,$3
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
