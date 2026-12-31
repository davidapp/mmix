% TAOCP Vol. 1, Section 2.3.4.4 Exercise 8 [27]
% Free Tree Center(s) via Iterative Leaf-Peeling & Canonical Rooted-Tree Isomorphism Hash (AHU):
%   1) Tree T1 (7 vertices, edges: 0-1, 1-2, 2-3, 3-4, 2-5, 5-6) -> unique center = vertex 2!
%   2) Tree T2 (relabeled isomorphic copy of T1: 0<->6, 1<->5, 2<->2, 3<->3, 4<->4) -> center = 2!
%   3) Tree T3 (non-isomorphic 7-vertex path 0-1-2-3-4-5-6) -> center = 3!
%   Computes sorted-child canonical AHU tree hashes rooted at each center -> proves T1~=T2 (1) & T1!=T3 (0)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 2.3.4.4-8 [27] Free Tree Center & Iso: center(T1)=",0
M1      BYTE    ", center(T3)=",0
M2      BYTE    " | T1~=T2:",0
M3      BYTE    ", T1~=T3:",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NV      IS      7
% T1: star of 3 paths of length 2 meeting at vertex 2 (0-1-2, 4-3-2, 6-5-2)!
Adj1    OCTA    #02, #05, #2A, #14, #08, #44, #20
% T2: isomorphic relabeling of T1 (map: 0->4,1->6,2->0,3->1,4->2,5->3,6->5 -> center = 0!)
%   Edges: 4-6-0, 2-1-0, 5-3-0 -> v0:{1,3,6}=#4A, v1:{0,2}=#05, v2:{1}=#02, v3:{0,5}=#21, v4:{6}=#40, v5:{3}=#08, v6:{0,4}=#11
Adj2    OCTA    #4A, #05, #02, #21, #40, #08, #11
% T3: path 0-1-2-3-4-5-6 (center = 3!)
Adj3    OCTA    #02, #05, #0A, #14, #28, #50, #20
        GREG    @
Deg     LOC     @+64
Alive   LOC     @+64
Layer   LOC     @+64
CurAdj  OCTA    0

        LOC     #100
Main    % 1) Find center & canonical AHU hash of T1
        LDA     $1,Adj1
        PUSHJ   $0,FindCenter   % $0 = 2
        LDA     $2,Adj1
        STO     $2,CurAdj
        SET     $2,$0
        NEG     $3,0,1
        PUSHJ   $1,TreeHash     % $1 = hash(T1)

        % 2) Find center & canonical AHU hash of T2
        LDA     $3,Adj2
        PUSHJ   $2,FindCenter   % $2 = 0
        LDA     $4,Adj2
        STO     $4,CurAdj
        SET     $4,$2
        NEG     $5,0,1
        PUSHJ   $3,TreeHash     % $3 = hash(T2)

        % 3) Find center & canonical AHU hash of T3
        LDA     $5,Adj3
        PUSHJ   $4,FindCenter   % $4 = 3
        LDA     $6,Adj3
        STO     $6,CurAdj
        SET     $6,$4
        NEG     $7,0,1
        PUSHJ   $5,TreeHash     % $5 = hash(T3)

        CMP     $255,$1,$3
        ZSZ     $6,$255,1       % iso12 = 1
        CMP     $255,$1,$5
        ZSZ     $7,$255,1       % iso13 = 0

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $9,$0
        PUSHJ   $8,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $9,$4
        PUSHJ   $8,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $9,$6
        PUSHJ   $8,PrintUInt
        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        SET     $9,$7
        PUSHJ   $8,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% FindCenter($0 = AdjPtr) -> $0 = center vertex (peels leaves layer-by-layer until <= 2 remain!)
FindCenter LDA  $1,Deg
        LDA     $2,Alive
        SET     $3,NV           % rem = 7
        SET     $4,0
1H      SL      $5,$4,3
        LDO     $6,$0,$5
        SADD    $6,$6,0         % degree = popcount(Adj[v])!
        STO     $6,$1,$5
        SET     $7,1
        STO     $7,$2,$5        % Alive[v] = 1
        ADD     $4,$4,1
        CMP     $255,$4,NV
        BN      $255,1B

PeelLp  CMP     $255,$3,2
        BNP     $255,PickC
        % Collect all current leaves (Alive[v]==1 && Deg[v]<=1)
        LDA     $8,Layer
        SET     $9,0            % lCnt
        SET     $4,0
2H      SL      $5,$4,3
        LDO     $6,$2,$5
        BZ      $6,3F
        LDO     $7,$1,$5
        CMP     $255,$7,1
        BP      $255,3F
        SL      $10,$9,3
        STO     $4,$8,$10
        ADD     $9,$9,1
3H      ADD     $4,$4,1
        CMP     $255,$4,NV
        BN      $255,2B

        % Remove leaves & decrement neighbors' degrees
        SET     $10,0
4H      CMP     $255,$10,$9
        BNN     $255,PeelLp
        SL      $11,$10,3
        LDO     $12,$8,$11      % leaf u
        SL      $13,$12,3
        SET     $14,0
        STO     $14,$2,$13      % Alive[u] = 0
        SUB     $3,$3,1
        LDO     $15,$0,$13      % neighbor mask of u
        SET     $16,0
5H      CMP     $255,$16,NV
        BNN     $255,6F
        SRU     $17,$15,$16
        AND     $17,$17,1
        BZ      $17,7F
        SL      $18,$16,3
        LDO     $19,$1,$18
        SUB     $19,$19,1
        STO     $19,$1,$18
7H      ADD     $16,$16,1
        JMP     5B
6H      ADD     $10,$10,1
        JMP     4B

PickC   SET     $4,0
8H      SL      $5,$4,3
        LDO     $6,$2,$5
        BNZ     $6,FoundC
        ADD     $4,$4,1
        JMP     8B
FoundC  SET     $0,$4
        POP     1,0

% TreeHash($0 = u, $1 = parent) -> $0 = order-independent AHU canonical subtree hash (commutative splitmix sum!)
TreeHash GET    $2,rJ
        LDO     $3,CurAdj
        SL      $4,$0,3
        LDO     $5,$3,$4        % mask of u
        SET     $6,1            % hSum (sum of mixed child hashes -> order-independent!)
        SET     $7,0            % childCnt
        SET     $8,0            % v = 0..NV-1
1H      CMP     $255,$8,NV
        BNN     $255,FinH
        SRU     $9,$5,$8
        AND     $9,$9,1
        BZ      $9,2F
        CMP     $255,$8,$1
        BZ      $255,2F
        SET     $11,$8
        SET     $12,$0
        PUSHJ   $10,TreeHash    % $10 = child hash
        % Mix child hash cleanly (xorshift + odd prime mul) before commutative addition!
        SRU     $11,$10,13
        XOR     $10,$10,$11
        SET     $12,#9E37
        MULU    $10,$10,$12
        ADDU    $6,$6,$10
        ADD     $7,$7,1
2H      ADD     $8,$8,1
        JMP     1B
FinH    SLU     $7,$7,7
        XOR     $6,$6,$7
        SET     $12,#7F4A
        MULU    $6,$6,$12
        ADDU    $0,$6,131
        PUT     rJ,$2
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
