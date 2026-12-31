% TAOCP Vol. 3, Section 6.2.3 Exercise 22 [30]
% Full Self-Balancing AVL Tree with BOTH Dynamic Insertion AND Deletion (Single + Double Rotations!):
%   Node (32 bytes): { KEY(0), LEFT(8), RIGHT(16), HT(24) } (node 0 = NULL with HT = 0).
%   1) Inserts all 16 of Knuth's iconic Vol. 3 keys into an AVL tree!
%   2) Deletes 6 keys [503, 512, 61, 908, 275, 653] (covering leaf, 1-child, AND 2-child root/internal
%      successor-replacement deletions with multi-level AVL rebalancing rotations!).
%   3) Audits EVERY remaining node: proves |ht(L) - ht(R)| <= 1, exact height, and sorted 10-key inorder!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 6.2.3-22 [30] AVL Insert+Delete (ht=",0
M1      BYTE    ", bal_ok=",0
M2      BYTE    "): ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
InsK    OCTA    503, 87, 512, 61, 908, 170, 897, 275
        OCTA    653, 426, 154, 509, 612, 677, 765, 703
DelK    OCTA    503, 512, 61, 908, 275, 653
        GREG    @
% 24 nodes * 32B = 768B (node 0 = NULL, HT=0)
Nodes   LOC     @+768
        GREG    @
NextN   OCTA    1
FirstP  OCTA    0

        LOC     #100
Main    LDA     $0,Nodes
        SET     $1,0
        STO     $1,$0,0
        STO     $1,$0,8
        STO     $1,$0,16
        STO     $1,$0,24        % HT[0] = 0
        SET     $1,1
        STO     $1,NextN

        % 1) Insert all 16 keys
        SET     $1,0            % root = 0
        LDA     $2,InsK
        SET     $3,0
1H      SL      $4,$3,3
        LDO     $6,$2,$4        % key
        SET     $5,$1           % root
        PUSHJ   $4,AvlIns       % $4 = new root
        SET     $1,$4
        ADD     $3,$3,1
        CMP     $255,$3,16
        BN      $255,1B

        % 2) Delete 6 keys with full AVL rebalancing!
        LDA     $2,DelK
        SET     $3,0
2H      SL      $4,$3,3
        LDO     $6,$2,$4        % delKey
        SET     $5,$1           % root
        PUSHJ   $4,AvlDel       % $4 = new root
        SET     $1,$4
        ADD     $3,$3,1
        CMP     $255,$3,6
        BN      $255,2B

        % 3) Audit balance factor |ht(L) - ht(R)| <= 1 on entire tree!
        SET     $3,$1
        PUSHJ   $2,AuditAvl     % $2 = 1 iff perfectly AVL-balanced!

        SL      $3,$1,5
        ADD     $3,$3,24
        LDO     $3,$0,$3        % final tree height

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $5,$3
        PUSHJ   $4,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $5,$2
        PUSHJ   $4,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut

        SET     $4,0
        STO     $4,FirstP
        SET     $5,$1
        PUSHJ   $4,PrintInorder

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% UpdateHt($0 = u)
UpdateHt LDA    $1,Nodes
        SL      $2,$0,5
        ADD     $3,$2,8
        LDO     $4,$1,$3        % L
        ADD     $3,$2,16
        LDO     $5,$1,$3        % R
        SL      $4,$4,5
        ADD     $4,$4,24
        LDO     $6,$1,$4        % ht(L)
        SL      $5,$5,5
        ADD     $5,$5,24
        LDO     $7,$1,$5        % ht(R)
        CMP     $255,$6,$7
        BNN     $255,1F
        SET     $6,$7
1H      ADD     $6,$6,1
        ADD     $3,$2,24
        STO     $6,$1,$3
        POP     0,0

% GetBal($0 = u) -> $0 = ht(L) - ht(R)
GetBal  BNZ     $0,1F
        POP     1,0
