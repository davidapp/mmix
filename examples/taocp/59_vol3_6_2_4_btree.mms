% TAOCP Vol. 3, Section 6.2.4 - Multiway B-Tree (2-3 Tree Insertion & Splitting)
% Balanced multiway search tree of order 3 (each node holds 1 or 2 keys and up to
% 3 children; overflowing 3-key nodes split and promote the median key upward!).
% Inserts all 16 TAOCP Chapter 5 keys, checks Find(653)=1 & Find(500)=0, height,
% and prints exact sorted multiway inorder traversal: 61 87 154 .. 897 908.

% Node layout (56 bytes, 8-byte aligned):
%   [0]=NK (1 or 2), [8]=K0, [16]=K1, [24]=C0, [32]=C1, [40]=C2, [48]=ISLEAF
NK      IS      0
K0      IS      8
K1      IS      16
C0      IS      24
C1      IS      32
C2      IS      40
ISLEAF  IS      48
BSZ     IS      56

        LOC     Data_Segment
        GREG    @
N       IS      16
Keys    OCTA    503,87,512,61,908,170,897,275,653,426,154,509,612,677,765,703
        GREG    @
Root    OCTA    0
Avail   OCTA    Nodes
S1      BYTE    "6.2.4 B-Tree(2-3) height=",0
S2      BYTE    ", Find(653,500)=",0
SIn     BYTE    "6.2.4 B-Tree Inorder: ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
        GREG    @
Nodes   LOC     @+1792          % 32 B-tree nodes x 56 bytes

        LOC     #100
Main    LDA     $0,Keys
        SET     $1,0
InsLp   SLU     $2,$1,3; LDO $4,$0,$2
        PUSHJ   $3,BTInsert
        ADDU    $1,$1,1
        CMP     $255,$1,N
        PBN     $255,InsLp

        % Measure height (all leaves at same depth in a B-Tree!)
        LDO     $2,Root
        SET     $3,0
HLp     BZ      $2,HDone
        ADDU    $3,$3,1
        LDO     $2,$2,C0
        JMP     HLp
HDone   LDA     $255,S1; TRAP 0,Fputs,StdOut
        SET     $5,$3; PUSHJ $4,PrintUInt
        LDA     $255,S2; TRAP 0,Fputs,StdOut
        SET     $5,653; PUSHJ $4,BTFind
        SET     $6,$4; PUSHJ $5,PrintUInt
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
        SET     $5,500; PUSHJ $4,BTFind
        SET     $6,$4; PUSHJ $5,PrintUInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        LDA     $255,SIn; TRAP 0,Fputs,StdOut
        LDO     $5,Root; PUSHJ $4,BTInorder
        LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% AllocBT($0=isLeaf) -> node ptr in $0
AllocBT LDO     $1,Avail; ADDU $2,$1,BSZ; STO $2,Avail
        SET     $255,0
        STO     $255,$1,NK; STO $255,$1,K0; STO $255,$1,K1
        STO     $255,$1,C0; STO $255,$1,C1; STO $255,$1,C2
        STO     $0,$1,ISLEAF
        SET     $0,$1
        POP     1,0

% BTInsert($0 = key): inserts into Root, creating a new root on top-level split
BTInsert GET    $1,rJ
        LDO     $2,Root
        BNZ     $2,HasRoot
        SET     $4,1; PUSHJ $3,AllocBT
        SET     $255,1; STO $255,$3,NK
        STO     $0,$3,K0
        STO     $3,Root
        PUT     rJ,$1
        POP     0,0
HasRoot SET     $4,$2; SET $5,$0
        % InsRec returns POP 3,0: hole $3 <- rightChild ($2), $4 <- splitFlag ($0), $5 <- promoKey ($1)
        PUSHJ   $3,InsRec
        BZ      $4,InsDone
        % Root split! Allocate new internal root with K0=promoKey, C0=oldRoot, C1=rightChild
        SET     $7,0; PUSHJ $6,AllocBT
        SET     $255,1; STO $255,$6,NK
        STO     $5,$6,K0
        STO     $2,$6,C0
        STO     $3,$6,C1
        STO     $6,Root
InsDone PUT     rJ,$1
        POP     0,0

% InsRec($0=node, $1=key) -> POP 3,0 ($0=didSplit, $1=promoKey, $2=newRightNode)
InsRec  GET     $3,rJ
        LDO     $4,$0,ISLEAF
        BZ      $4,InsInt

        % --- Leaf node insertion ---
        LDO     $5,$0,NK
        LDO     $6,$0,K0
        CMP     $255,$5,1
        BNZ     $255,Leaf2
        % 1-key leaf -> becomes 2-key leaf sorted
        CMP     $255,$1,$6
        BN      $255,L1Lt
        STO     $1,$0,K1; JMP L1Set2
L1Lt    STO     $6,$0,K1; STO $1,$0,K0
L1Set2  SET     $255,2; STO $255,$0,NK
        SET     $0,0; SET $1,0; SET $2,0
        PUT     rJ,$3; POP 3,0

Leaf2   % 2-key leaf + new key -> sort (a, b, c), split into [a] and [c], promote b!
        LDO     $7,$0,K1        % K0=$6, K1=$7, key=$1
        CMP     $255,$1,$6
        BN      $255,Srt1
        CMP     $255,$1,$7
        BN      $255,Srt2
        % a=K0, b=K1, c=key
        SET     $8,$6; SET $9,$7; SET $10,$1; JMP DoLSpl
