% TAOCP Vol. 3, Section 5.2.3 Exercise 32 [27]
% Crane/Knuth Leftist Tree (Mergeable Min-Priority Queue with Null-Path-Length Invariant!):
%   Node (32 bytes): { KEY(0), LEFT(8), RIGHT(16), DIST(24) } (node 0 = NULL with DIST[0] = 0).
%   Leftist invariant at every node: DIST(LEFT) >= DIST(RIGHT), DIST(u) = 1 + DIST(RIGHT)!
%   1) Builds TWO independent leftist heaps H1 (first 8 keys) and H2 (last 8 keys) from Knuth's 16 keys!
%   2) Melds H = Meld(H1, H2) in O(log n) time & audits BOTH heap-order AND leftist-NPL invariants!
%   3) Drains all 16 keys via DeleteMin (root = Meld(L, R)) -> exact sorted 16-key benchmark!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 5.2.3-32 [27] Leftist Tree (npl_ok=",0
Mid     BYTE    "): ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Keys    OCTA    503, 87, 512, 61, 908, 170, 897, 275
        OCTA    653, 426, 154, 509, 612, 677, 765, 703
N       IS      16
        GREG    @
% 20 nodes * 32B = 640B (node 0 = NULL with DIST=0)
Nodes   LOC     @+640
        GREG    @
NextN   OCTA    1

        LOC     #100
Main    LDA     $0,Nodes
        SET     $1,0
        STO     $1,$0,0
        STO     $1,$0,8
        STO     $1,$0,16
        STO     $1,$0,24        % Node[0].DIST = 0
        SET     $1,1
        STO     $1,NextN

        % 1) Build H1 from Keys[0..7] and H2 from Keys[8..15]
        LDA     $1,Keys
        SET     $2,0            % H1 = 0
        SET     $3,0            % i = 0..7
1H      SL      $4,$3,3
        LDO     $6,$1,$4
        PUSHJ   $5,NewNode      % $5 = singleton leftist node
        SET     $7,$2
        SET     $8,$5
        PUSHJ   $6,Meld         % $6 = Meld(H1, node)
        SET     $2,$6
        ADD     $3,$3,1
        CMP     $255,$3,8
        BN      $255,1B

        SET     $4,0            % H2 = 0
2H      SL      $5,$3,3
        LDO     $7,$1,$5
        PUSHJ   $6,NewNode
        SET     $8,$4
        SET     $9,$6
        PUSHJ   $7,Meld
        SET     $4,$7
        ADD     $3,$3,1
        CMP     $255,$3,N
        BN      $255,2B

        % 2) Meld H = Meld(H1, H2) in O(log n)!
        SET     $6,$2
        SET     $7,$4
        PUSHJ   $5,Meld         % $5 = merged root H

        % 3) Audit leftist NPL + min-heap invariants on entire merged tree H!
        SET     $7,$5
        PUSHJ   $6,AuditLeft    % $6 = 1 iff every node satisfies DIST(L)>=DIST(R) & min-heap!

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $8,$6
        PUSHJ   $7,PrintUInt
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut

        % 4) Drain all 16 keys via DeleteMin (H = Meld(H->L, H->R))!
        SET     $7,0            % first flag
DrainLp BZ      $5,DoneD
        BZ      $7,3F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
3H      SET     $7,1
        SL      $8,$5,5         % 32 * H
        LDO     $10,$0,$8       % H->KEY
        PUSHJ   $9,PrintUInt
        ADD     $9,$8,8
        LDO     $10,$0,$9       % H->L
        ADD     $9,$8,16
        LDO     $11,$0,$9       % H->R
        PUSHJ   $9,Meld         % $9 = Meld(L, R)
        SET     $5,$9
        JMP     DrainLp

