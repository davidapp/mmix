% TAOCP Vol. 1, Section 2.3.4.1 Exercise 6 [24]
% Breadth-First Search (BFS) Shortest-Path Distances & Bipartite 2-Coloring Check!
%   6-vertex bipartite graph (0..5): edges (0,1),(0,3),(1,2),(1,4),(2,5),(3,4),(4,5).
%   BFS from vertex 0 computes exact shortest hop distances [0, 1, 2, 1, 2, 3]
%   and verifies bipartiteness (0 same-parity edge conflicts -> bipartite=1)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 2.3.4.1-6 [24] BFS dist(0->0..5):",0
Sp      BYTE    " ",0
Mid     BYTE    ", bipartite=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NV      IS      6
NE      IS      7
Edges   OCTA    0,1, 0,3, 1,2, 1,4, 2,5, 3,4, 4,5
        GREG    @
Dist    OCTA    -1,-1,-1,-1,-1,-1
Queue   LOC     @+64

        LOC     #100
Main    LDA     $0,Edges
        LDA     $1,Dist
        LDA     $2,Queue
        SET     $3,0
        STO     $3,$1,0         % Dist[0] = 0
        STO     $3,$2,0         % Queue[0] = 0
        SET     $4,0            % qHead = 0
        SET     $5,1            % qTail = 1
        SET     $6,1            % bipartite = 1

BfsLp   CMP     $255,$4,$5
        BNN     $255,Done
        SL      $7,$4,3
        LDO     $8,$2,$7        % u = Queue[qHead++]
        ADD     $4,$4,1
        SL      $7,$8,3
        LDO     $9,$1,$7        % du = Dist[u]

        % Scan all undirected edges incident to u
        SET     $10,0           % e = 0..NE-1
EdgeLp  SL      $11,$10,4
        LDO     $12,$0,$11      % a
        ADD     $11,$11,8
        LDO     $13,$0,$11      % b
        CMP     $255,$12,$8
        BZ      $255,UseB
        CMP     $255,$13,$8
        BZ      $255,UseA
        JMP     NextE
UseB    SET     $14,$13         % neighbor v = b
        JMP     CheckV
UseA    SET     $14,$12         % neighbor v = a
CheckV  SL      $15,$14,3
        LDO     $16,$1,$15      % dv = Dist[v]
        BNN     $16,SeenV
        ADD     $17,$9,1        % du + 1
        STO     $17,$1,$15      % Dist[v] = du + 1
        SL      $18,$5,3
        STO     $14,$2,$18      % Queue[qTail++] = v
        ADD     $5,$5,1
        JMP     NextE
SeenV   % If (du & 1) == (dv & 1), graph has odd cycle -> not bipartite!
        XOR     $17,$9,$16
        AND     $17,$17,1
        BNZ     $17,NextE
        SET     $6,0
NextE   ADD     $10,$10,1
        CMP     $255,$10,NE
        BN      $255,EdgeLp
        JMP     BfsLp

Done    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $7,0
1H      LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SL      $8,$7,3
        LDO     $10,$1,$8
        PUSHJ   $9,PrintUInt
        ADD     $7,$7,1
        CMP     $255,$7,NV
        BN      $255,1B

        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        SET     $10,$6
        PUSHJ   $9,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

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
