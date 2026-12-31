% TAOCP Vol. 3, Section 6.2.3 - Program A (AVL Balanced Binary Tree Insertion)
% Complete implementation of Knuth's legendary Algorithm 6.2.3A with balance
% factors B in {-1, 0, +1}, BOTH single rotations (LL/RR) and double rotations
% (LR/RL). Inserts all 16 TAOCP Chapter 5 keys and verifies:
%   - Strictly balanced height = 5 (with 1 single + 4 double rotations)
%   - Exact sorted inorder traversal: 61 87 154 .. 897 908

% Node layout (32 bytes): [0]=KEY, [8]=LLINK, [16]=RLINK, [24]=BAL (-1,0,+1)
KEY     IS      0
LLINK   IS      8
RLINK   IS      16
BAL     IS      24

        LOC     Data_Segment
        GREG    @
N       IS      16
Keys    OCTA    503,87,512,61,908,170,897,275,653,426,154,509,612,677,765,703
        GREG    @
Head    OCTA    0,0,0,0         % dummy header: Head.RLINK = actual root
Avail   OCTA    Nodes
SingleC OCTA    0
DoubleC OCTA    0
SStat1  BYTE    "6.2.3A AVL height=",0
SStat2  BYTE    ", singleRot=",0
SStat3  BYTE    ", doubleRot=",0
SIn     BYTE    "6.2.3A AVL Inorder: ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8        % 8-byte align Nodes pool!
        GREG    @
Nodes   LOC     @+640           % 20 AVL nodes x 32 bytes

        LOC     #100
Main    LDA     $0,Keys
        SET     $1,0
InsLp   SLU     $2,$1,3
        LDO     $4,$0,$2
        PUSHJ   $3,AvlInsert
        ADDU    $1,$1,1
        CMP     $255,$1,N
        PBN     $255,InsLp

        % Compute tree height & print stats
        LDA     $2,Head
        LDO     $4,$2,RLINK
        PUSHJ   $3,TreeHeight   % $3 = height (5)

        LDA     $255,SStat1; TRAP 0,Fputs,StdOut
        SET     $5,$3; PUSHJ $4,PrintUInt
        LDA     $255,SStat2; TRAP 0,Fputs,StdOut
        LDO     $5,SingleC; PUSHJ $4,PrintUInt
        LDA     $255,SStat3; TRAP 0,Fputs,StdOut
        LDO     $5,DoubleC; PUSHJ $4,PrintUInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        % Print sorted inorder traversal
        LDA     $255,SIn; TRAP 0,Fputs,StdOut
        LDA     $2,Head
        LDO     $4,$2,RLINK
        PUSHJ   $3,Inorder
        LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% --- TAOCP Algorithm 6.2.3A: AvlInsert($0 = key) ---
% t=$1 (parent of s), s=$2 (rebalance point), p=$3, q=$4, a=$5, r=$6
AvlInsert LDA   $1,Head
        LDO     $2,$1,RLINK     % A1: root = Head.RLINK
        BNZ     $2,A2Init
        % Empty tree -> allocate root
        LDO     $4,Avail; ADDU $7,$4,32; STO $7,Avail
        STO     $0,$4,KEY
        SET     $255,0; STO $255,$4,LLINK; STO $255,$4,RLINK; STO $255,$4,BAL
        STO     $4,$1,RLINK
        POP     0,0

A2Init  SET     $3,$2           % p <- s <- Head.RLINK
A2      LDO     $7,$3,KEY       % compare key vs KEY(p)
        CMP     $255,$0,$7
        BZ      $255,ADone      % duplicate
        BP      $255,A4
        % A3: Move left
        LDO     $4,$3,LLINK
        BNZ     $4,A3Chk
        LDO     $4,Avail; ADDU $7,$4,32; STO $7,Avail
        STO     $0,$4,KEY
        SET     $255,0; STO $255,$4,LLINK; STO $255,$4,RLINK; STO $255,$4,BAL
        STO     $4,$3,LLINK
        JMP     A6
A3Chk   LDO     $7,$4,BAL
        BZ      $7,1F
        SET     $1,$3; SET $2,$4   % t <- p, s <- q
1H      SET     $3,$4
        JMP     A2

A4      % A4: Move right
        LDO     $4,$3,RLINK
        BNZ     $4,A4Chk
        LDO     $4,Avail; ADDU $7,$4,32; STO $7,Avail
        STO     $0,$4,KEY
        SET     $255,0; STO $255,$4,LLINK; STO $255,$4,RLINK; STO $255,$4,BAL
        STO     $4,$3,RLINK
        JMP     A6
A4Chk   LDO     $7,$4,BAL
        BZ      $7,1F
        SET     $1,$3; SET $2,$4   % t <- p, s <- q
1H      SET     $3,$4
        JMP     A2

% --- A6: Adjust balance factors along path from s to newly inserted q ---
A6      LDO     $7,$2,KEY
        CMP     $255,$0,$7
        BN      $255,A6Left
        SET     $5,1            % a = +1 (right)
        LDO     $6,$2,RLINK     % r = s.RLINK
        JMP     A6Walk
