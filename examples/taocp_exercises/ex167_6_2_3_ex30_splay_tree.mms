% TAOCP Vol. 3, Section 6.2.3 Exercise 30 [30]
% Sleator-Tarjan Top-Down Splay Tree (Self-Adjusting BST with Zig, Zig-Zig & Zig-Zag Rotations!):
%   Node (24 bytes): { KEY(0), LEFT(8), RIGHT(16) } (node 0 = NULL / top-down Header sentinel!).
%   1) Inserts all 16 of Knuth's iconic Vol. 3 keys via Top-Down Splay-Insert!
%   2) Accesses key 61 (splaying it directly to the root -> RootKey == 61!), then accesses 653 (RootKey == 653)!
%   3) Prints exact sorted 16-key inorder traversal proving full BST integrity after all splay rotations!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 6.2.3-30 [30] Splay Tree (rootAfter653=",0
Mid     BYTE    "): ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Keys    OCTA    503, 87, 512, 61, 908, 170, 897, 275
        OCTA    653, 426, 154, 509, 612, 677, 765, 703
N       IS      16
        GREG    @
% 24 nodes * 24B = 576B (node 0 = top-down Splay dummy sentinel Header!)
Nodes   LOC     @+576
        GREG    @
NextN   OCTA    1
FirstP  OCTA    0

        LOC     #100
Main    SET     $0,1
        STO     $0,NextN
        SET     $1,0            % root = 0

        % 1) Insert all 16 keys via Top-Down Splay!
        LDA     $2,Keys
        SET     $3,0
1H      SL      $4,$3,3
        LDO     $6,$2,$4
        SET     $5,$1
        PUSHJ   $4,SplayIns
        SET     $1,$4
        ADD     $3,$3,1
        CMP     $255,$3,N
        BN      $255,1B

        % 2) Splay(root, 61) then Splay(root, 653) -> root->KEY MUST be 653!
        SET     $3,$1
        SET     $4,61
        PUSHJ   $2,Splay
        SET     $1,$2
        SET     $3,$1
        SET     $4,653
        PUSHJ   $2,Splay
        SET     $1,$2

        LDA     $2,Nodes
        MUL     $3,$1,24
        LDO     $4,$2,$3        % root->KEY = 653!

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $6,$4
        PUSHJ   $5,PrintUInt
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut

        SET     $5,0
        STO     $5,FirstP
        SET     $6,$1
        PUSHJ   $5,PrintInorder

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% Splay($0 = t, $1 = key) -> $0 = new root after Sleator-Tarjan Top-Down Splay!
Splay   BZ      $0,SplRet
        LDA     $2,Nodes
        % Node 0 is dummy Header: Header->L = 0, Header->R = 0; LMax = 0, RMin = 0
        SET     $3,0
        STO     $3,$2,8         % Header->L = 0
        STO     $3,$2,16        % Header->R = 0
        SET     $4,0            % LMax = 0
        SET     $5,0            % RMin = 0

SplLp   MUL     $6,$0,24        % off(t)
        LDO     $7,$2,$6        % t->KEY
        CMP     $255,$1,$7
        BZ      $255,SplAsm
        BP      $255,GoRight

        % key < t->KEY
        ADD     $8,$6,8
        LDO     $9,$2,$8        % y = t->L
        BZ      $9,SplAsm
        MUL     $10,$9,24
        LDO     $11,$2,$10      % y->KEY
        CMP     $255,$1,$11
        BNN     $255,LinkR      % Zig only
        % Zig-Zig Rotate Right: t->L = y->R; y->R = t; t = y
        ADD     $12,$10,16
        LDO     $13,$2,$12      % y->R
        STO     $13,$2,$8       % t->L = y->R
        STO     $0,$2,$12       % y->R = t
        SET     $0,$9           % t = y
        MUL     $6,$0,24
        ADD     $8,$6,8
        LDO     $9,$2,$8        % new t->L
        BZ      $9,SplAsm
LinkR   % Link right: RMin->L = t; RMin = t; t = t->L
        MUL     $14,$5,24
        ADD     $14,$14,8
        STO     $0,$2,$14
        SET     $5,$0
        SET     $0,$9
        JMP     SplLp