Srt1    % a=key, b=K0, c=K1
        SET     $8,$1; SET $9,$6; SET $10,$7; JMP DoLSpl
Srt2    % a=K0, b=key, c=K1
        SET     $8,$6; SET $9,$1; SET $10,$7
DoLSpl  SET     $12,1; PUSHJ $11,AllocBT   % $11 = new right leaf
        SET     $255,1
        STO     $255,$0,NK; STO $8,$0,K0
        STO     $255,$11,NK; STO $10,$11,K0
        SET     $0,1; SET $1,$9; SET $2,$11
        PUT     rJ,$3; POP 3,0

        % --- Internal node recursion ---
InsInt  LDO     $5,$0,NK
        LDO     $6,$0,K0
        LDO     $7,$0,K1
        % Choose child idx ($8 = 0, 1, or 2)
        CMP     $255,$1,$6
        BN      $255,Ch0
        CMP     $255,$5,1
        BZ      $255,Ch1
        CMP     $255,$1,$7
        BN      $255,Ch1
        SET     $8,2; LDO $9,$0,C2; JMP GoCh
Ch0     SET     $8,0; LDO $9,$0,C0; JMP GoCh
Ch1     SET     $8,1; LDO $9,$0,C1
GoCh    SET     $11,$9; SET $12,$1
        PUSHJ   $10,InsRec      % $10=rightCh, $11=didSplit, $12=promoKey
        BNZ     $11,IntPromo
        SET     $0,0; SET $1,0; SET $2,0
        PUT     rJ,$3; POP 3,0

IntPromo CMP    $255,$5,1       % internal node has 1 key -> absorb promoKey without split!
        BNZ     $255,IntSplit
        BNZ     $8,AbsR
        % Promoted from C0: shift K0->K1, C1->C2; K0<-promo, C1<-rightCh
        STO     $6,$0,K1
        LDO     $13,$0,C1; STO $13,$0,C2
        STO     $12,$0,K0; STO $10,$0,C1
        JMP     AbsDone
AbsR    % Promoted from C1: K1<-promo, C2<-rightCh
        STO     $12,$0,K1; STO $10,$0,C2
AbsDone SET     $255,2; STO $255,$0,NK
        SET     $0,0; SET $1,0; SET $2,0
        PUT     rJ,$3; POP 3,0

IntSplit % 2-key internal node splits into 3 keys (kA, kB, kC) & 4 children (p0,p1,p2,p3)
        LDO     $13,$0,C0; LDO $14,$0,C1; LDO $15,$0,C2
        BZ      $8,ISp0
        CMP     $255,$8,1
        BZ      $255,ISp1
        % From C2: keys=(K0, K1, promo), children=(C0, C1, C2, rightCh)
        SET     $16,$6; SET $17,$7; SET $18,$12
        SET     $19,$13; SET $20,$14; SET $21,$15; SET $22,$10
        JMP     DoISpl
ISp0    % From C0: keys=(promo, K0, K1), children=(C0, rightCh, C1, C2)
        SET     $16,$12; SET $17,$6; SET $18,$7
        SET     $19,$13; SET $20,$10; SET $21,$14; SET $22,$15
        JMP     DoISpl
ISp1    % From C1: keys=(K0, promo, K1), children=(C0, C1, rightCh, C2)
        SET     $16,$6; SET $17,$12; SET $18,$7
        SET     $19,$13; SET $20,$14; SET $21,$10; SET $22,$15
DoISpl  SET     $24,0; PUSHJ $23,AllocBT   % $23 = new right internal node
        SET     $255,1
        STO     $255,$0,NK;  STO $16,$0,K0;  STO $19,$0,C0;  STO $20,$0,C1
        STO     $255,$23,NK; STO $18,$23,K0; STO $21,$23,C0; STO $22,$23,C1
        SET     $0,1; SET $1,$17; SET $2,$23
        PUT     rJ,$3; POP 3,0

% BTFind($0 = key) -> 1 if found, 0 if not
BTFind  LDO     $1,Root
BFLp    BZ      $1,BFNo
        LDO     $2,$1,NK
        LDO     $3,$1,K0
        CMP     $255,$0,$3; BZ $255,BFYes
        BN      $255,BFC0
        CMP     $255,$2,1; BZ $255,BFC1
        LDO     $4,$1,K1
        CMP     $255,$0,$4; BZ $255,BFYes
        BN      $255,BFC1
        LDO     $1,$1,C2; JMP BFLp
BFC0    LDO     $1,$1,C0; JMP BFLp
BFC1    LDO     $1,$1,C1; JMP BFLp
BFYes   SET     $0,1; POP 1,0
BFNo    SET     $0,0; POP 1,0

% BTInorder($0 = node)
BTInorder BZ    $0,BTRet
        GET     $1,rJ
        LDO     $2,$0,NK
        LDO     $4,$0,C0; PUSHJ $3,BTInorder
        LDO     $4,$0,K0; PUSHJ $3,PrintUInt
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
        LDO     $4,$0,C1; PUSHJ $3,BTInorder
        CMP     $255,$2,2; BNZ $255,BTOut
        LDO     $4,$0,K1; PUSHJ $3,PrintUInt
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
        LDO     $4,$0,C2; PUSHJ $3,BTInorder
BTOut   PUT     rJ,$1
BTRet   POP     0,0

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