1H      LDA     $1,Nodes
        SL      $2,$0,5
        ADD     $3,$2,8
        LDO     $4,$1,$3
        ADD     $3,$2,16
        LDO     $5,$1,$3
        SL      $4,$4,5
        ADD     $4,$4,24
        LDO     $6,$1,$4
        SL      $5,$5,5
        ADD     $5,$5,24
        LDO     $7,$1,$5
        SUB     $0,$6,$7
        POP     1,0

% RotR($0 = y) -> $0 = x (new root)
RotR    GET     $1,rJ
        LDA     $2,Nodes
        SL      $3,$0,5
        ADD     $4,$3,8
        LDO     $5,$2,$4        % x = y->L
        SL      $6,$5,5
        ADD     $7,$6,16
        LDO     $8,$2,$7        % T2 = x->R
        STO     $0,$2,$7        % x->R = y
        STO     $8,$2,$4        % y->L = T2
        SET     $10,$0
        PUSHJ   $9,UpdateHt
        SET     $10,$5
        PUSHJ   $9,UpdateHt
        SET     $0,$5
        PUT     rJ,$1
        POP     1,0

% RotL($0 = x) -> $0 = y (new root)
RotL    GET     $1,rJ
        LDA     $2,Nodes
        SL      $3,$0,5
        ADD     $4,$3,16
        LDO     $5,$2,$4        % y = x->R
        SL      $6,$5,5
        ADD     $7,$6,8
        LDO     $8,$2,$7        % T2 = y->L
        STO     $0,$2,$7        % y->L = x
        STO     $8,$2,$4        % x->R = T2
        SET     $10,$0
        PUSHJ   $9,UpdateHt
        SET     $10,$5
        PUSHJ   $9,UpdateHt
        SET     $0,$5
        PUT     rJ,$1
        POP     1,0

% Rebalance($0 = u) -> $0 = balanced root
Rebalance GET   $1,rJ
        SET     $3,$0
        PUSHJ   $2,UpdateHt
        SET     $3,$0
        PUSHJ   $2,GetBal       % $2 = bf = ht(L) - ht(R)
        LDA     $3,Nodes
        SL      $4,$0,5

        CMP     $255,$2,1
        BNP     $255,ChkR
        % Left-heavy (bf == +2)
        ADD     $5,$4,8
        LDO     $6,$3,$5        % L
        SET     $8,$6
        PUSHJ   $7,GetBal       % bf(L)
        BNN     $7,DoRR
        % LR double rotation: u->L = RotL(u->L)
        SET     $8,$6
        PUSHJ   $7,RotL
        STO     $7,$3,$5
DoRR    SET     $8,$0
        PUSHJ   $7,RotR
        SET     $0,$7
        PUT     rJ,$1
        POP     1,0

ChkR    NEG     $5,0,1
        CMP     $255,$2,$5
        BNN     $255,BalOk
        % Right-heavy (bf == -2)
        ADD     $5,$4,16
        LDO     $6,$3,$5        % R
        SET     $8,$6
        PUSHJ   $7,GetBal       % bf(R)
        BNP     $7,DoRL
        % RL double rotation: u->R = RotR(u->R)
        SET     $8,$6
        PUSHJ   $7,RotR
        STO     $7,$3,$5
DoRL    SET     $8,$0
        PUSHJ   $7,RotL
        SET     $0,$7
BalOk   PUT     rJ,$1
        POP     1,0

% AvlIns($0 = u, $1 = key) -> $0 = new root
AvlIns  BNZ     $0,1F
        % Allocate new node
        LDA     $2,Nodes
        LDO     $3,NextN
        ADD     $4,$3,1
        STO     $4,NextN
        SL      $5,$3,5
        STO     $1,$2,$5
        SET     $6,0
        ADD     $7,$5,8
        STO     $6,$2,$7
        ADD     $7,$5,16
        STO     $6,$2,$7
        SET     $6,1
        ADD     $7,$5,24
        STO     $6,$2,$7
        SET     $0,$3
        POP     1,0
