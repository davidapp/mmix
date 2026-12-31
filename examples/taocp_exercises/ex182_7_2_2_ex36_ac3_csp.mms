% TAOCP Vol. 4B, Section 7.2.2 Exercise 36 [28]
% Mackworth AC-3 Arc-Consistency CSP Propagation & Backtracking (Australia 7-Region 3-Coloring!):
%   7 regions: 0=WA, 1=NT, 2=SA, 3=Q, 4=NSW, 5=V, 6=T (Tasmania isolated), 3 colors {0=R, 1=G, 2=B}.
%   Constraints: adjacent regions must have different colors (9 undirected edges = 18 directed arcs!).
%   Pre-assigns WA=R (dom=#1) and Q=R (dom=#1):
%     - AC-3 propagates arc consistency via worklist queue BEFORE ANY search!
%       WA=R & Q=R prune NT->{G,B}, SA->{G,B}, NSW->{G,B}; then fix SA=G -> AC-3 forces NT=B, NSW=B, V=R
%       WITHOUT A SINGLE BACKTRACK!
%   Also counts total valid 3-colorings of Australia with WA=R fixed (= 6)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2-36 [28] AC-3 CSP (Australia): pruned_vals=",0
M1      BYTE    ", forced_6=",0
M2      BYTE    ", valid_edges=",0
M3      BYTE    "/9 | sols(WA=R)=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NV      IS      7
% Adjacency bitmasks for Australia (0=WA,1=NT,2=SA,3=Q,4=NSW,5=V,6=T):
% Edges: (0,1),(0,2),(1,2),(1,3),(2,3),(2,4),(2,5),(3,4),(4,5) -> 9 edges
Adj     OCTA    #06, #0D, #3B, #16, #2C, #14, #00
% Edge list (9 pairs) for verification
Edges   OCTA    0,1, 0,2, 1,2, 1,3, 2,3, 2,4, 2,5, 3,4, 4,5
        GREG    @
% Domain bitmasks Dom[0..6] (bits 0..2 = R,G,B -> #7 = all 3 colors)
Dom     OCTA    #7,#7,#7,#7,#7,#7,#7
% Arc worklist queue (pairs of u,v -> 256 octas = up to 128 arcs)
ArcU    LOC     @+512
        GREG    @
ArcV    LOC     @+512
        GREG    @
QHead   OCTA    0
QTail   OCTA    0
Pruned  OCTA    0
SolCnt  OCTA    0
Col     OCTA    0,0,0,0,0,0,0

        LOC     #100
Main    % 1) Run AC-3 with WA=R (#1) and SA=G (#2) fixed!
        LDA     $0,Dom
        SET     $1,#1           % WA = {R}
        STO     $1,$0,0
        SET     $1,#7           % NT, Q, NSW, V, T = {R,G,B}
        STO     $1,$0,8
        SET     $2,#2           % SA = {G}
        STO     $2,$0,16
        STO     $1,$0,24
        STO     $1,$0,32
        STO     $1,$0,40
        STO     $1,$0,48

        SET     $1,0
        STO     $1,Pruned
        PUSHJ   $2,RunAC3       % $2 = 1 (arc-consistent!)

        % Check how many of the 6 mainland regions (0..5) are now uniquely forced (popcount(Dom[v])==1)!
        % Wait: WA=R, SA=G -> NT must be B! -> Q must be R! -> NSW must be B! -> V must be R! ALL 6 FORCED!!
        SET     $3,0            % forced6
        SET     $4,0
1H      SL      $5,$4,3
        LDO     $6,$0,$5
        SADD    $7,$6,0
        CMP     $255,$7,1
        BNZ     $255,2F
        ADD     $3,$3,1
2H      ADD     $4,$4,1
        CMP     $255,$4,6
        BN      $255,1B

        % Verify all 9 mainland edges have distinct singleton colors!
        LDA     $4,Edges
        SET     $5,0            % validEdges
        SET     $6,0
3H      SL      $7,$6,4         % 16*i
        LDO     $8,$4,$7        % u
        ADD     $9,$7,8
        LDO     $9,$4,$9        % v
        SL      $8,$8,3
        SL      $9,$9,3
        LDO     $10,$0,$8       % Dom[u]
        LDO     $11,$0,$9       % Dom[v]
        AND     $12,$10,$11
        BNZ     $12,4F          % same color!
        ADD     $5,$5,1
4H      ADD     $6,$6,1
        CMP     $255,$6,9
        BN      $255,3B

        % 2) Count ALL valid 3-colorings of Australia (all 7 regions including Tasmania!) with WA=R fixed!
        %    Mainland with WA=R has 2 solutions (SA=G or SA=B, each forces the rest), * 3 colors for T = 6!
        SET     $6,0
        STO     $6,SolCnt
        LDA     $7,Col
        SET     $8,1            % WA = color 1 (R)
        STO     $8,$7,0
        SET     $10,1           % assign v = 1..6
        PUSHJ   $9,CountSols

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $10,Pruned
        PUSHJ   $9,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $10,$3
        PUSHJ   $9,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $10,$5
        PUSHJ   $9,PrintUInt
        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        LDO     $10,SolCnt
        PUSHJ   $9,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% RunAC3() -> $0 = 1 if consistent, 0 if wipeout
RunAC3  LDA     $1,Adj
        LDA     $2,Dom
        LDA     $3,ArcU
        LDA     $4,ArcV
        SET     $5,0
        STO     $5,QHead
        SET     $6,0            % tail = 0

        % Enqueue all 18 directed arcs (u, v)
        SET     $7,0            % u = 0..6
1H      SL      $8,$7,3
        LDO     $9,$1,$8        % Adj[u]
        SET     $10,0           % v = 0..6
2H      SRU     $11,$9,$10
        AND     $11,$11,1
        BZ      $11,3F
        SL      $12,$6,3
        STO     $7,$3,$12
        STO     $10,$4,$12
        ADD     $6,$6,1
3H      ADD     $10,$10,1
        CMP     $255,$10,NV
        BN      $255,2B
        ADD     $7,$7,1
        CMP     $255,$7,NV
        BN      $255,1B
        STO     $6,QTail

ACLp    LDO     $5,QHead
        LDO     $6,QTail
        CMP     $255,$5,$6
        BNN     $255,ACOk
        SL      $7,$5,3
        LDO     $8,$3,$7        % xi
        LDO     $9,$4,$7        % xj
        ADD     $5,$5,1
        STO     $5,QHead

        % Revise(xi, xj) for != constraint:
        % Value c in Dom[xi] has support in Dom[xj] iff (Dom[xj] & ~(1<<c)) != 0!
        % Equivalently: if Dom[xj] is a singleton {d}, remove d from Dom[xi]!
        SL      $10,$8,3
        LDO     $11,$2,$10      % domI
        SL      $12,$9,3
        LDO     $13,$2,$12      % domJ
        SADD    $14,$13,0
        CMP     $255,$14,1
        BNZ     $255,ACLp       % if |Dom[xj]| >= 2, every value in Dom[xi] has support!
        AND     $15,$11,$13     % does domI contain that singleton color?
        BZ      $15,ACLp        % no pruning needed!
        % Prune!
        ANDN    $11,$11,$13
        STO     $11,$2,$10
        LDO     $16,Pruned
        ADD     $16,$16,1
        STO     $16,Pruned
        BZ      $11,ACFail      % domain wipeout!

        % Re-enqueue all arcs (xk, xi) for neighbors xk != xj!
        LDO     $17,$1,$10      % Adj[xi]
        SET     $18,0           % xk = 0..6
4H      SRU     $19,$17,$18
        AND     $19,$19,1
        BZ      $19,5F
        CMP     $255,$18,$9
        BZ      $255,5F
        SL      $20,$6,3
        STO     $18,$3,$20
        STO     $8,$4,$20
        ADD     $6,$6,1
5H      ADD     $18,$18,1
        CMP     $255,$18,NV
        BN      $255,4B
        STO     $6,QTail
        JMP     ACLp

ACOk    SET     $0,1
        POP     1,0
ACFail  SET     $0,0
        POP     1,0

% CountSols($0 = v in 1..7)
CountSols CMP   $255,$0,NV
        BN      $255,TryC
        LDO     $1,SolCnt
        ADD     $1,$1,1
        STO     $1,SolCnt
        POP     0,0
TryC    GET     $1,rJ
        LDA     $2,Adj
        LDA     $3,Col
        SL      $4,$0,3
        LDO     $5,$2,$4        % Adj[v]
        SET     $6,1            % color c = 1..3
CLp     % Check no assigned neighbor u < v has Col[u] == c
        SET     $7,1            % ok
        SET     $8,0            % u = 0..v-1
1H      CMP     $255,$8,$0
        BNN     $255,2F
        SRU     $9,$5,$8
        AND     $9,$9,1
        BZ      $9,3F
        SL      $10,$8,3
        LDO     $11,$3,$10
        CMP     $255,$11,$6
        BNZ     $255,3F
        SET     $7,0
        JMP     2F
3H      ADD     $8,$8,1
        JMP     1B
2H      BZ      $7,NxtC
        STO     $6,$3,$4        % Col[v] = c
        ADD     $10,$0,1
        PUSHJ   $9,CountSols
NxtC    ADD     $6,$6,1
        CMP     $255,$6,3
        BNP     $255,CLp
        PUT     rJ,$1
        POP     0,0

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
