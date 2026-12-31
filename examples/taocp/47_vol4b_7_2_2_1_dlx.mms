% TAOCP Vol. 4B, Section 7.2.2.1 - Algorithm X with Dancing Links (DLX)
% Donald E. Knuth's iconic 4-way toroidal doubly-linked-list Exact Cover solver!
% Solves Knuth's exact 6-row x 7-column textbook matrix (TAOCP 7.2.2.1 eq. (5)):
%   Row 1 (A): {3, 5, 6}    Row 2 (B): {1, 4, 7}    Row 3 (C): {2, 3, 6}
%   Row 4 (D): {1, 4}       Row 5 (E): {2, 7}       Row 6 (F): {4, 5, 7}
% Exact unique cover: Rows {1, 4, 5} = {A, D, E} covering {1,2,3,4,5,6,7}!

% Node layout (48 bytes per node, 8-byte aligned):
%   [0]=LEFT  [8]=RIGHT  [16]=UP  [24]=DOWN  [32]=COL  [40]=AUX (SIZE for headers / ROWID for items)
LEFT    IS      0
RIGHT   IS      8
UP      IS      16
DOWN    IS      24
COL     IS      32
AUX     IS      40
NSZ     IS      48

        LOC     Data_Segment
        GREG    @
% Input rows: {rowId, col1, col2, ..., 0}, terminated by rowId=0
Matrix  OCTA    1, 3,5,6, 0
        OCTA    2, 1,4,7, 0
        OCTA    3, 2,3,6, 0
        OCTA    4, 1,4,   0
        OCTA    5, 2,7,   0
        OCTA    6, 4,5,7, 0
        OCTA    0
        GREG    @
SolRows LOC     @+64            % up to 8 solution row IDs
SolCnt  OCTA    0
SolLen  OCTA    0
Hdr     BYTE    "7.2.2.1 DLX Exact Cover: sols=",0
Mid     BYTE    ", rows=",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8        % 8-byte align DLX node array!
        GREG    @
% Nodes[0] = Root header, Nodes[1..7] = Column headers C1..C7, Nodes[8..] = 16 matrix items
Nodes   LOC     @+1536          % 32 nodes x 48 bytes

        LOC     #100
Main    % --- Build 4-way circular DLX matrix (Root=Nodes[0], Cols=Nodes[1..7]) ---
        LDA     $0,Nodes        % Root header
        SET     $1,0            % i = 0..7
InitH   MUL     $2,$1,NSZ
        ADDU    $3,$0,$2        % cur = &Nodes[i]
        % prev = (i == 0) ? 7 : i-1;  next = (i == 7) ? 0 : i+1
        BNZ     $1,1F
        SET     $4,7; JMP 2F
1H      SUB     $4,$1,1
2H      MUL     $4,$4,NSZ; ADDU $4,$0,$4
        CMP     $255,$1,7
        BNZ     $255,3F
        SET     $5,0; JMP 4F
3H      ADDU    $5,$1,1
4H      MUL     $5,$5,NSZ; ADDU $5,$0,$5
        STO     $4,$3,LEFT
        STO     $5,$3,RIGHT
        STO     $3,$3,UP        % vertical self-loop initially
        STO     $3,$3,DOWN
        STO     $3,$3,COL
        SET     $255,0; STO $255,$3,AUX   % SIZE = 0
        ADDU    $1,$1,1
        CMP     $255,$1,8
        PBN     $255,InitH

        % Populate matrix rows from Matrix table starting at Nodes[8]
        MUL     $6,$1,NSZ       % 8 * 48
        ADDU    $6,$0,$6        % avail node pointer
        LDA     $7,Matrix
RowLp   LDO     $8,$7,0         % rowId
        ADDU    $7,$7,8
        BZ      $8,RunDlx       % rowId == 0 -> done building!
        SET     $9,0            % first node in this row
        SET     $10,0           % prev node in this row
ColLp   LDO     $11,$7,0        % col index 1..7 (or 0 = end of row)
        ADDU    $7,$7,8
        BZ      $11,CloseRow
        % Allocate item node X = $6
        SET     $12,$6
        ADDU    $6,$6,NSZ
        MUL     $13,$11,NSZ
        ADDU    $13,$0,$13      % colHdr C = &Nodes[col]
        STO     $13,$12,COL
        STO     $8,$12,AUX      % ROWID
        % Append X vertically above C (between C.UP and C)
        LDO     $14,$13,UP      % oldLast = C.UP
        STO     $14,$12,UP
        STO     $13,$12,DOWN
        STO     $12,$14,DOWN
        STO     $12,$13,UP
        LDO     $15,$13,AUX; ADDU $15,$15,1; STO $15,$13,AUX   % C.SIZE++
        % Link horizontally in row
        BNZ     $9,LinkPrev
        SET     $9,$12          % first node in row
        SET     $10,$12
        JMP     ColLp
LinkPrev STO    $10,$12,LEFT
        STO     $12,$10,RIGHT
        SET     $10,$12
        JMP     ColLp
CloseRow STO    $10,$9,LEFT     % close horizontal row ring!
        STO     $9,$10,RIGHT
        JMP     RowLp

% --- Run Knuth Algorithm X (Dancing Links) ---
RunDlx  SET     $2,0            % depth k = 0
        PUSHJ   $1,Search

        % Print solution count and winning row IDs (sorted)
        LDA     $255,Hdr; TRAP 0,Fputs,StdOut
        LDO     $2,SolCnt; PUSHJ $1,PrintUInt
        LDA     $255,Mid; TRAP 0,Fputs,StdOut
        LDA     $3,SolRows
        LDO     $4,SolLen
        % Simple bubble-sort of SolRows[0..SolLen-1] so output order is canonical
        SET     $5,0
