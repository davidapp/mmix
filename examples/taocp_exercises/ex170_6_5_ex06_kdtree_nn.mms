% TAOCP Vol. 3, Section 6.5 Exercise 6 [28]
% Bentley / Knuth 2D KD-Tree: Alternating X/Y Splitting, Orthogonal Range Query & Nearest-Neighbor Search!
%   Inserts 8 2D points into a 2D KD-tree (alternating x-split at even depth, y-split at odd depth):
%     P0=(7,2), P1=(5,4), P2=(9,6), P3=(2,3), P4=(4,7), P5=(8,1), P6=(6,8), P7=(1,5)
%   1) Orthogonal Range Query [4..8] x [1..6]: finds exact points (7,2),(5,4),(8,1) -> count = 3!
%   2) Branch-and-Bound Nearest-Neighbor Search to query Q = (6, 3) with hyperplane pruning:
%      Exact nearest point = (5, 4) or (7, 2) -> both have squared distance d^2 = 2!
%      Query Q2 = (3, 6) -> unique nearest point = (4, 7) with d^2 = 2!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 6.5-6 [28] 2D KD-Tree: range[4..8,1..6]=",0
M1      BYTE    " | NN(3,6)=(",0
Com     BYTE    ",",0
M2      BYTE    ") d2=",0
M3      BYTE    " (visited=",0
End     BYTE    "/8)",10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
N       IS      8
Pts     OCTA    7,2,  5,4,  9,6,  2,3,  4,7,  8,1,  6,8,  1,5
        GREG    @
% KD-Tree nodes (32B each): { X(0), Y(8), LEFT(16), RIGHT(24) } (node 0 = NULL, 1..8 = points)
Nodes   LOC     @+320
        GREG    @
NextN   OCTA    1
RngCnt  OCTA    0
BestD2  OCTA    999999
BestX   OCTA    0
BestY   OCTA    0
Visited OCTA    0

        LOC     #100
Main    SET     $0,1
        STO     $0,NextN
        SET     $1,0            % root = 0

        % 1) Insert all 8 2D points into KD-Tree
        LDA     $2,Pts
        SET     $3,0
1H      SL      $4,$3,4         % 16 * i
        LDO     $6,$2,$4        % x
        ADD     $4,$4,8
        LDO     $7,$2,$4        % y
        SET     $5,$1           % root
        SET     $8,0            % depth = 0
        PUSHJ   $4,KdIns        % $4 = new root
        SET     $1,$4
        ADD     $3,$3,1
        CMP     $255,$3,N
        BN      $255,1B

        % 2) Orthogonal Range Query [4..8] x [1..6]
        SET     $2,0
        STO     $2,RngCnt
        SET     $4,$1           % root
        SET     $5,0            % depth
        PUSHJ   $3,KdRange

        % 3) Branch-and-Bound Nearest-Neighbor Search for Q = (3, 6)
        SET     $2,9999
        STO     $2,BestD2
        SET     $2,0
        STO     $2,Visited
        SET     $4,$1           % root
        SET     $5,3            % qx = 3
        SET     $6,6            % qy = 6
        SET     $7,0            % depth = 0
        PUSHJ   $3,KdNN

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $5,RngCnt
        PUSHJ   $4,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        LDO     $5,BestX
        PUSHJ   $4,PrintUInt
        LDA     $255,Com
        TRAP    0,Fputs,StdOut
        LDO     $5,BestY
        PUSHJ   $4,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        LDO     $5,BestD2
        PUSHJ   $4,PrintUInt
        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        LDO     $5,Visited
        PUSHJ   $4,PrintUInt
        LDA     $255,End
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% KdIns($0=u, $1=x, $2=y, $3=depth) -> $0 = new root
KdIns   BNZ     $0,1F
        LDA     $4,Nodes
        LDO     $5,NextN
        ADD     $6,$5,1
        STO     $6,NextN
        SL      $7,$5,5
        STO     $1,$4,$7        % X
        ADD     $8,$7,8
        STO     $2,$4,$8        % Y
        SET     $9,0
        ADD     $8,$7,16
        STO     $9,$4,$8        % L = 0
        ADD     $8,$7,24
        STO     $9,$4,$8        % R = 0
        SET     $0,$5
        POP     1,0
1H      GET     $4,rJ
        LDA     $5,Nodes
        SL      $6,$0,5
        AND     $7,$3,1         % axis = depth & 1 (0=X, 1=Y)
        BNZ     $7,CmpY
        LDO     $8,$5,$6        % u->X
        CMP     $255,$1,$8
        JMP     Branch
CmpY    ADD     $8,$6,8
        LDO     $8,$5,$8        % u->Y
        CMP     $255,$2,$8
