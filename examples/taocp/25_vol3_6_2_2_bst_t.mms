% TAOCP Vol. 3, Section 6.2.2 - Program T (Binary Search Tree Search & Insertion)
% Inserts Knuth's 16 unsorted Chapter 5 keys into a BST via Algorithm 6.2.2T,
% probes keys 653 (hit) and 500 (miss), and prints the sorted inorder traversal.

KEY     IS      0
LLINK   IS      8
RLINK   IS      16

        LOC     Data_Segment
        GREG    @
N       IS      16
Keys    OCTA    503,87,512,61,908,170,897,275,653,426,154,509,612,677,765,703
        GREG    @
HdrIn   BYTE    "6.2.2T BST Inorder : ",0
HdrPrb  BYTE    "6.2.2T Find(653,500): ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
Root    OCTA    0
Avail   OCTA    Nodes

        GREG    @
Nodes   LOC     @+512           % up to 20 BST nodes x 24 bytes {KEY,LLINK,RLINK}

        LOC     #100
Main    LDA     $0,Keys
        SET     $1,0            % i = 0..15
InsLp   SLU     $2,$1,3
        LDO     $4,$0,$2        % key
        PUSHJ   $3,BstInsert
        ADDU    $1,$1,1
        CMP     $255,$1,N
        PBN     $255,InsLp

        % Probe existing key 653 (returns 1) and absent key 500 (returns 0)
        LDA     $255,HdrPrb; TRAP 0,Fputs,StdOut
        SET     $3,653
        PUSHJ   $2,BstFind
        SET     $4,$2; PUSHJ $3,PrintUInt
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
        SET     $3,500
        PUSHJ   $2,BstFind
        SET     $4,$2; PUSHJ $3,PrintUInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        % Print sorted inorder traversal
        LDA     $255,HdrIn; TRAP 0,Fputs,StdOut
        LDO     $3,Root
        PUSHJ   $2,Inorder
        LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% --- TAOCP Algorithm 6.2.2T: BstInsert($0 = key) ---
BstInsert LDO   $1,Root         % T1: P <- Root
        BNZ     $1,T2
        % Empty tree: allocate root node
        LDO     $2,Avail
        ADDU    $3,$2,24; STO $3,Avail
        STO     $0,$2,KEY
        SET     $255,0; STO $255,$2,LLINK; STO $255,$2,RLINK
        STO     $2,Root
        POP     0,0
T2      LDO     $4,$1,KEY       % T2: compare key vs KEY(P)
        CMP     $255,$0,$4
        BZ      $255,TDone      % already present
        BP      $255,T4
        % T3: Move left
        LDO     $5,$1,LLINK
        BZ      $5,T5Left
        SET     $1,$5
        JMP     T2
T4      % T4: Move right
        LDO     $5,$1,RLINK
        BZ      $5,T5Right
        SET     $1,$5
        JMP     T2
T5Left  LDO     $2,Avail        % T5: allocate new node and link to LLINK(P)
        ADDU    $3,$2,24; STO $3,Avail
        STO     $0,$2,KEY
        SET     $255,0; STO $255,$2,LLINK; STO $255,$2,RLINK
        STO     $2,$1,LLINK
        POP     0,0
T5Right LDO     $2,Avail        % T5: allocate new node and link to RLINK(P)
        ADDU    $3,$2,24; STO $3,Avail
        STO     $0,$2,KEY
        SET     $255,0; STO $255,$2,LLINK; STO $255,$2,RLINK
        STO     $2,$1,RLINK
TDone   POP     0,0

% BstFind($0 = key) -> returns 1 if found, 0 if not found
BstFind LDO     $1,Root
1H      BZ      $1,2F
        LDO     $2,$1,KEY
        CMP     $255,$0,$2
        BZ      $255,3F
        BP      $255,4F
        LDO     $1,$1,LLINK
        JMP     1B
4H      LDO     $1,$1,RLINK
        JMP     1B
2H      SET     $0,0
        POP     1,0
3H      SET     $0,1
        POP     1,0

% Recursive Inorder($0 = nodePtr)
Inorder BZ      $0,IRet
        GET     $1,rJ
        LDO     $3,$0,LLINK
        PUSHJ   $2,Inorder
        LDO     $3,$0,KEY
        PUSHJ   $2,PrintUInt
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
        LDO     $3,$0,RLINK
        PUSHJ   $2,Inorder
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