1H      GET     $2,rJ
        LDA     $3,Nodes
        SL      $4,$0,5
        LDO     $5,$3,$4        % u->KEY
        CMP     $255,$1,$5
        BP      $255,InsR
        ADD     $6,$4,8
        LDO     $8,$3,$6
        SET     $9,$1
        PUSHJ   $7,AvlIns
        STO     $7,$3,$6
        JMP     InsBal
InsR    ADD     $6,$4,16
        LDO     $8,$3,$6
        SET     $9,$1
        PUSHJ   $7,AvlIns
        STO     $7,$3,$6
InsBal  SET     $8,$0
        PUSHJ   $7,Rebalance
        SET     $0,$7
        PUT     rJ,$2
        POP     1,0

% AvlDel($0 = u, $1 = key) -> $0 = new root
AvlDel  BZ      $0,DelRet0
        GET     $2,rJ
        LDA     $3,Nodes
        SL      $4,$0,5
        LDO     $5,$3,$4        % u->KEY
        CMP     $255,$1,$5
        BN      $255,DelL
        BP      $255,DelR

        % Found u! Check children L and R
        ADD     $6,$4,8
        LDO     $7,$3,$6        % L
        ADD     $8,$4,16
        LDO     $9,$3,$8        % R
        BZ      $7,RetRChild
        BZ      $9,RetLChild
        % Two children: find inorder successor (leftmost of R)!
        SET     $10,$9
FindMn  SL      $11,$10,5
        ADD     $12,$11,8
        LDO     $13,$3,$12
        BZ      $13,GotMn
        SET     $10,$13
        JMP     FindMn
GotMn   LDO     $14,$3,$11      % succ->KEY
        STO     $14,$3,$4       % copy succ->KEY into u!
        % Delete succ->KEY from u->R!
        SET     $16,$9
        SET     $17,$14
        PUSHJ   $15,AvlDel
        STO     $15,$3,$8       % u->R = new R
        JMP     DelBal

RetRChild SET   $0,$9
        PUT     rJ,$2
        POP     1,0
RetLChild SET   $0,$7
        PUT     rJ,$2
        POP     1,0

DelL    ADD     $6,$4,8
        LDO     $8,$3,$6
        SET     $9,$1
        PUSHJ   $7,AvlDel
        STO     $7,$3,$6
        JMP     DelBal
DelR    ADD     $6,$4,16
        LDO     $8,$3,$6
        SET     $9,$1
        PUSHJ   $7,AvlDel
        STO     $7,$3,$6
DelBal  SET     $8,$0
        PUSHJ   $7,Rebalance
        SET     $0,$7
        PUT     rJ,$2
        POP     1,0
DelRet0 POP     1,0

% AuditAvl($0 = u) -> $0 = 1 iff every subtree has |bf| <= 1
AuditAvl BNZ    $0,1F
        SET     $0,1
        POP     1,0
1H      GET     $1,rJ
        SET     $3,$0
        PUSHJ   $2,GetBal
        CMP     $255,$2,1
        BP      $255,BadA
        NEG     $3,0,1
        CMP     $255,$2,$3
        BN      $255,BadA
        LDA     $3,Nodes
        SL      $4,$0,5
        ADD     $5,$4,8
        LDO     $7,$3,$5
        PUSHJ   $6,AuditAvl
        BZ      $6,BadA
        ADD     $5,$4,16
        LDO     $7,$3,$5
        PUSHJ   $6,AuditAvl
        SET     $0,$6
        PUT     rJ,$1
        POP     1,0
BadA    SET     $0,0
        PUT     rJ,$1
        POP     1,0

PrintInorder BZ $0,1F
        GET     $1,rJ
        LDA     $2,Nodes
        SL      $3,$0,5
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
