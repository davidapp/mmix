% TAOCP Vol. 1, Section 2.2.3 Exercise 22 [24]
% Topological Sort with Directed Cycle Extraction (Algorithm T + Loop Finder):
%   Graph on 6 vertices (1..6) with edges:
%     1->2, 2->4, 4->5, 5->2 (cycle!), 5->6, 3->6.
%   After Kahn's zero-indegree peeling eliminates 1 and 3, remaining vertices have indeg>0;
%   following predecessor pointers backwards extracts the exact cycle: 2 -> 4 -> 5 -> 2!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 2.2.3-22 [24] TopoSort Cycle: peeled=",0
Mid     BYTE    ", cycle=",0
Arrow   BYTE    "->",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
N       IS      6
Edges   OCTA    1,2, 2,4, 4,5, 5,2, 5,6, 3,6
NEdges  IS      6
InDeg   LOC     @+64            % InDeg[1..6]
Removed LOC     @+64            % Removed[1..6]
        GREG    @
Pred    LOC     @+64            % Pred[v] = one unremoved predecessor of v
Vis     LOC     @+64            % visited flag for cycle walk
Path    LOC     @+64            % cycle vertices in forward order

        LOC     #100
Main    % Initialize arrays
        LDA     $0,InDeg
        LDA     $1,Removed
        SET     $2,0
        SET     $3,0
1H      SL      $4,$2,3
        STO     $3,$0,$4
        STO     $3,$1,$4
        ADD     $2,$2,1
        CMP     $255,$2,8
        BN      $255,1B

        % Count in-degrees from Edges
        LDA     $2,Edges
        SET     $3,0
2H      SL      $4,$3,4
        ADD     $4,$4,8
        LDO     $5,$2,$4        % v = dst
        SL      $6,$5,3
        LDO     $7,$0,$6
        ADD     $7,$7,1
        STO     $7,$0,$6
        ADD     $3,$3,1
        CMP     $255,$3,NEdges
        BN      $255,2B

        % Repeatedly peel any unremoved vertex with InDeg == 0
        SET     $3,0            % peeled count
PeelLp  SET     $4,1            % v = 1..N
        SET     $5,0            % found = 0
3H      SL      $6,$4,3
        LDO     $7,$1,$6        % Removed[v]
        BNZ     $7,4F
        LDO     $7,$0,$6        % InDeg[v]
        BNZ     $7,4F
        % Peel v!
        SET     $7,1
        STO     $7,$1,$6        % Removed[v] = 1
        ADD     $3,$3,1
        SET     $5,1
        % Decrement InDeg of outgoing neighbors of v
        SET     $8,0
5H      SL      $9,$8,4
        LDO     $10,$2,$9       % src
        CMP     $255,$10,$4
        BNZ     $255,6F
        ADD     $9,$9,8
        LDO     $11,$2,$9       % dst
        SL      $12,$11,3
        LDO     $13,$0,$12
        SUB     $13,$13,1
        STO     $13,$0,$12
6H      ADD     $8,$8,1
        CMP     $255,$8,NEdges
        BN      $255,5B
4H      ADD     $4,$4,1
        CMP     $255,$4,N
        BNP     $255,3B
        BNZ     $5,PeelLp

        % Record an unremoved predecessor for every unremoved vertex
        LDA     $4,Pred
        SET     $5,0
7H      SL      $6,$5,4
        LDO     $7,$2,$6        % u = src
        ADD     $6,$6,8
        LDO     $8,$2,$6        % v = dst
        SL      $9,$7,3
        LDO     $10,$1,$9       % Removed[u]
        BNZ     $10,8F
        SL      $9,$8,3
        LDO     $10,$1,$9       % Removed[v]
        BNZ     $10,8F
        STO     $7,$4,$9        % Pred[v] = u
8H      ADD     $5,$5,1
        CMP     $255,$5,NEdges
        BN      $255,7B

        % Pick first unremoved vertex and walk Pred until revisiting a vertex
        LDA     $5,Vis
        SET     $6,0
        SET     $7,0
9H      SL      $8,$6,3
        STO     $7,$5,$8
        ADD     $6,$6,1
        CMP     $255,$6,8
        BN      $255,9B

        SET     $6,1
L10     SL      $7,$6,3
        LDO     $8,$1,$7
        BZ      $8,L11
        ADD     $6,$6,1
        JMP     L10
L11     % Walk backwards along Pred until Vis[cur] != 0
        SL      $7,$6,3
        LDO     $8,$5,$7
        BNZ     $8,FoundCyc
        SET     $9,1
        STO     $9,$5,$7
        LDO     $6,$4,$7        % cur = Pred[cur]
        JMP     L11

FoundCyc % $6 is on the cycle; find min vertex on cycle for canonical print!
        SET     $7,$6           % start = $6
        SET     $8,$6           % minV = $6
        SET     $9,$6           % cur
L12     SL      $10,$9,3
        LDO     $9,$4,$10       % cur = Pred[cur]
        CMP     $255,$9,$8
        BNN     $255,L13
        SET     $8,$9
L13     CMP     $255,$9,$7
        BNZ     $255,L12

        % Collect cycle starting from minV ($8) walking backwards into Path[]
        LDA     $9,Path
        SET     $10,0           % len
        SET     $11,$8          % cur = minV
L14     SL      $12,$10,3
        STO     $11,$9,$12
        ADD     $10,$10,1
        SL      $12,$11,3
        LDO     $11,$4,$12      % Pred[cur]
        CMP     $255,$11,$8
        BNZ     $255,L14

        % Print header + peeled count
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $13,$3
        PUSHJ   $12,PrintUInt
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut

        % Print forward cycle: Path[0] -> Path[len-1] -> ... -> Path[1] -> Path[0]
        SET     $13,$8
        PUSHJ   $12,PrintUInt
        SUB     $11,$10,1
L15     CMP     $255,$11,1
        BN      $255,L16
        LDA     $255,Arrow
        TRAP    0,Fputs,StdOut
        SL      $12,$11,3
        LDO     $13,$9,$12
        PUSHJ   $12,PrintUInt
        SUB     $11,$11,1
        JMP     L15
L16     LDA     $255,Arrow
        TRAP    0,Fputs,StdOut
        SET     $13,$8
        PUSHJ   $12,PrintUInt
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
