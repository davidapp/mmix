% TAOCP Vol. 3, Section 6.2.3 Exercise 18 / Sedgewick LLRB Red-Black Tree [28]
% Left-Leaning Red-Black (LLRB) Balanced Search Tree:
%   Maintains 2-3 tree isomorphism via 3 invariants:
%     1) Right-leaning red link -> RotateLeft
%     2) Two consecutive left red links -> RotateRight
%     3) Both children red -> ColorFlip
%   Inserts Knuth's 16 TAOCP keys, verifies uniform black-height across ALL leaves
%   and zero consecutive red edges, and prints exact sorted inorder: 61 87 ... 908!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 6.2.3-18 [28] Red-Black Tree (bh=",0
M1      BYTE    ", valid=",0
M2      BYTE    "):",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Keys    OCTA    503,87,512,61,908,170,897,275,653,426,154,509,612,677,765,703
N       IS      16
Root    OCTA    0
NextId  OCTA    1
RbOk    OCTA    1
        GREG    @
% Node = 32 bytes: { KEY(0), RED(8: 1=red, 0=black), LEFT(16), RIGHT(24) }
Nodes   LOC     @+640

        LOC     #100
Main    LDA     $0,Keys
        SET     $1,0
1H      SL      $2,$1,3
        LDO     $4,Root         % arg0 = root
        LDO     $5,$0,$2        % arg1 = key
        PUSHJ   $3,RbIns        % $3 = new root
        % Root is always BLACK (RED = 0)
        LDA     $4,Nodes
        SL      $5,$3,5
        ADD     $5,$5,8
        SET     $6,0
        STO     $6,$4,$5
        STO     $3,Root
        ADD     $1,$1,1
        CMP     $255,$1,N
        BN      $255,1B

        % Check uniform black-height & no red-red violation across entire tree
        LDO     $1,Root
        PUSHJ   $0,CheckBH      % returns black-height in $0

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $2,$0
        PUSHJ   $1,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        LDO     $2,RbOk
        PUSHJ   $1,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut

        LDO     $1,Root
        PUSHJ   $0,Inorder
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% IsRed($0 = id) -> $0 = 1 if id != 0 and Nodes[id].RED == 1 else 0
IsRed   BNZ     $0,1F
        POP     1,0             % 0 -> black
1H      LDA     $1,Nodes
        SL      $2,$0,5
        ADD     $2,$2,8
        LDO     $0,$1,$2
        POP     1,0

% RotL($0 = h) -> $0 = x (h.RIGHT)
RotL    LDA     $1,Nodes
        SL      $2,$0,5         % &h
        ADD     $3,$2,24
        LDO     $4,$1,$3        % x = h.RIGHT
        SL      $5,$4,5         % &x
        ADD     $6,$5,16
        LDO     $7,$1,$6        % x.LEFT
        STO     $7,$1,$3        % h.RIGHT = x.LEFT
        STO     $0,$1,$6        % x.LEFT = h
        ADD     $8,$2,8
        LDO     $9,$1,$8        % h.RED
        ADD     $10,$5,8
        STO     $9,$1,$10       % x.RED = h.RED
        SET     $9,1
        STO     $9,$1,$8        % h.RED = 1 (RED)
        SET     $0,$4
        POP     1,0

% RotR($0 = h) -> $0 = x (h.LEFT)
RotR    LDA     $1,Nodes
        SL      $2,$0,5
        ADD     $3,$2,16
        LDO     $4,$1,$3        % x = h.LEFT
        SL      $5,$4,5
        ADD     $6,$5,24
        LDO     $7,$1,$6        % x.RIGHT
        STO     $7,$1,$3        % h.LEFT = x.RIGHT
        STO     $0,$1,$6        % x.RIGHT = h
        ADD     $8,$2,8
        LDO     $9,$1,$8        % h.RED
        ADD     $10,$5,8
        STO     $9,$1,$10       % x.RED = h.RED
        SET     $9,1
        STO     $9,$1,$8        % h.RED = 1
        SET     $0,$4
        POP     1,0

% FlipColors($0 = h)
FlipCol LDA     $1,Nodes
        SL      $2,$0,5
        ADD     $3,$2,8
        SET     $4,1
        STO     $4,$1,$3        % h.RED = 1
        ADD     $3,$2,16
        LDO     $5,$1,$3        % L
        SL      $5,$5,5
        ADD     $5,$5,8
        SET     $4,0
        STO     $4,$1,$5        % L.RED = 0
        ADD     $3,$2,24
        LDO     $5,$1,$3        % R
        SL      $5,$5,5
        ADD     $5,$5,8
        STO     $4,$1,$5        % R.RED = 0
        POP     0,0

% RbIns($0 = h, $1 = key) -> $0 = balanced root
RbIns   BNZ     $0,RINonN
        LDO     $2,NextId
        ADD     $3,$2,1
        STO     $3,NextId
        LDA     $4,Nodes
        SL      $5,$2,5
        STO     $1,$4,$5        % KEY
        ADD     $6,$5,8
        SET     $7,1
        STO     $7,$4,$6        % new node is RED
        SET     $7,0
        ADD     $6,$5,16
        STO     $7,$4,$6        % LEFT = 0
        ADD     $6,$5,24
        STO     $7,$4,$6        % RIGHT = 0
        SET     $0,$2
        POP     1,0

RINonN  GET     $2,rJ
        LDA     $3,Nodes
        SL      $4,$0,5
        LDO     $5,$3,$4        % h.KEY
        CMP     $255,$1,$5
        BP      $255,RIRight
        ADD     $6,$4,16
        LDO     $8,$3,$6
        SET     $9,$1
        PUSHJ   $7,RbIns
        STO     $7,$3,$6        % h.LEFT = RbIns(h.LEFT, key)
        JMP     RIBal
RIRight ADD     $6,$4,24
        LDO     $8,$3,$6
        SET     $9,$1
        PUSHJ   $7,RbIns
        STO     $7,$3,$6        % h.RIGHT = RbIns(h.RIGHT, key)

RIBal   % 1) If IsRed(h.RIGHT) && !IsRed(h.LEFT) -> h = RotL(h)
        SL      $4,$0,5
        ADD     $5,$4,24
        LDO     $7,$3,$5
        PUSHJ   $6,IsRed
        BZ      $6,Chk2
        ADD     $5,$4,16
        LDO     $7,$3,$5
        PUSHJ   $6,IsRed
        BNZ     $6,Chk2
        SET     $7,$0
        PUSHJ   $6,RotL
        SET     $0,$6

