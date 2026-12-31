% TAOCP Vol. 1, Section 2.3.4.2 Exercise 8 [26]
% Dijkstra's Single-Source Shortest Path Algorithm on a 6-Vertex Weighted Digraph:
%   Vertices 0..5, directed weighted edges:
%     0->1(7), 0->2(9), 0->5(14), 1->2(10), 1->3(15), 2->3(11), 2->5(2), 3->4(6), 5->4(9)
%   Exact shortest distances from source 0: [0, 7, 9, 20, 20, 11]!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 2.3.4.2-8 [26] Dijkstra(0->0..5):",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NV      IS      6
NE      IS      9
INF     OCTA    999999
% Directed edges: { U(0), V(8), W(16) } = 24 bytes each
Edges   OCTA    0,1,7,  0,2,9,  0,5,14, 1,2,10, 1,3,15
        OCTA    2,3,11, 2,5,2,  3,4,6,  5,4,9
        GREG    @
Dist    OCTA    0,999999,999999,999999,999999,999999
DoneV   OCTA    0,0,0,0,0,0

        LOC     #100
Main    LDA     $0,Edges
        LDA     $1,Dist
        LDA     $2,DoneV
        LDO     $3,INF

        SET     $4,0            % outer step = 0..NV-1
Outer   % Pick unvisited vertex u with minimum Dist[u]
        NEG     $5,0,1          % u = -1
        SET     $6,$3           % bestD = INF
        SET     $7,0            % v = 0..5
PickU   SL      $8,$7,3
        LDO     $9,$2,$8        % DoneV[v]
        BNZ     $9,NextP
        LDO     $10,$1,$8       % Dist[v]
        CMP     $255,$10,$6
        BNN     $255,NextP
        SET     $6,$10
        SET     $5,$7
NextP   ADD     $7,$7,1
        CMP     $255,$7,NV
        BN      $255,PickU

        BN      $5,Finish
        SL      $8,$5,3
        SET     $9,1
        STO     $9,$2,$8        % DoneV[u] = 1

        % Relax all outgoing edges (u -> v, w)
        SET     $7,0            % e = 0..NE-1
Relax   MUL     $8,$7,24
        LDO     $9,$0,$8        % src
        CMP     $255,$9,$5
        BNZ     $255,NextR
        ADD     $255,$8,8
        LDO     $10,$0,$255     % dst
        ADD     $255,$8,16
        LDO     $11,$0,$255     % w
        ADD     $12,$6,$11      % cand = Dist[u] + w
        SL      $13,$10,3
        LDO     $14,$1,$13      % Dist[v]
        CMP     $255,$12,$14
        BNN     $255,NextR
        STO     $12,$1,$13      % Dist[v] = cand
NextR   ADD     $7,$7,1
        CMP     $255,$7,NE
        BN      $255,Relax

        ADD     $4,$4,1
        CMP     $255,$4,NV
        BN      $255,Outer

Finish  LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $4,0
1H      LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SL      $5,$4,3
        LDO     $7,$1,$5
        PUSHJ   $6,PrintUInt
        ADD     $4,$4,1
        CMP     $255,$4,NV
        BN      $255,1B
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