GoRight ADD     $8,$6,16
        LDO     $9,$2,$8        % y = t->R
        BZ      $9,SplAsm
        MUL     $10,$9,24
        LDO     $11,$2,$10      % y->KEY
        CMP     $255,$1,$11
        BNP     $255,LinkL      % Zig only
        % Zig-Zig Rotate Left: t->R = y->L; y->L = t; t = y
        ADD     $12,$10,8
        LDO     $13,$2,$12      % y->L
        STO     $13,$2,$8       % t->R = y->L
        STO     $0,$2,$12       % y->L = t
        SET     $0,$9           % t = y
        MUL     $6,$0,24
        ADD     $8,$6,16
        LDO     $9,$2,$8        % new t->R
        BZ      $9,SplAsm
LinkL   % Link left: LMax->R = t; LMax = t; t = t->R
        MUL     $14,$4,24
        ADD     $14,$14,16
        STO     $0,$2,$14
        SET     $4,$0
        SET     $0,$9
        JMP     SplLp

SplAsm  % Reassemble: LMax->R = t->L; RMin->L = t->R; t->L = Header->R; t->R = Header->L!
        MUL     $6,$0,24
        ADD     $8,$6,8
        LDO     $9,$2,$8        % t->L
        ADD     $10,$6,16
        LDO     $11,$2,$10      % t->R
        MUL     $12,$4,24
        ADD     $12,$12,16
        STO     $9,$2,$12       % LMax->R = t->L
        MUL     $13,$5,24
        ADD     $13,$13,8
        STO     $11,$2,$13      % RMin->L = t->R
        LDO     $14,$2,16       % Header->R (root of Left tree!)
        LDO     $15,$2,8        % Header->L (root of Right tree!)
        STO     $14,$2,$8       % t->L = Header->R
        STO     $15,$2,$10      % t->R = Header->L
SplRet  POP     1,0

% SplayIns($0 = root, $1 = key) -> $0 = new root
SplayIns GET    $2,rJ
        LDA     $3,Nodes
        LDO     $4,NextN
        ADD     $5,$4,1
        STO     $5,NextN
        MUL     $6,$4,24
        STO     $1,$3,$6
        SET     $7,0
        ADD     $8,$6,8
        STO     $7,$3,$8
        ADD     $8,$6,16
        STO     $7,$3,$8
        BZ      $0,RetNew

        % Splay(root, key)
        SET     $9,$0
        SET     $10,$1
        PUSHJ   $8,Splay        % $8 = splayed root t
        MUL     $9,$8,24
        LDO     $10,$3,$9       % t->KEY
        CMP     $255,$1,$10
        BP      $255,InsGT
        % key < t->KEY: new->L = t->L, new->R = t, t->L = 0
        ADD     $11,$9,8
        LDO     $12,$3,$11      % t->L
        ADD     $13,$6,8
        STO     $12,$3,$13      % new->L = t->L
        ADD     $13,$6,16
        STO     $8,$3,$13       % new->R = t
        SET     $7,0
        STO     $7,$3,$11       % t->L = 0
        JMP     RetNew
InsGT   % key > t->KEY: new->R = t->R, new->L = t, t->R = 0
        ADD     $11,$9,16
        LDO     $12,$3,$11      % t->R
        ADD     $13,$6,16
        STO     $12,$3,$13      % new->R = t->R
        ADD     $13,$6,8
        STO     $8,$3,$13       % new->L = t
        SET     $7,0
        STO     $7,$3,$11       % t->R = 0
RetNew  SET     $0,$4
        PUT     rJ,$2
        POP     1,0

PrintInorder BZ $0,1F
        GET     $1,rJ
        LDA     $2,Nodes
        MUL     $3,$0,24
        ADD     $4,$3,8
        LDO     $6,$2,$4
        PUSHJ   $5,PrintInorder
        LDO     $5,FirstP
        BZ      $5,2F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
2H      SET     $5,1
        STO     $5,FirstP
        LDO     $6,$2,$3
        PUSHJ   $5,PrintUInt
        ADD     $4,$3,16
        LDO     $6,$2,$4
        PUSHJ   $5,PrintInorder
        PUT     rJ,$1
1H      POP     0,0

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