Chk2    % 2) If IsRed(h.LEFT) && IsRed(h.LEFT.LEFT) -> h = RotR(h)
        SL      $4,$0,5
        ADD     $5,$4,16
        LDO     $6,$3,$5        % L
        SET     $8,$6
        PUSHJ   $7,IsRed
        BZ      $7,Chk3
        SL      $8,$6,5
        ADD     $8,$8,16
        LDO     $9,$3,$8        % L.LEFT
        PUSHJ   $8,IsRed
        BZ      $8,Chk3
        SET     $7,$0
        PUSHJ   $6,RotR
        SET     $0,$6

Chk3    % 3) If IsRed(h.LEFT) && IsRed(h.RIGHT) -> FlipCol(h)
        SL      $4,$0,5
        ADD     $5,$4,16
        LDO     $7,$3,$5
        PUSHJ   $6,IsRed
        BZ      $6,RIRet
        ADD     $5,$4,24
        LDO     $7,$3,$5
        PUSHJ   $6,IsRed
        BZ      $6,RIRet
        SET     $7,$0
        PUSHJ   $6,FlipCol

RIRet   PUT     rJ,$2
        POP     1,0

% CheckBH($0 = h) -> $0 = black height; sets RbOk=0 on any RB invariant failure
CheckBH BNZ     $0,1F
        SET     $0,1            % NULL leaf counts as 1 black node
        POP     1,0
1H      GET     $1,rJ
        LDA     $2,Nodes
        SL      $3,$0,5
        ADD     $4,$3,8
        LDO     $5,$2,$4        % h.RED
        ADD     $4,$3,16
        LDO     $6,$2,$4        % L
        ADD     $4,$3,24
        LDO     $7,$2,$4        % R
        % No red-red edge
        BZ      $5,2F
        SET     $9,$6
        PUSHJ   $8,IsRed
        BNZ     $8,BadRB
        SET     $9,$7
        PUSHJ   $8,IsRed
        BNZ     $8,BadRB
        JMP     2F
BadRB   SET     $8,0
        STO     $8,RbOk
2H      SET     $9,$6
        PUSHJ   $8,CheckBH      % bhL
        SET     $10,$7
        PUSHJ   $9,CheckBH      % bhR
        CMP     $255,$8,$9
        BZ      $255,3F
        SET     $10,0
        STO     $10,RbOk
3H      SET     $0,$8
        BNZ     $5,4F
        ADD     $0,$0,1         % black node adds +1 to black height
4H      PUT     rJ,$1
        POP     1,0

Inorder BZ      $0,IORet
        GET     $1,rJ
        LDA     $2,Nodes
        SL      $3,$0,5
        ADD     $4,$3,16
        LDO     $6,$2,$4
        PUSHJ   $5,Inorder
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        LDO     $6,$2,$3
        PUSHJ   $5,PrintUInt
        ADD     $4,$3,24
        LDO     $6,$2,$4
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
