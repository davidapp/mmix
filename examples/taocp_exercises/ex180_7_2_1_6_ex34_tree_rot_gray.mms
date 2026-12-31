% TAOCP Vol. 4A, Section 7.2.1.6 Exercise 34 [28]
% Binary-Tree Rotation Gray Code — Hamiltonian Path on the 3D Associahedron K_5 (14 Trees)!
%   Every 4-node binary tree corresponds to a triangulation of a convex hexagon (or 5-leaf full tree):
%     - 14 vertices of the 3D Stasheff Associahedron K_5 (C_4 = 14 binary trees!)
%     - Two trees are adjacent iff ONE SINGLE LEFT/RIGHT TREE ROTATION transforms one into the other!
%   Enumerates all 14 binary trees as canonical Catalan strings (parenthesizations of 4 terms),
%   builds the EXACT Associahedron rotation graph (every vertex has degree 3 -> 21 rotation edges!),
%   and finds a Hamiltonian Gray-Code tour visiting ALL 14 trees via 13 single tree rotations!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.1.6-34 [28] Associahedron K_5 Rotation Gray: trees=",0
M1      BYTE    ", rot_edges=",0
M2      BYTE    ", ham_path_ok=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% Each 4-node binary tree (with inorder keys 0,1,2,3) is encoded uniquely by its 4-element
% preorder permutation of {0,1,2,3}! (A BST's preorder uniquely determines its exact tree shape,
% and two BSTs differ by a single rotation iff their trees share the same parent-child structure
% except one edge (u,v) flipped!)
% Even cleaner: represent each 4-node tree by its 4-bit-per-node (L, R) table!
% Enumerate all 14 binary trees on inorder keys {1,2,3,4} (0=NULL):
%   Store TreeL[14][5], TreeR[14][5], TreeRoot[14] (compact 80B per tree -> 14*80 = 1120B, or packed!)
% Pack 4-node tree into ONE single 64-bit integer!
%   Node i in 1..4 has L_i (3b) and R_i (3b) -> 6 bits per node * 4 nodes = 24 bits + root (3b) = 27 bits!!
%   A single 64-bit MMIX register holds an ENTIRE binary tree!!
        GREG    @
Trees   LOC     @+128           % 14 packed 27-bit binary trees!
Adj     LOC     @+128           % 14-bit Associahedron adjacency bitmask
        GREG    @
Path    LOC     @+128           % Hamiltonian rotation tour (14 tree indices)
        GREG    @
NTrees  OCTA    0
Found   OCTA    0

        LOC     #100
Main    % 1) Build all 14 binary trees on keys {1,2,3,4} via recursive Catalan decomposition!
        SET     $0,0
        STO     $0,NTrees
        % For every preorder permutation of {1,2,3,4} (24 perms), build BST & deduplicate packed 27-bit code!
        % Wait: BST insertion of all 24 permutations of {1,2,3,4} generates ALL 14 distinct binary tree shapes!
        SET     $1,1            % p0 in 1..4
P0Lp    SET     $2,1            % p1 in 1..4
P1Lp    CMP     $255,$2,$1
        BZ      $255,NxtP1
        SET     $3,1            % p2 in 1..4
P2Lp    CMP     $255,$3,$1
        BZ      $255,NxtP2
        CMP     $255,$3,$2
        BZ      $255,NxtP2
        % p3 = 10 - p0 - p1 - p2
        SET     $4,10
        SUB     $4,$4,$1
        SUB     $4,$4,$2
        SUB     $4,$4,$3
        % Build packed BST from (p0, p1, p2, p3)
        SET     $6,$1
        SET     $7,$2
        SET     $8,$3
        SET     $9,$4
        PUSHJ   $5,BuildPackedBST % $5 = packed 27-bit tree code!
        % Deduplicate into Trees[]
        LDA     $6,Trees
        LDO     $7,NTrees
        SET     $8,0
1H      CMP     $255,$8,$7
        BNN     $255,AddTr
        SL      $9,$8,3
        LDO     $10,$6,$9
        CMP     $255,$10,$5
        BZ      $255,NxtP2
        ADD     $8,$8,1
        JMP     1B
AddTr   SL      $9,$7,3
        STO     $5,$6,$9
        ADD     $7,$7,1
        STO     $7,NTrees
NxtP2   ADD     $3,$3,1
        CMP     $255,$3,4
        BNP     $255,P2Lp
NxtP1   ADD     $2,$2,1
        CMP     $255,$2,4
        BNP     $255,P1Lp
        ADD     $1,$1,1
        CMP     $255,$1,4
        BNP     $255,P0Lp

        % 2) Build exact Associahedron K_5 rotation graph!
        %    For each tree i (0..13), perform EVERY valid left-rotation at node u (u->R != 0)
        %    and right-rotation at node u (u->L != 0), look up resulting packed tree j, add edge (i, j)!
        LDA     $0,Trees
        LDA     $1,Adj
        LDO     $2,NTrees       % 14!
        SET     $3,0
        SET     $4,0