SLp1    CMP     $255,$5,$4
        BNN     $255,PrSol
        ADDU    $6,$5,1
SLp2    CMP     $255,$6,$4
        BNN     $255,SNxt1
        SLU     $7,$5,3; LDO $8,$3,$7
        SLU     $9,$6,3; LDO $10,$3,$9
        CMP     $255,$8,$10
        BNP     $255,SNxt2
        STO     $10,$3,$7; STO $8,$3,$9
SNxt2   ADDU    $6,$6,1; JMP SLp2
SNxt1   ADDU    $5,$5,1; JMP SLp1

PrSol   SET     $5,0
PrLp    CMP     $255,$5,$4
        BNN     $255,PrEnd
        BZ      $5,1F
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
1H      SLU     $7,$5,3; LDO $9,$3,$7
        PUSHJ   $8,PrintUInt
        ADDU    $5,$5,1
        JMP     PrLp
PrEnd   LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% --- Cover($0 = colHdr c): Knuth's dancing links column cover ---
Cover   LDO     $1,$0,RIGHT; LDO $2,$0,LEFT
        STO     $1,$2,RIGHT     % L[c].R <- R[c]
        STO     $2,$1,LEFT      % R[c].L <- L[c]
        LDO     $3,$0,DOWN      % i <- D[c]
CovI    CMP     $255,$3,$0
        BZ      $255,CovRet
        LDO     $4,$3,RIGHT     % j <- R[i]
CovJ    CMP     $255,$4,$3
        BZ      $255,CovINxt
        LDO     $5,$4,DOWN; LDO $6,$4,UP
        STO     $5,$6,DOWN      % U[j].D <- D[j]
        STO     $6,$5,UP        % D[j].U <- U[j]
        LDO     $7,$4,COL
        LDO     $8,$7,AUX; SUB $8,$8,1; STO $8,$7,AUX   % C[j].SIZE--
        LDO     $4,$4,RIGHT
        JMP     CovJ
CovINxt LDO     $3,$3,DOWN
        JMP     CovI
CovRet  POP     0,0

% --- Uncover($0 = colHdr c): exact reverse dance restoring all links! ---
Uncover LDO     $3,$0,UP        % i <- U[c]
UncI    CMP     $255,$3,$0
        BZ      $255,UncHdr
        LDO     $4,$3,LEFT      % j <- L[i]
UncJ    CMP     $255,$4,$3
        BZ      $255,UncINxt
        LDO     $7,$4,COL
        LDO     $8,$7,AUX; ADDU $8,$8,1; STO $8,$7,AUX   % C[j].SIZE++
        LDO     $5,$4,DOWN; LDO $6,$4,UP
        STO     $4,$6,DOWN      % U[j].D <- j
        STO     $4,$5,UP        % D[j].U <- j
        LDO     $4,$4,LEFT
        JMP     UncJ
UncINxt LDO     $3,$3,UP
        JMP     UncI
UncHdr  LDO     $1,$0,RIGHT; LDO $2,$0,LEFT
        STO     $0,$1,LEFT      % R[c].L <- c
        STO     $0,$2,RIGHT     % L[c].R <- c
        POP     0,0

% --- Search($0 = depth k): Knuth Algorithm X with MRV heuristic ---
Search  GET     $1,rJ
        LDA     $2,Nodes        % Root
        LDO     $3,$2,RIGHT     % first active col
        CMP     $255,$3,$2      % if R[Root] == Root -> exact cover found!
        BNZ     $255,ChooseCol
        LDO     $4,SolCnt; ADDU $4,$4,1; STO $4,SolCnt
        STO     $0,SolLen
        PUT     rJ,$1
        POP     0,0

ChooseCol SET   $4,$3           % bestCol c = R[Root]
        LDO     $5,$4,AUX       % bestSize = c.SIZE
        LDO     $6,$4,RIGHT
MinLp   CMP     $255,$6,$2
        BZ      $255,GotCol
        LDO     $7,$6,AUX
        CMP     $255,$7,$5
        BNN     $255,1F
        SET     $4,$6; SET $5,$7
1H      LDO     $6,$6,RIGHT
        JMP     MinLp

GotCol  BZ      $5,SRet         % MRV shortcut: column has 0 rows -> dead end!
        SET     $7,$4; PUSHJ $6,Cover

        LDO     $8,$4,DOWN      % r <- D[c]
RowTry  CMP     $255,$8,$4
        BZ      $255,EndTry
        % Record SolRows[k] = r.ROWID
        LDA     $9,SolRows
        SLU     $10,$0,3
        LDO     $11,$8,AUX
        STO     $11,$9,$10
        % Cover all other columns j in row r
        LDO     $12,$8,RIGHT
CovRow  CMP     $255,$12,$8
        BZ      $255,DoRec
        LDO     $14,$12,COL; PUSHJ $13,Cover
        LDO     $12,$12,RIGHT
        JMP     CovRow

DoRec   ADDU    $14,$0,1
        PUSHJ   $13,Search

        % Uncover columns j in reverse order (LEFT)
        LDO     $12,$8,LEFT
UncRow  CMP     $255,$12,$8
        BZ      $255,NextR
        LDO     $14,$12,COL; PUSHJ $13,Uncover
        LDO     $12,$12,LEFT
        JMP     UncRow

NextR   LDO     $8,$8,DOWN
        JMP     RowTry

EndTry  SET     $7,$4; PUSHJ $6,Uncover
SRet    PUT     rJ,$1
        POP     0,0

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
