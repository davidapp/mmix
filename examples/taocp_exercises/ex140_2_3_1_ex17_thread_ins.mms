% TAOCP Vol. 1, Section 2.3.1 Algorithm I / Exercise 17 [26]
% Fully Threaded Binary Search Tree: Dynamic Insertion (Alg I) + Bidirectional O(1)-Space Traversal!
%   Node (40 bytes): { KEY(0), LLINK(8), RLINK(16), LTAG(24), RTAG(32) }
%     TAG = 0: real child link; TAG = 1: thread pointer to inorder predecessor (L) or successor (R)!
%   Node 0 = Head sentinel (LLINK=root, LTAG=0 once non-empty; RLINK=0, RTAG=0).
%   Dynamically inserts 7 keys [50, 30, 70, 20, 40, 60, 80] maintaining threads at every step,
%   then walks FORWARD via InorderSucc (20..80) AND BACKWARD via InorderPred (80..20) with ZERO stack!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 2.3.1-17 [26] Threaded BST Insert: fwd=",0
Mid     BYTE    " | bwd=",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Keys    OCTA    50,30,70,20,40,60,80
NKeys   IS      7
        GREG    @
% 16 nodes * 40B = 640B (node 0 = Head sentinel)
Nodes   LOC     @+640
        GREG    @
NextN   OCTA    1

        LOC     #100
Main    LDA     $0,Nodes
        % Init Head sentinel (node 0): LLINK=0, LTAG=1 (empty), RLINK=0, RTAG=0
        SET     $1,0
        STO     $1,$0,0
        STO     $1,$0,8         % LLINK = 0 (points to self)
        STO     $1,$0,16        % RLINK = 0
        SET     $2,1
        STO     $2,$0,24        % LTAG = 1 (thread: empty tree!)
        STO     $1,$0,32        % RTAG = 0
        STO     $2,NextN

        % Dynamically insert all 7 keys maintaining both LTAG & RTAG threads!
        LDA     $1,Keys
        SET     $2,0
1H      SL      $3,$2,3
        LDO     $5,$1,$3
        PUSHJ   $4,ThreadIns
        ADD     $2,$2,1
        CMP     $255,$2,NKeys
        BN      $255,1B

        % 1) Forward traversal via InorderSucc (starting from Head=0!)
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $2,0            % cur = Head
        SET     $3,0            % first flag
FwdLp   SET     $5,$2
        PUSHJ   $4,InSucc
        SET     $2,$4
        BZ      $2,FwdDone
        BZ      $3,2F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
2H      SET     $3,1
        MUL     $6,$2,40
        LDO     $5,$0,$6
        PUSHJ   $4,PrintUInt
        JMP     FwdLp

FwdDone % 2) Backward traversal via InorderPred (starting from Head=0!)
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        SET     $2,0
        SET     $3,0
BwdLp   SET     $5,$2
        PUSHJ   $4,InPred
        SET     $2,$4
        BZ      $2,BwdDone
        BZ      $3,3F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
3H      SET     $3,1
        MUL     $6,$2,40
        LDO     $5,$0,$6
        PUSHJ   $4,PrintUInt
        JMP     BwdLp

BwdDone LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% ThreadIns($0 = key) — Knuth Alg I for symmetric threaded BST!
ThreadIns LDA   $1,Nodes
        LDO     $2,NextN
        ADD     $3,$2,1
        STO     $3,NextN
        MUL     $4,$2,40        % off(Q)
        STO     $0,$1,$4        % Q->KEY = key

        % Check if Head->LTAG == 1 (empty tree)
        LDO     $5,$1,24
        BZ      $5,FindPos
        % Insert Q as left child of Head (root!)
        SET     $6,0
        STO     $6,$1,24        % Head->LTAG = 0
        STO     $2,$1,8         % Head->LLINK = Q
        ADD     $7,$4,8
        STO     $6,$1,$7        % Q->LLINK = 0 (Head)
        ADD     $7,$4,16
        STO     $6,$1,$7        % Q->RLINK = 0 (Head)
        SET     $8,1
        ADD     $7,$4,24
        STO     $8,$1,$7        % Q->LTAG = 1
        ADD     $7,$4,32
        STO     $8,$1,$7        % Q->RTAG = 1
        POP     0,0