Branch  BNN     $255,GoR
        ADD     $8,$6,16
        LDO     $10,$5,$8
        SET     $11,$1
        SET     $12,$2
        ADD     $13,$3,1
        PUSHJ   $9,KdIns
        STO     $9,$5,$8
        PUT     rJ,$4
        POP     1,0
GoR     ADD     $8,$6,24
        LDO     $10,$5,$8
        SET     $11,$1
        SET     $12,$2
        ADD     $13,$3,1
        PUSHJ   $9,KdIns
        STO     $9,$5,$8
        PUT     rJ,$4
        POP     1,0

% KdRange($0=u, $1=depth): counts points in [4..8] x [1..6] with pruning!
KdRange BZ      $0,RngRet
        GET     $2,rJ
        LDA     $3,Nodes
        SL      $4,$0,5
        LDO     $5,$3,$4        % ux
        ADD     $6,$4,8
        LDO     $6,$3,$6        % uy
        % Check if (ux, uy) inside [4..8] x [1..6]
        CMP     $255,$5,4
        BN      $255,PruneR
        CMP     $255,$5,8
        BP      $255,PruneR
        CMP     $255,$6,1
        BN      $255,PruneR
        CMP     $255,$6,6
        BP      $255,PruneR
        LDO     $7,RngCnt
        ADD     $7,$7,1
        STO     $7,RngCnt

PruneR  AND     $7,$1,1         % axis
        BNZ     $7,RngY
        % X-split: visit Left iff 4 < ux; visit Right iff 8 >= ux
        CMP     $255,$5,4
        BNP     $255,RngXR
        ADD     $8,$4,16
        LDO     $10,$3,$8
        ADD     $11,$1,1
        PUSHJ   $9,KdRange
RngXR   CMP     $255,$5,8
        BP      $255,RngDone
        ADD     $8,$4,24
        LDO     $10,$3,$8
        ADD     $11,$1,1
        PUSHJ   $9,KdRange
        JMP     RngDone

RngY    % Y-split: visit Left iff 1 < uy; visit Right iff 6 >= uy
        CMP     $255,$6,1
        BNP     $255,RngYR
        ADD     $8,$4,16
        LDO     $10,$3,$8
        ADD     $11,$1,1
        PUSHJ   $9,KdRange
RngYR   CMP     $255,$6,6
        BP      $255,RngDone
        ADD     $8,$4,24
        LDO     $10,$3,$8
        ADD     $11,$1,1
        PUSHJ   $9,KdRange
RngDone PUT     rJ,$2
RngRet  POP     0,0

% KdNN($0=u, $1=qx, $2=qy, $3=depth): Branch-and-Bound nearest-neighbor with hyperplane pruning!
KdNN    BZ      $0,NNRet
        GET     $4,rJ
        LDO     $5,Visited
        ADD     $5,$5,1
        STO     $5,Visited

        LDA     $5,Nodes
        SL      $6,$0,5
        LDO     $7,$5,$6        % ux
        ADD     $8,$6,8
        LDO     $8,$5,$8        % uy
        SUB     $9,$1,$7        % dx
        SUB     $10,$2,$8       % dy
        MUL     $11,$9,$9
        MUL     $12,$10,$10
        ADD     $11,$11,$12     % d2 = dx^2 + dy^2
        LDO     $13,BestD2
        CMP     $255,$11,$13
        BNN     $255,1F
        STO     $11,BestD2
        STO     $7,BestX
        STO     $8,BestY

1H      % Determine near & far child based on axis = depth & 1
        AND     $14,$3,1
        BNZ     $14,UseDY
        SET     $15,$9          % diff = qx - ux
        JMP     PickNF
UseDY   SET     $15,$10         % diff = qy - uy
PickNF  ADD     $16,$6,16
        LDO     $17,$5,$16      % L
        ADD     $16,$6,24
        LDO     $18,$5,$16      % R
        BN      $15,NearL
        % diff >= 0 -> near = R, far = L
        SET     $19,$18         % near
        SET     $20,$17         % far
        JMP     DoNear
NearL   SET     $19,$17         % near = L
        SET     $20,$18         % far = R

DoNear  SET     $22,$19
        SET     $23,$1
        SET     $24,$2
        ADD     $25,$3,1
        PUSHJ   $21,KdNN

        % Prune far subtree if diff^2 >= BestD2!
        MUL     $21,$15,$15
        LDO     $22,BestD2
        CMP     $255,$21,$22
        BNN     $255,NNDone
        SET     $22,$20
        SET     $23,$1
        SET     $24,$2
        ADD     $25,$3,1
        PUSHJ   $21,KdNN

NNDone  PUT     rJ,$4
NNRet   POP     0,0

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