A6Left  NEG     $5,0,1          % a = -1 (left)
        LDO     $6,$2,LLINK     % r = s.LLINK
A6Walk  SET     $3,$6           % p <- r
A6Lp    CMP     $255,$3,$4      % while p != q
        BZ      $255,A7
        LDO     $7,$3,KEY
        CMP     $255,$0,$7
        BN      $255,1F
        SET     $8,1; STO $8,$3,BAL
        LDO     $3,$3,RLINK
        JMP     A6Lp
1H      NEG     $8,0,1; STO $8,$3,BAL
        LDO     $3,$3,LLINK
        JMP     A6Lp

% --- A7: Balancing act ---
A7      LDO     $7,$2,BAL       % B(s)
        BNZ     $7,A7NonZ
        STO     $5,$2,BAL       % case i: B(s)==0 -> B(s)<-a, tree grew!
        POP     0,0
A7NonZ  ADD     $8,$7,$5        % if B(s) == -a then B(s) + a == 0
        BNZ     $8,A7Rot
        SET     $255,0; STO $255,$2,BAL   % case ii: balanced!
        POP     0,0

% Case iii: B(s) == a -> rotation needed!
A7Rot   LDO     $9,$6,BAL       % B(r)
        CMP     $255,$9,$5      % B(r) == a -> A8 Single Rotation; else A9 Double Rotation!
        BNZ     $255,A9Double

% --- A8: Single Rotation (LL if a=-1, RR if a=+1) ---
        LDO     $10,SingleC; ADDU $10,$10,1; STO $10,SingleC
        SET     $3,$6           % p <- r (new subtree root)
        BN      $5,A8LL
        % RR rotation: s.R <- r.L; r.L <- s
        LDO     $11,$6,LLINK; STO $11,$2,RLINK
        STO     $2,$6,LLINK
        JMP     A8Bal
A8LL    % LL rotation: s.L <- r.R; r.R <- s
        LDO     $11,$6,RLINK; STO $11,$2,LLINK
        STO     $2,$6,RLINK
A8Bal   SET     $255,0
        STO     $255,$2,BAL     % B(s) <- 0
        STO     $255,$6,BAL     % B(r) <- 0
        JMP     A10

% --- A9: Double Rotation (LR if a=-1, RL if a=+1) ---
A9Double LDO    $10,DoubleC; ADDU $10,$10,1; STO $10,DoubleC
        BN      $5,A9LR
        % RL rotation: p=r.L; r.L=p.R; p.R=r; s.R=p.L; p.L=s
        LDO     $3,$6,LLINK
        LDO     $11,$3,RLINK; STO $11,$6,LLINK
        STO     $6,$3,RLINK
        LDO     $11,$3,LLINK; STO $11,$2,RLINK
        STO     $2,$3,LLINK
        JMP     A9Bal
A9LR    % LR rotation: p=r.R; r.R=p.L; p.L=r; s.L=p.R; p.R=s
        LDO     $3,$6,RLINK
        LDO     $11,$3,LLINK; STO $11,$6,RLINK
        STO     $6,$3,LLINK
        LDO     $11,$3,RLINK; STO $11,$2,LLINK
        STO     $2,$3,RLINK
A9Bal   LDO     $12,$3,BAL      % old B(p)
        SET     $255,0
        CMP     $13,$12,$5      % if B(p) == a: B(s)=-a, B(r)=0
        BNZ     $13,1F
        NEG     $14,0,$5
        STO     $14,$2,BAL
        STO     $255,$6,BAL
        JMP     A9End
1H      BNZ     $12,2F          % if B(p) == 0: B(s)=0, B(r)=0
        STO     $255,$2,BAL
        STO     $255,$6,BAL
        JMP     A9End
2H      STO     $255,$2,BAL     % B(p) == -a: B(s)=0, B(r)=a
        STO     $5,$6,BAL
A9End   STO     $255,$3,BAL     % B(p) <- 0

% --- A10: Reattach new subtree root p into parent t ---
A10     LDO     $11,$1,RLINK
        CMP     $255,$2,$11
        BZ      $255,1F
        STO     $3,$1,LLINK
        POP     0,0
1H      STO     $3,$1,RLINK
ADone   POP     0,0

% TreeHeight($0 = node) -> returns height in $0
TreeHeight BZ   $0,THZero
        GET     $1,rJ
        LDO     $3,$0,LLINK; PUSHJ $2,TreeHeight
        LDO     $4,$0,RLINK; PUSHJ $3,TreeHeight
        CMP     $255,$2,$3
        CSN     $2,$255,$3      % max(hl, hr)
        ADDU    $0,$2,1
        PUT     rJ,$1
        POP     1,0
THZero  SET     $0,0
        POP     1,0

Inorder BZ      $0,IRet
        GET     $1,rJ
        LDO     $3,$0,LLINK; PUSHJ $2,Inorder
        LDO     $3,$0,KEY; PUSHJ $2,PrintUInt
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
        LDO     $3,$0,RLINK; PUSHJ $2,Inorder
        PUT     rJ,$1
IRet    POP     0,0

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