FindPos LDO     $5,$1,8         % P = root
1H      MUL     $6,$5,40        % off(P)
        LDO     $7,$1,$6        % P->KEY
        CMP     $255,$0,$7
        BP      $255,GoR
        % Go Left: if P->LTAG == 1, attach Q as left child of P!
        ADD     $8,$6,24
        LDO     $9,$1,$8        % P->LTAG
        BNZ     $9,AttachL
        ADD     $8,$6,8
        LDO     $5,$1,$8        % P = P->LLINK
        JMP     1B

GoR     ADD     $8,$6,32
        LDO     $9,$1,$8        % P->RTAG
        BNZ     $9,AttachR
        ADD     $8,$6,16
        LDO     $5,$1,$8        % P = P->RLINK
        JMP     1B

AttachL % Q->LLINK = P->LLINK, Q->LTAG = 1; Q->RLINK = P, Q->RTAG = 1; P->LLINK = Q, P->LTAG = 0
        ADD     $8,$6,8
        LDO     $10,$1,$8       % old P->LLINK (predecessor thread)
        ADD     $9,$4,8
        STO     $10,$1,$9
        SET     $11,1
        ADD     $9,$4,24
        STO     $11,$1,$9       % Q->LTAG = 1
        ADD     $9,$4,16
        STO     $5,$1,$9        % Q->RLINK = P
        ADD     $9,$4,32
        STO     $11,$1,$9       % Q->RTAG = 1
        STO     $2,$1,$8        % P->LLINK = Q
        SET     $11,0
        ADD     $8,$6,24
        STO     $11,$1,$8       % P->LTAG = 0
        POP     0,0

AttachR % Q->RLINK = P->RLINK, Q->RTAG = 1; Q->LLINK = P, Q->LTAG = 1; P->RLINK = Q, P->RTAG = 0
        ADD     $8,$6,16
        LDO     $10,$1,$8       % old P->RLINK (successor thread)
        ADD     $9,$4,16
        STO     $10,$1,$9
        SET     $11,1
        ADD     $9,$4,32
        STO     $11,$1,$9       % Q->RTAG = 1
        ADD     $9,$4,8
        STO     $5,$1,$9        % Q->LLINK = P
        ADD     $9,$4,24
        STO     $11,$1,$9       % Q->LTAG = 1
        STO     $2,$1,$8        % P->RLINK = Q
        SET     $11,0
        ADD     $8,$6,32
        STO     $11,$1,$8       % P->RTAG = 0
        POP     0,0

% InSucc($0 = P) -> $0 = inorder successor of P (0 = Head when done!)
% If P == 0 (Head): descend leftmost from Head->LLINK; else standard Knuth Alg S!
InSucc  LDA     $1,Nodes
        BNZ     $0,1F
        LDO     $2,$1,24
        BNZ     $2,RetZ         % empty tree
        LDO     $0,$1,8         % root
        JMP     LeftM
1H      MUL     $3,$0,40
        ADD     $4,$3,16
        LDO     $5,$1,$4        % Q = P->RLINK
        ADD     $4,$3,32
        LDO     $6,$1,$4        % P->RTAG
        SET     $0,$5
        BNZ     $6,RetS         % thread -> directly successor!
LeftM   MUL     $3,$0,40
        ADD     $4,$3,24
        LDO     $6,$1,$4        % Q->LTAG
        BNZ     $6,RetS
        ADD     $4,$3,8
        LDO     $0,$1,$4        % Q = Q->LLINK
        JMP     LeftM
RetZ    SET     $0,0
RetS    POP     1,0

% InPred($0 = P) -> $0 = inorder predecessor of P (0 = Head when done!)
InPred  LDA     $1,Nodes
        BNZ     $0,1F
        LDO     $2,$1,24
        BNZ     $2,RetPZ
        LDO     $0,$1,8         % root -> rightmost!
        JMP     RightM
1H      MUL     $3,$0,40
        ADD     $4,$3,8
        LDO     $5,$1,$4        % Q = P->LLINK
        ADD     $4,$3,24
        LDO     $6,$1,$4        % P->LTAG
        SET     $0,$5
        BNZ     $6,RetP
RightM  MUL     $3,$0,40
        ADD     $4,$3,32
        LDO     $6,$1,$4        % Q->RTAG
        BNZ     $6,RetP
        ADD     $4,$3,16
        LDO     $0,$1,$4        % Q = Q->RLINK
        JMP     RightM
RetPZ   SET     $0,0
RetP    POP     1,0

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
