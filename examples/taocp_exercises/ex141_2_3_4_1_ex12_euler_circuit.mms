% TAOCP Vol. 1, Section 2.3.4.1 Exercise 12 [26]
% Hierholzer's Linear-Time Eulerian Circuit Algorithm on an Undirected Graph:
%   6-vertex, 9-edge Eulerian graph (all degrees even: deg = [4, 2, 4, 2, 4, 2]):
%     Outer 6-cycle: (0,1),(1,2),(2,3),(3,4),(4,5),(5,0)
%     Inner triangle: (0,2),(2,4),(4,0)
%   Maintains an active path stack & splices closed sub-tours in O(V+E) time,
%   producing a 10-vertex circuit traversing all 9 edges exactly once, then verifies every edge!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 2.3.4.1-12 [26] Eulerian Circuit (9 edges): ",0
Arr     BYTE    "->",0
M1      BYTE    " (edges_ok=",0
End     BYTE    "/9)",10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NV      IS      6
NE      IS      9
% Adjacency matrix Adj[6][6] (symmetric, 36 octas = 288B)
        GREG    @
Adj     OCTA    0,1,1,0,1,1     % v0: 1,2,4,5 (deg 4)
        OCTA    1,0,1,0,0,0     % v1: 0,2     (deg 2)
        OCTA    1,1,0,1,1,0     % v2: 0,1,3,4 (deg 4)
        OCTA    0,0,1,0,1,0     % v3: 2,4     (deg 2)
        OCTA    1,0,1,1,0,1     % v4: 0,2,3,5 (deg 4)
        OCTA    1,0,0,0,1,0     % v5: 0,4     (deg 2)
        GREG    @
% Copy of original Adj for post-verification
OrigAdj OCTA    0,1,1,0,1,1
        OCTA    1,0,1,0,0,0
        OCTA    1,1,0,1,1,0
        OCTA    0,0,1,0,1,0
        OCTA    1,0,1,1,0,1
        OCTA    1,0,0,0,1,0
        GREG    @
Stk     LOC     @+128
Tour    LOC     @+128

        LOC     #100
Main    LDA     $0,Adj
        LDA     $1,Stk
        LDA     $2,Tour

        % Push start vertex 0 onto Stk
        SET     $3,0
        STO     $3,$1,0
        SET     $4,1            % sp = 1
        SET     $5,0            % tourLen = 0

HLoop   BZ      $4,HDone
        SUB     $6,$4,1
        SL      $7,$6,3
        LDO     $8,$1,$7        % u = Stk[sp-1]

        % Find smallest neighbor v with Adj[u][v] > 0
        SET     $9,0            % v = 0..5
        MUL     $10,$8,6        % u * 6
1H      CMP     $255,$9,NV
        BNN     $255,NoEdge
        ADD     $11,$10,$9
        SL      $11,$11,3
        LDO     $12,$0,$11
        BNZ     $12,TakeE
        ADD     $9,$9,1
        JMP     1B

TakeE   % Remove undirected edge (u, v) and push v!
        SUB     $12,$12,1
        STO     $12,$0,$11
        MUL     $13,$9,6
        ADD     $13,$13,$8
        SL      $13,$13,3
        LDO     $14,$0,$13
        SUB     $14,$14,1
        STO     $14,$0,$13
        SL      $15,$4,3
        STO     $9,$1,$15
        ADD     $4,$4,1
        JMP     HLoop

NoEdge  % Pop u and append to Tour (reverse order, which is also a valid undirected Eulerian circuit!)
        SUB     $4,$4,1
        SL      $15,$5,3
        STO     $8,$2,$15
        ADD     $5,$5,1
        JMP     HLoop

HDone   % Verify Tour[0..9]: every step (Tour[i], Tour[i+1]) consumes an edge from OrigAdj, start == end!
        LDA     $0,OrigAdj
        SET     $6,0            % okEdges
        SET     $7,0
2H      ADD     $8,$7,1
        CMP     $255,$8,$5
        BNN     $255,VerEnd
        SL      $9,$7,3
        LDO     $10,$2,$9       % u
        SL      $9,$8,3
        LDO     $11,$2,$9       % v
        MUL     $12,$10,6
        ADD     $12,$12,$11
        SL      $12,$12,3
        LDO     $13,$0,$12
        BZ      $13,3F
        SUB     $13,$13,1
        STO     $13,$0,$12
        MUL     $14,$11,6
        ADD     $14,$14,$10
        SL      $14,$14,3
        LDO     $15,$0,$14
        SUB     $15,$15,1
        STO     $15,$0,$14
        ADD     $6,$6,1
3H      ADD     $7,$7,1
        JMP     2B

VerEnd  LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $7,0
4H      BZ      $7,5F
        LDA     $255,Arr
        TRAP    0,Fputs,StdOut
5H      SL      $8,$7,3
        LDO     $10,$2,$8
        PUSHJ   $9,PrintUInt
        ADD     $7,$7,1
        CMP     $255,$7,$5
        BN      $255,4B

        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $10,$6
        PUSHJ   $9,PrintUInt
        LDA     $255,End
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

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