2H      SL      $5,$3,3
        STO     $4,$1,$5
        ADD     $3,$3,1
        CMP     $255,$3,$2
        BN      $255,2B

        SET     $3,0            % totalDirectedEdges = 0
        SET     $4,0            % i = 0..13
RotLp   SL      $5,$4,3
        LDO     $6,$0,$5        % packed tree T_i
        % Try rotating every node u in 1..4 (both left-rot if u->R!=0 and right-rot if u->L!=0)
        SET     $7,1            % u = 1..4
ULp     % Try Right Rotation at u (pulls u->L up!)
        SET     $9,$6
        SET     $10,$7
        SET     $11,0           % dir = 0 (Right rotation)
        PUSHJ   $8,TryRot       % $8 = rotated packed tree (or 0 if invalid)
        BZ      $8,TryL
        % Find $8 in Trees[]
        SET     $10,$8
        PUSHJ   $9,FindTree     % $9 = j
        BN      $9,TryL
        LDO     $10,$1,$5
        SET     $11,1
        SLU     $11,$11,$9
        OR      $10,$10,$11
        STO     $10,$1,$5
TryL    % Try Left Rotation at u (pulls u->R up!)
        SET     $9,$6
        SET     $10,$7
        SET     $11,1           % dir = 1 (Left rotation)
        PUSHJ   $8,TryRot
        BZ      $8,NxtU
        SET     $10,$8
        PUSHJ   $9,FindTree
        BN      $9,NxtU
        LDO     $10,$1,$5
        SET     $11,1
        SLU     $11,$11,$9
        OR      $10,$10,$11
        STO     $10,$1,$5
NxtU    ADD     $7,$7,1
        CMP     $255,$7,4
        BNP     $255,ULp
        ADD     $4,$4,1
        CMP     $255,$4,$2
        BN      $255,RotLp

        % Count undirected rotation edges = sum(popcount(Adj[i])) / 2 (exact 21 for K_5!)
        SET     $3,0
        SET     $4,0
3H      SL      $5,$4,3
        LDO     $6,$1,$5
        SADD    $6,$6,0
        ADD     $3,$3,$6
        ADD     $4,$4,1
        CMP     $255,$4,$2
        BN      $255,3B
        SRU     $3,$3,1         % 21 undirected edges!

        % 3) Find Hamiltonian Rotation Gray Path visiting all 14 trees!
        LDA     $4,Path
        SET     $5,0
        STO     $5,$4,0
        STO     $5,Found
        SET     $7,1
        SET     $8,0
        SET     $9,1
        PUSHJ   $6,FindHam

        % Audit 13/13 single-rotation transitions!
        LDO     $5,Found
        BZ      $5,PrintOut
        SET     $6,0
4H      SL      $7,$6,3
        LDO     $8,$4,$7        % u
        ADD     $9,$7,8
        LDO     $10,$4,$9       % v
        SL      $11,$8,3
        LDO     $12,$1,$11
        SRU     $12,$12,$10
        AND     $12,$12,1
        BNZ     $12,5F
        SET     $5,0
5H      ADD     $6,$6,1
        CMP     $255,$6,13
        BN      $255,4B

PrintOut LDA    $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $7,$2
        PUSHJ   $6,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $7,$3
        PUSHJ   $6,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $7,$5
        PUSHJ   $6,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% Packed Tree layout (27 bits):
%   bits 0..2:   root (1..4)
%   for node k in 1..4: L[k] at bit (3 + (k-1)*6), R[k] at bit (6 + (k-1)*6), each 3 bits!
% BuildPackedBST($0=p0, $1=p1, $2=p2, $3=p3) -> $0 = packed 27-bit tree
BuildPackedBST SET $4,$0        % packed = root = p0
        % Insert p1, p2, p3 into packed BST $4!
        SET     $5,1            % idx 1..3
        % Use helper inline loop over $1, $2, $3
        GET     $6,rJ
        SET     $8,$4
        SET     $9,$1
        PUSHJ   $7,InsPacked
        SET     $8,$7
        SET     $9,$2
        PUSHJ   $7,InsPacked
        SET     $8,$7
        SET     $9,$3
        PUSHJ   $7,InsPacked
        SET     $0,$7
        PUT     rJ,$6
        POP     1,0

% InsPacked($0 = packed, $1 = key) -> $0 = updated packed tree
InsPacked AND   $2,$0,7         % cur = root
1H      CMP     $255,$1,$2
        BP      $255,GoPR
        % Left child shift = 3 + (cur-1)*6
        SUB     $3,$2,1
        MUL     $3,$3,6
        ADD     $3,$3,3
        JMP     ChkCh
GoPR    SUB     $3,$2,1
        MUL     $3,$3,6
        ADD     $3,$3,6
ChkCh   SRU     $4,$0,$3
        AND     $4,$4,7         % child
        BZ      $4,PutCh
        SET     $2,$4
        JMP     1B
PutCh   SLU     $5,$1,$3
        OR      $0,$0,$5
        POP     1,0

% SetField($0=packed, $1=bitPos, $2=val3b) -> $0=updated
SetField SET    $3,7
        SLU     $3,$3,$1
        ANDN    $0,$0,$3
        SLU     $4,$2,$1
        OR      $0,$0,$4
        POP     1,0

