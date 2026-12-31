% TAOCP Vol. 3, Section 5.2.3 Exercise 28 / §6.2.3 (Randomized Treap) [26]
% Cartesian Treap (BST by key + Max-Heap by deterministic hash priority via rotations):
%   Inserts Knuth's 16 TAOCP keys with deterministic priority h(k) = (k*2654435761) & #FFFF,
%   verifies heap-priority invariant at every edge (parent.prio >= child.prio) AND
%   prints exact sorted inorder traversal: 61 87 154 ... 897 908!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 5.2.3-28 [26] Treap (heap_ok=",0
Mid     BYTE    "):",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Keys    OCTA    503,87,512,61,908,170,897,275,653,426,154,509,612,677,765,703
N       IS      16
HashMul OCTA    2654435761
Root    OCTA    0
HeapOk  OCTA    1
        GREG    @
% Node = 32 bytes: { KEY(0), PRIO(8), LEFT(16), RIGHT(24) } (1-based index, 0=NULL)
Nodes   LOC     @+640           % up to 20 nodes
        GREG    @
NextId  OCTA    1

        LOC     #100
Main    LDA     $0,Keys
        LDO     $1,HashMul
        SET     $2,0
1H      SL      $3,$2,3
        LDO     $5,$0,$3        % key
        MULU    $6,$5,$1
        SRU     $6,$6,16
        SETL    $7,#FFFF
        AND     $6,$6,$7        % priority in 0..65535
        LDO     $4,Root
        SET     $7,$4           % $7=root, $8=key, $9=prio -> wait: args at hole+1!
        SET     $5,$4           % arg0 = root
        LDO     $6,$0,$3        % arg1 = key
        MULU    $7,$6,$1
        SRU     $7,$7,16
        SETL    $8,#FFFF
        AND     $7,$7,$8        % arg2 = prio
        PUSHJ   $4,TreapIns     % returns new root in $4
        STO     $4,Root
        ADD     $2,$2,1
        CMP     $255,$2,N
        BN      $255,1B

        % Verify max-heap invariant across entire Treap
        LDO     $1,Root
        PUSHJ   $0,CheckHeap

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $1,HeapOk
        PUSHJ   $0,PrintUInt
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut

        % Inorder traversal
        LDO     $1,Root
        PUSHJ   $0,Inorder
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% TreapIns($0 = nodeId, $1 = key, $2 = prio) -> $0 = new subtree rootId
TreapIns BNZ    $0,TINonNull
        % Allocate new leaf node
        LDO     $3,NextId
        ADD     $4,$3,1
        STO     $4,NextId
        LDA     $5,Nodes
        SL      $6,$3,5         % 32 * id
        STO     $1,$5,$6        % KEY
        ADD     $7,$6,8
        STO     $2,$5,$7        % PRIO
        SET     $8,0
        ADD     $7,$6,16
        STO     $8,$5,$7        % LEFT = 0
        ADD     $7,$6,24
        STO     $8,$5,$7        % RIGHT = 0
        SET     $0,$3
        POP     1,0

TINonNull GET   $3,rJ
        LDA     $4,Nodes
        SL      $5,$0,5
        LDO     $6,$4,$5        % node.KEY
        CMP     $255,$1,$6
        BP      $255,GoRight

        % Insert left: L = TreapIns(node.LEFT, key, prio)
        ADD     $7,$5,16
        LDO     $9,$4,$7        % old left
        SET     $10,$1
        SET     $11,$2
        PUSHJ   $8,TreapIns     % $8 = new left
        STO     $8,$4,$7        % node.LEFT = L
        % If L.PRIO > node.PRIO, rotate right!
        ADD     $9,$5,8
        LDO     $10,$4,$9       % node.PRIO
        SL      $11,$8,5
        ADD     $12,$11,8
        LDO     $13,$4,$12      % L.PRIO
        CMP     $255,$13,$10
        BNP     $255,TIRet
        % Right rotate: node.LEFT = L.RIGHT; L.RIGHT = node; return L
        ADD     $14,$11,24
        LDO     $15,$4,$14      % L.RIGHT
        STO     $15,$4,$7       % node.LEFT = L.RIGHT
        STO     $0,$4,$14       % L.RIGHT = node
        SET     $0,$8
        JMP     TIRet

GoRight ADD     $7,$5,24
        LDO     $9,$4,$7        % old right
        SET     $10,$1
        SET     $11,$2
        PUSHJ   $8,TreapIns     % $8 = new right
        STO     $8,$4,$7        % node.RIGHT = R
        ADD     $9,$5,8
        LDO     $10,$4,$9       % node.PRIO
        SL      $11,$8,5
        ADD     $12,$11,8
        LDO     $13,$4,$12      % R.PRIO
        CMP     $255,$13,$10
        BNP     $255,TIRet
        % Left rotate: node.RIGHT = R.LEFT; R.LEFT = node; return R
        ADD     $14,$11,16
        LDO     $15,$4,$14      % R.LEFT
        STO     $15,$4,$7       % node.RIGHT = R.LEFT
        STO     $0,$4,$14       % R.LEFT = node
        SET     $0,$8

TIRet   PUT     rJ,$3
        POP     1,0

CheckHeap BZ    $0,CHRet
        GET     $1,rJ
        LDA     $2,Nodes
        SL      $3,$0,5
        ADD     $4,$3,8
        LDO     $5,$2,$4        % prio
        ADD     $4,$3,16
        LDO     $6,$2,$4        % left
        BZ      $6,1F
        SL      $7,$6,5
        ADD     $7,$7,8
        LDO     $8,$2,$7
        CMP     $255,$8,$5
        BNP     $255,1F
        SET     $9,0
        STO     $9,HeapOk
1H      ADD     $4,$3,24
        LDO     $7,$2,$4        % right
        BZ      $7,2F
        SL      $8,$7,5
        ADD     $8,$8,8
        LDO     $9,$2,$8
        CMP     $255,$9,$5
        BNP     $255,2F
        SET     $10,0
        STO     $10,HeapOk
2H      SET     $9,$6
        PUSHJ   $8,CheckHeap
        SET     $9,$7
        PUSHJ   $8,CheckHeap
        PUT     rJ,$1
CHRet   POP     0,0

Inorder BZ      $0,IORet
        GET     $1,rJ
        LDA     $2,Nodes
        SL      $3,$0,5
        ADD     $4,$3,16
        LDO     $6,$2,$4        % left
        PUSHJ   $5,Inorder
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        LDO     $6,$2,$3        % key
        PUSHJ   $5,PrintUInt
        ADD     $4,$3,24
        LDO     $6,$2,$4        % right
        PUSHJ   $5,Inorder
        PUT     rJ,$1
IORet   POP     0,0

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
