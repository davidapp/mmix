% TAOCP Vol. 4B, Section 7.2.2.1 Exercise 18 [28]
% Dancing Links (DLX) with Secondary Optional Columns: Exact Cover for 6-Queens!
%   Primary columns  1..12: 6 ranks (1..6) + 6 files (7..12) [must be covered EXACTLY once]
%   Secondary cols  13..34: 11 main diagonals (r+c) + 11 anti-diagonals (r-c+5)
%                           [covered AT MOST once -> NOT linked into header ring!]
%   36 queen placements (r,c) -> 4 links each = 144 internal nodes.
%   Exact solution count for 6-Queens via Knuth's DLX with secondary columns = 4!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2.1-18 [28] DLX Secondary Cols (6-Queens): sols=",0
Mid     BYTE    ", nodes_used=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
N       IS      6
NPrim   IS      12              % cols 1..12 are primary
NCols   IS      34              % cols 13..34 are secondary (self-linked horizontally!)
NextId  OCTA    35
SolCnt  OCTA    0
        GREG    @
% Parallel DLX node arrays (200 nodes * 8 bytes = 1600 bytes each; keep base ptrs via GREG)
DL      LOC     @+1600
        GREG    @
DR      LOC     @+1600
        GREG    @
DU      LOC     @+1600
        GREG    @
DD      LOC     @+1600
        GREG    @
DC      LOC     @+1600
        GREG    @
DS      LOC     @+320           % column sizes for cols 0..34

        LOC     #100
Main    % 1) Initialize root 0 and primary columns 1..12 in horizontal ring;
        %    secondary columns 13..34 self-linked (L[c]=c, R[c]=c) so Cover/Uncover
        %    still prevents duplicate diagonal hits without requiring coverage!
        LDA     $0,DL
        LDA     $1,DR
        LDA     $2,DU
        LDA     $3,DD
        LDA     $4,DC
        LDA     $5,DS

        SET     $6,0
1H      SL      $7,$6,3
        STO     $6,$2,$7        % U[c] = c
        STO     $6,$3,$7        % D[c] = c
        STO     $6,$4,$7        % C[c] = c
        SET     $8,0
        STO     $8,$5,$7        % S[c] = 0
        CMP     $255,$6,NPrim
        BP      $255,SecCol
        % Primary column (or root 0): link in ring 0..12
        SUB     $8,$6,1
        BNN     $8,2F
        SET     $8,NPrim
2H      STO     $8,$0,$7        % L[c] = (c==0 ? 12 : c-1)
        ADD     $8,$6,1
        CMP     $255,$8,NPrim
        BNP     $255,3F
        SET     $8,0
3H      STO     $8,$1,$7        % R[c] = (c==12 ? 0 : c+1)
        JMP     NextC
SecCol  STO     $6,$0,$7        % secondary: L[c] = c, R[c] = c
        STO     $6,$1,$7
NextC   ADD     $6,$6,1
        CMP     $255,$6,NCols
        BNP     $255,1B

        % 2) Add 36 rows for (r=0..5, c=0..5), each covering 4 columns:
        %    c1 = 1 + r (rank), c2 = 7 + c (file),
        %    c3 = 13 + (r + c) (diag1), c4 = 24 + (r - c + 5) (diag2)
        SET     $6,0            % r = 0..5
RowR    SET     $7,0            % c = 0..5
RowC    ADD     $10,$6,1        % c1
        ADD     $11,$7,7        % c2
        ADD     $12,$6,$7
        ADD     $12,$12,13      % c3
        SUB     $13,$6,$7
        ADD     $13,$13,29      % 24 + 5 + r - c = c4
        PUSHJ   $9,AddRow4
        ADD     $7,$7,1
        CMP     $255,$7,N
        BN      $255,RowC
        ADD     $6,$6,1
        CMP     $255,$6,N
        BN      $255,RowR

        % 3) Run Knuth's Algorithm X (DLX Search)
        PUSHJ   $6,Search

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $7,SolCnt
        PUSHJ   $6,PrintUInt
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        LDO     $7,NextId
        PUSHJ   $6,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% AddRow4($0=c1, $1=c2, $2=c3, $3=c4): allocates 4 nodes and links H-ring + V-columns
AddRow4 LDO     $4,NextId       % id0 = first of 4 consecutive node IDs
        ADD     $5,$4,4
        STO     $5,NextId
        LDA     $6,DL
        LDA     $7,DR
        LDA     $8,DU
        LDA     $9,DD
        LDA     $10,DC
        LDA     $11,DS
        % Horizontal ring among id0, id0+1, id0+2, id0+3
        ADD     $12,$4,1
        ADD     $13,$4,2
        ADD     $14,$4,3
        SL      $15,$4,3
        STO     $14,$6,$15      % L[id0] = id3
        STO     $12,$7,$15      % R[id0] = id1
        SL      $15,$12,3
        STO     $4,$6,$15       % L[id1] = id0
        STO     $13,$7,$15      % R[id1] = id2
        SL      $15,$13,3
        STO     $12,$6,$15      % L[id2] = id1
        STO     $14,$7,$15      % R[id2] = id3
        SL      $15,$14,3
        STO     $13,$6,$15      % L[id3] = id2
        STO     $4,$7,$15       % R[id3] = id0

        % Insert each of the 4 nodes into bottom of its column
        % Node 0 -> col $0
        GET     $16,rJ
        SET     $18,$4
        SET     $19,$0
        PUSHJ   $17,LinkCol
        SET     $18,$12
        SET     $19,$1
        PUSHJ   $17,LinkCol
        SET     $18,$13
        SET     $19,$2
        PUSHJ   $17,LinkCol
        SET     $18,$14
        SET     $19,$3
        PUSHJ   $17,LinkCol
        PUT     rJ,$16
        POP     0,0

