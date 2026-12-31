% TAOCP Vol. 3, Section 6.3 - Algorithm T (Trie Digital Prefix Tree Search)
% Builds a 26-way lowercase ASCII Trie (216 bytes/node: 26 child pointers + isWord)
% inserting 8 classic TAOCP terms: mmix, mix, knuth, taocp, sort, search, stack, tree.
% Verifies exact lookup: hits (mmix, taocp, search -> 1) and misses (mixal, heap, sorts -> 0).

TSZ     IS      216             % 26*8 (208) child pointers + 8-byte isWord flag
WORDFL  IS      208

        LOC     Data_Segment
        GREG    @
W1      BYTE    "mmix",0
W2      BYTE    "mix",0
W3      BYTE    "knuth",0
W4      BYTE    "taocp",0
W5      BYTE    "sort",0
W6      BYTE    "search",0
W7      BYTE    "stack",0
W8      BYTE    "tree",0
Q1      BYTE    "mixal",0
Q2      BYTE    "heap",0
Q3      BYTE    "sorts",0
        LOC     (@+7)&-8
        GREG    @
Words   OCTA    W1,W2,W3,W4,W5,W6,W7,W8,0
Queries OCTA    W1,W4,W6,Q1,Q2,Q3,0
Avail   OCTA    TriePool+TSZ    % Root = TriePool; next free = TriePool+TSZ
Hdr     BYTE    "6.3T Trie lookup (mmix,taocp,search,mixal,heap,sorts): ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
DigBuf  BYTE    "0",0
        LOC     (@+7)&-8
        GREG    @
TriePool LOC    @+8640          % 40 trie nodes x 216 bytes (zero-initialized!)

        LOC     #100
Main    % Insert all 8 words into the Trie
        LDA     $0,Words
InsLp   LDO     $2,$0,0
        BZ      $2,RunQ
        PUSHJ   $1,TrieInsert
        ADDU    $0,$0,8
        JMP     InsLp

RunQ    LDA     $255,Hdr; TRAP 0,Fputs,StdOut
        LDA     $0,Queries
        SET     $1,0
QLp     LDO     $3,$0,0
        BZ      $3,QDone
        BZ      $1,1F
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
1H      ADDU    $1,$1,1
        PUSHJ   $2,TrieFind     % $2 = 1 or 0 (preserves $0 and $1!)
        ADDU    $2,$2,'0'
        LDA     $4,DigBuf; STBU $2,$4,0
        SET     $255,$4; TRAP 0,Fputs,StdOut
        ADDU    $0,$0,8
        JMP     QLp

QDone   LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% --- TrieInsert($0 = cstr) ---
TrieInsert LDA  $1,TriePool     % cur = Root
TILp    LDBU    $2,$0,0
        BZ      $2,TIDone
        ADDU    $0,$0,1
        SUBU    $2,$2,'a'
        SLU     $3,$2,3         % byte offset = 8 * (ch - 'a')
        LDO     $4,$1,$3        % child = cur->next[c]
        BNZ     $4,TINxt
        LDO     $4,Avail        % allocate fresh zeroed trie node
        ADDU    $5,$4,TSZ; STO $5,Avail
        STO     $4,$1,$3
TINxt   SET     $1,$4
        JMP     TILp
TIDone  SET     $255,1; STO $255,$1,WORDFL
        POP     0,0

% --- TAOCP Algorithm 6.3T: TrieFind($0 = cstr) -> 1 if word present, else 0 ---
TrieFind LDA    $1,TriePool
TFLp    LDBU    $2,$0,0
        BZ      $2,TFEnd
        ADDU    $0,$0,1
        SUBU    $2,$2,'a'
        SLU     $3,$2,3
        LDO     $1,$1,$3
        PBNZ    $1,TFLp
        SET     $0,0; POP 1,0
TFEnd   LDO     $0,$1,WORDFL
        POP     1,0