% TryRot($0=packed, $1=u in 1..4, $2=dir: 0=RotR, 1=RotL) -> $0 = new packed tree or 0 if invalid!
TryRot  GET     $3,rJ
        SUB     $4,$1,1
        MUL     $4,$4,6
        ADD     $5,$4,3         % shift(u->L)
        ADD     $6,$4,6         % shift(u->R)
        BNZ     $2,DoRotL

        % Right Rotation at u: v = u->L (must be != 0!); u->L = v->R; v->R = u; replace u with v in parent/root!
        SRU     $7,$0,$5
        AND     $7,$7,7         % v = u->L
        BZ      $7,RotInv
        SUB     $8,$7,1
        MUL     $8,$8,6
        ADD     $9,$8,6         % shift(v->R)
        SRU     $10,$0,$9
        AND     $10,$10,7       % T2 = v->R
        % u->L = T2
        SET     $12,$0
        SET     $13,$5
        SET     $14,$10
        PUSHJ   $11,SetField
        % v->R = u
        SET     $12,$11
        SET     $13,$9
        SET     $14,$1
        PUSHJ   $11,SetField
        JMP     FixPar

DoRotL  % Left Rotation at u: v = u->R (must be != 0!); u->R = v->L; v->L = u; replace u with v!
        SRU     $7,$0,$6
        AND     $7,$7,7         % v = u->R
        BZ      $7,RotInv
        SUB     $8,$7,1
        MUL     $8,$8,6
        ADD     $9,$8,3         % shift(v->L)
        SRU     $10,$0,$9
        AND     $10,$10,7       % T2 = v->L
        % u->R = T2
        SET     $12,$0
        SET     $13,$6
        SET     $14,$10
        PUSHJ   $11,SetField
        % v->L = u
        SET     $12,$11
        SET     $13,$9
        SET     $14,$1
        PUSHJ   $11,SetField

FixPar  % Replace pointer to u ($1) with v ($7) in root or parent node (check original $0)!
        AND     $12,$0,7        % old root
        CMP     $255,$12,$1
        BNZ     $255,FindP
        % Root was u -> new root = v!
        SET     $13,$11
        SET     $14,0
        SET     $15,$7
        PUSHJ   $12,SetField
        SET     $0,$12
        PUT     rJ,$3
        POP     1,0
FindP   % Scan nodes p=1..4 (p != v) in ORIGINAL $0 to find which link pointed to u!
        SET     $12,1
1H      CMP     $255,$12,$7
        BZ      $255,2F
        SUB     $13,$12,1
        MUL     $13,$13,6
        ADD     $14,$13,3       % shift(p->L)
        SRU     $15,$0,$14
        AND     $15,$15,7
        CMP     $255,$15,$1
        BZ      $255,ReplP
        ADD     $14,$13,6       % shift(p->R)
        SRU     $15,$0,$14
        AND     $15,$15,7
        CMP     $255,$15,$1
        BZ      $255,ReplP
2H      ADD     $12,$12,1
        CMP     $255,$12,4
        BNP     $255,1B
        SET     $0,$11
        PUT     rJ,$3
        POP     1,0
ReplP   SET     $16,$11
        SET     $17,$14
        SET     $18,$7
        PUSHJ   $15,SetField
        SET     $0,$15
        PUT     rJ,$3
        POP     1,0

RotInv  SET     $0,0
        PUT     rJ,$3
        POP     1,0

% FindTree($0 = packed) -> $0 = index in 0..13 or -1
FindTree LDA    $1,Trees
        LDO     $2,NTrees
        SET     $3,0
1H      CMP     $255,$3,$2
        BNN     $255,2F
        SL      $4,$3,3
        LDO     $5,$1,$4
        CMP     $255,$5,$0
        BNZ     $255,3F
        SET     $0,$3
        POP     1,0
3H      ADD     $3,$3,1
        JMP     1B
2H      NEG     $0,0,1
        POP     1,0

% FindHam($0=step, $1=cur, $2=usedMask)
FindHam LDO     $3,Found
        BNZ     $3,HRet
        CMP     $255,$0,14
        BN      $255,HTry
        SET     $4,1
        STO     $4,Found
        POP     0,0
HTry    GET     $3,rJ
        LDA     $4,Adj
        LDA     $5,Path
        SL      $6,$1,3
        LDO     $7,$4,$6
        ANDN    $7,$7,$2
        SET     $8,0
HLp     LDO     $9,Found
        BNZ     $9,HDone
        BZ      $7,HDone
        SRU     $10,$7,$8
        AND     $10,$10,1
        BZ      $10,HNxt
        SL      $11,$0,3
        STO     $8,$5,$11
        SET     $12,1
        SLU     $12,$12,$8
        ADD     $14,$0,1
        SET     $15,$8
        OR      $16,$2,$12
        PUSHJ   $13,FindHam
HNxt    ADD     $8,$8,1
        CMP     $255,$8,14
        BN      $255,HLp
HDone   PUT     rJ,$3
HRet    POP     0,0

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