% LinkCol($0 = nodeId, $1 = colId)
LinkCol LDA     $2,DU
        LDA     $3,DD
        LDA     $4,DC
        LDA     $5,DS
        SL      $6,$0,3         % &node
        SL      $7,$1,3         % &col
        LDO     $8,$2,$7        % last = U[col]
        SL      $9,$8,3         % &last
        STO     $1,$4,$6        % C[node] = col
        STO     $8,$2,$6        % U[node] = last
        STO     $1,$3,$6        % D[node] = col
        STO     $0,$3,$9        % D[last] = node
        STO     $0,$2,$7        % U[col]  = node
        LDO     $10,$5,$7
        ADD     $10,$10,1
        STO     $10,$5,$7       % S[col]++
        POP     0,0

% Cover($0 = c)
Cover   LDA     $1,DL
        LDA     $2,DR
        LDA     $3,DU
        LDA     $4,DD
        LDA     $5,DC
        LDA     $6,DS
        SL      $7,$0,3
        LDO     $8,$1,$7        % L[c]
        LDO     $9,$2,$7        % R[c]
        SL      $10,$9,3
        STO     $8,$1,$10       % L[R[c]] = L[c]
        SL      $10,$8,3
        STO     $9,$2,$10       % R[L[c]] = R[c]
        LDO     $11,$4,$7       % i = D[c]
1H      CMP     $255,$11,$0
        BZ      $255,CovDone
        SL      $12,$11,3
        LDO     $13,$2,$12      % j = R[i]
2H      CMP     $255,$13,$11
        BZ      $255,3F
        SL      $14,$13,3
        LDO     $15,$3,$14      % U[j]
        LDO     $16,$4,$14      % D[j]
        LDO     $17,$5,$14      % C[j]
        SL      $18,$15,3
        STO     $16,$4,$18      % D[U[j]] = D[j]
        SL      $18,$16,3
        STO     $15,$3,$18      % U[D[j]] = U[j]
        SL      $18,$17,3
        LDO     $19,$6,$18
        SUB     $19,$19,1
        STO     $19,$6,$18      % S[C[j]]--
        LDO     $13,$2,$14      % j = R[j]
        JMP     2B
3H      LDO     $11,$4,$12      % i = D[i]
        JMP     1B
CovDone POP     0,0

% Uncover($0 = c)
Uncover LDA     $1,DL
        LDA     $2,DR
        LDA     $3,DU
        LDA     $4,DD
        LDA     $5,DC
        LDA     $6,DS
        SL      $7,$0,3
        LDO     $11,$3,$7       % i = U[c]
1H      CMP     $255,$11,$0
        BZ      $255,UncDone
        SL      $12,$11,3
        LDO     $13,$1,$12      % j = L[i]
2H      CMP     $255,$13,$11
        BZ      $255,3F
        SL      $14,$13,3
        LDO     $15,$3,$14      % U[j]
        LDO     $16,$4,$14      % D[j]
        LDO     $17,$5,$14      % C[j]
        SL      $18,$17,3
        LDO     $19,$6,$18
        ADD     $19,$19,1
        STO     $19,$6,$18      % S[C[j]]++
        SL      $18,$16,3
        STO     $13,$3,$18      % U[D[j]] = j
        SL      $18,$15,3
        STO     $13,$4,$18      % D[U[j]] = j
        LDO     $13,$1,$14      % j = L[j]
        JMP     2B
3H      LDO     $11,$3,$12      % i = U[i]
        JMP     1B
UncDone LDO     $8,$1,$7
        LDO     $9,$2,$7
        SL      $10,$9,3
        STO     $0,$1,$10       % L[R[c]] = c
        SL      $10,$8,3
        STO     $0,$2,$10       % R[L[c]] = c
        POP     0,0

% Search() — Algorithm X with MRV (minimum-size primary column heuristic)
Search  LDA     $0,DR
        LDO     $1,$0,0         % R[0]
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
        % Choose primary column c with minimum S[c]
        SET     $7,$1           % bestC = R[0]
        SL      $8,$7,3
        LDO     $9,$3,$8        % bestS = S[bestC]
        LDO     $10,$0,$8       % cur = R[bestC]
PickLp  BZ      $10,Picked
        SL      $11,$10,3
        LDO     $12,$3,$11
        CMP     $255,$12,$9
        BNN     $255,PickNxt
        SET     $9,$12
        SET     $7,$10
PickNxt LDO     $10,$0,$11
        JMP     PickLp

Picked  BZ      $9,SRet         % dead end: S[bestC] == 0
        SET     $11,$7
        PUSHJ   $10,Cover

        SL      $8,$7,3
        LDO     $9,$4,$8        % r = D[bestC]
RowLp   CMP     $255,$9,$7
        BZ      $255,UnCovC
        % Cover all other columns in row r
        SL      $10,$9,3
        LDO     $11,$0,$10      % j = R[r]
CovRow  CMP     $255,$11,$9
        BZ      $255,RecX
        SL      $12,$11,3
        LDO     $14,$5,$12      % C[j]
        PUSHJ   $13,Cover
        LDO     $11,$0,$12      % j = R[j]
        JMP     CovRow

RecX    PUSHJ   $13,Search

        % Uncover all other columns in row r (in reverse L order!)
        SL      $10,$9,3
        LDO     $11,$6,$10      % j = L[r]
UncRow  CMP     $255,$11,$9
        BZ      $255,NextR
        SL      $12,$11,3
        LDO     $14,$5,$12      % C[j]
        PUSHJ   $13,Uncover
        LDO     $11,$6,$12      % j = L[j]
        JMP     UncRow

NextR   SL      $10,$9,3
        LDO     $9,$4,$10       % r = D[r]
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