DoneD   LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% NewNode($0 = key) -> $0 = node index (1..16)
NewNode LDA     $1,Nodes
        LDO     $2,NextN
        ADD     $3,$2,1
        STO     $3,NextN
        SL      $4,$2,5
        STO     $0,$1,$4        % KEY
        SET     $5,0
        ADD     $6,$4,8
        STO     $5,$1,$6        % LEFT = 0
        ADD     $6,$4,16
        STO     $5,$1,$6        % RIGHT = 0
        SET     $5,1
        ADD     $6,$4,24
        STO     $5,$1,$6        % DIST = 1
        SET     $0,$2
        POP     1,0

% Meld($0 = a, $1 = b) -> $0 = merged leftist tree root!
Meld    BNZ     $0,1F
        SET     $0,$1
        POP     1,0
1H      BNZ     $1,2F
        POP     1,0
2H      GET     $2,rJ
        LDA     $3,Nodes
        SL      $4,$0,5
        SL      $5,$1,5
        LDO     $6,$3,$4        % a->KEY
        LDO     $7,$3,$5        % b->KEY
        CMP     $255,$6,$7
        BNP     $255,NoSwp
        % Swap a and b so a->KEY <= b->KEY
        SET     $8,$0
        SET     $0,$1
        SET     $1,$8
        SL      $4,$0,5
NoSwp   % a->RIGHT = Meld(a->RIGHT, b)
        ADD     $6,$4,16
        LDO     $8,$3,$6        % a->RIGHT
        SET     $9,$1           % b
        PUSHJ   $7,Meld         % $7 = new right
        STO     $7,$3,$6        % a->RIGHT = $7
        % Check leftist property: DIST(a->LEFT) >= DIST(a->RIGHT)
        ADD     $8,$4,8
        LDO     $9,$3,$8        % L = a->LEFT
        SL      $10,$9,5
        ADD     $10,$10,24
        LDO     $11,$3,$10      % DIST(L)
        SL      $12,$7,5
        ADD     $12,$12,24
        LDO     $13,$3,$12      % DIST(R)
        CMP     $255,$11,$13
        BNN     $255,SetDist
        % Swap LEFT and RIGHT!
        STO     $7,$3,$8        % a->LEFT = R
        STO     $9,$3,$6        % a->RIGHT = L
        SET     $13,$11         % new DIST(RIGHT) = old DIST(L)
SetDist ADD     $13,$13,1       % a->DIST = DIST(RIGHT) + 1
        ADD     $14,$4,24
        STO     $13,$3,$14
        PUT     rJ,$2
        POP     1,0

% AuditLeft($0 = u) -> $0 = 1 if valid leftist min-heap else 0
AuditLeft BNZ   $0,1F
        SET     $0,1
        POP     1,0
1H      GET     $1,rJ
        LDA     $2,Nodes
        SL      $3,$0,5
        LDO     $4,$2,$3        % u->KEY
        ADD     $5,$3,8
        LDO     $6,$2,$5        % L
        ADD     $5,$3,16
        LDO     $7,$2,$5        % R
        ADD     $5,$3,24
        LDO     $8,$2,$5        % u->DIST
        % Check DIST(L) >= DIST(R) and u->DIST == DIST(R)+1
        SL      $9,$6,5
        ADD     $9,$9,24
        LDO     $10,$2,$9       % DIST(L)
        SL      $9,$7,5
        ADD     $9,$9,24
        LDO     $11,$2,$9       % DIST(R)
        CMP     $255,$10,$11
        BN      $255,BadL
        ADD     $11,$11,1
        CMP     $255,$8,$11
        BNZ     $255,BadL
        % Check heap order with L and R
        BZ      $6,ChkRK
        SL      $9,$6,5
        LDO     $10,$2,$9
        CMP     $255,$4,$10
        BP      $255,BadL
ChkRK   BZ      $7,RecL
        SL      $9,$7,5
        LDO     $10,$2,$9
        CMP     $255,$4,$10
        BP      $255,BadL
RecL    SET     $10,$6
        PUSHJ   $9,AuditLeft
        BZ      $9,BadL
        SET     $10,$7
        PUSHJ   $9,AuditLeft
        SET     $0,$9
        PUT     rJ,$1
        POP     1,0
BadL    SET     $0,0
        PUT     rJ,$1
        POP     1,0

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
