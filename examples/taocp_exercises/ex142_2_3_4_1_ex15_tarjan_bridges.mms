% TAOCP Vol. 1, Section 2.3.4.1 Exercise 15 [28]
% Tarjan's Linear-Time DFS Discovery/Low-Link Algorithm for Articulation Points & Bridges!
%   7-vertex connected undirected graph (vertices 0..6):
%     Triangle {0,1,2} --bridge(2,3)--> vertex 3 --bridge(3,4)--> Triangle {4,5,6}
%     - Bridges (cut edges): (2,3) and (3,4) -> count = 2
%     - Articulation points (cut vertices): 2, 3, 4 -> count = 3 (mask = #1C = bits 2,3,4!)

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 2.3.4.1-15 [28] Tarjan Cut-Verts & Bridges: cuts=",0
M1      BYTE    " [",0
M2      BYTE    "], bridges=",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NV      IS      7
% Adjacency bitmasks for 7 vertices:
%   0:{1,2}, 1:{0,2}, 2:{0,1,3}, 3:{2,4}, 4:{3,5,6}, 5:{4,6}, 6:{4,5}
Adj     OCTA    #06, #05, #0B, #14, #68, #50, #30
Disc    OCTA    0,0,0,0,0,0,0   % 0 = unvisited; 1..NV = DFS discovery time
Low     OCTA    0,0,0,0,0,0,0
        GREG    @
IsCut   OCTA    0,0,0,0,0,0,0
        GREG    @
Timer   OCTA    0
BrCnt   OCTA    0

        LOC     #100
Main    SET     $0,0
        STO     $0,Timer
        STO     $0,BrCnt

        % DFS(u=0, parent=-1)
        SET     $1,0
        NEG     $2,0,1
        PUSHJ   $0,TarjanDFS

        % Count articulation points
        LDA     $1,IsCut
        SET     $2,0            % cutCnt
        SET     $3,0
1H      SL      $4,$3,3
        LDO     $5,$1,$4
        ADD     $2,$2,$5
        ADD     $3,$3,1
        CMP     $255,$3,NV
        BN      $255,1B

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $7,$2
        PUSHJ   $6,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut

        SET     $3,0
        SET     $4,0            % first flag
2H      SL      $5,$3,3
        LDO     $8,$1,$5
        BZ      $8,3F
        BZ      $4,4F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
4H      SET     $4,1
        SET     $7,$3
        PUSHJ   $6,PrintUInt
3H      ADD     $3,$3,1
        CMP     $255,$3,NV
        BN      $255,2B

        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        LDO     $7,BrCnt
        PUSHJ   $6,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% TarjanDFS($0 = u, $1 = parent)
TarjanDFS GET   $2,rJ
        LDO     $3,Timer
        ADD     $3,$3,1
        STO     $3,Timer        % disc[u] = low[u] = ++Timer
        LDA     $4,Disc
        LDA     $5,Low
        SL      $6,$0,3
        STO     $3,$4,$6
        STO     $3,$5,$6

        LDA     $7,Adj
        LDO     $8,$7,$6        % neighbor mask of u
        SET     $9,0            % children = 0
        SET     $10,0           % v = 0..NV-1
1H      CMP     $255,$10,NV
        BNN     $255,DoneU
        SRU     $11,$8,$10
        AND     $11,$11,1
        BZ      $11,NextV
        CMP     $255,$10,$1     % skip parent edge
        BZ      $255,NextV

        SL      $12,$10,3
        LDO     $13,$4,$12      % Disc[v]
        BNZ     $13,BackE

        % Tree edge (u -> v)
        ADD     $9,$9,1         % children++
        SET     $15,$10
        SET     $16,$0
        PUSHJ   $14,TarjanDFS

        % Low[u] = min(Low[u], Low[v])
        LDO     $14,$5,$6       % Low[u]
        LDO     $15,$5,$12      % Low[v]
        CMP     $255,$15,$14
        BNN     $255,2F
        STO     $15,$5,$6
2H      % Bridge test: Low[v] > Disc[u]
        LDO     $16,$4,$6       % Disc[u]
        CMP     $255,$15,$16
        BNP     $255,3F
        LDO     $17,BrCnt
        ADD     $17,$17,1
        STO     $17,BrCnt
3H      % Cut vertex test (non-root): parent != -1 && Low[v] >= Disc[u]
        BN      $1,NextV
        CMP     $255,$15,$16
        BN      $255,NextV
        LDA     $18,IsCut
        SET     $19,1
        STO     $19,$18,$6
        JMP     NextV

BackE   % Back edge: Low[u] = min(Low[u], Disc[v])
        LDO     $14,$5,$6
        CMP     $255,$13,$14
        BNN     $255,NextV
        STO     $13,$5,$6

NextV   ADD     $10,$10,1
        JMP     1B

DoneU   % Root cut vertex test: parent == -1 && children > 1
        BNN     $1,RetU
        CMP     $255,$9,1
        BNP     $255,RetU
        LDA     $18,IsCut
        SET     $19,1
        STO     $19,$18,$6
RetU    PUT     rJ,$2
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
