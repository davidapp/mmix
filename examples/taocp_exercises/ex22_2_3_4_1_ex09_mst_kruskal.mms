% TAOCP Vol. 1, Section 2.3.4.1 Exercise 9 [26]
% Minimum Spanning Tree (Kruskal's Algorithm with Insertion Sort + Union-Find).
% Classic 7-vertex weighted undirected graph (1..7, 11 edges):
%   (1,2,7),(1,4,5),(2,3,8),(2,4,9),(2,5,7),(3,5,5),
%   (4,5,15),(4,6,6),(5,6,8),(5,7,9),(6,7,11)
% Exact MST picks 6 edges with weights 5+5+6+7+7+9 = 39!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 2.3.4.1-9 [26] Kruskal MST: edges=",0
Mid     BYTE    ", total_weight=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NV      IS      7
NE      IS      11
% Edge table: 24 bytes each = { W(0), U(8), V(16) }
Edges   OCTA    7,1,2,  5,1,4,  8,2,3,  9,2,4,  7,2,5,  5,3,5
        OCTA    15,4,5, 6,4,6,  8,5,6,  9,5,7,  11,6,7
        GREG    @
Parent  LOC     @+80

        LOC     #100
Main    % 1) Sort 11 edges by weight W ascending (insertion sort on 24-byte records)
        LDA     $0,Edges
        SET     $1,1            % i = 1..NE-1
1H      CMP     $255,$1,NE
        BNN     $255,SortDone
        MUL     $2,$1,24
        LDO     $3,$0,$2        % keyW
        ADD     $255,$2,8
        LDO     $4,$0,$255      % keyU
        ADD     $255,$2,16
        LDO     $5,$0,$255      % keyV
        SUB     $6,$1,1         % j = i - 1
2H      BN      $6,3F
        MUL     $7,$6,24
        LDO     $8,$0,$7        % E[j].W
        CMP     $255,$8,$3
        BNP     $255,3F
        % Shift E[j] -> E[j+1]
        ADD     $9,$7,24
        STO     $8,$0,$9
        ADD     $255,$7,8
        LDO     $10,$0,$255
        ADD     $255,$9,8
        STO     $10,$0,$255
        ADD     $255,$7,16
        LDO     $10,$0,$255
        ADD     $255,$9,16
        STO     $10,$0,$255
        SUB     $6,$6,1
        JMP     2B
3H      ADD     $6,$6,1
        MUL     $7,$6,24
        STO     $3,$0,$7
        ADD     $255,$7,8
        STO     $4,$0,$255
        ADD     $255,$7,16
        STO     $5,$0,$255
        ADD     $1,$1,1
        JMP     1B

SortDone % 2) Init Union-Find Parent[1..NV] = i
        LDA     $1,Parent
        SET     $2,1
4H      SL      $3,$2,3
        STO     $2,$1,$3
        ADD     $2,$2,1
        CMP     $255,$2,NV
        BNP     $255,4B

        % 3) Kruskal scan over sorted edges
        SET     $2,0            % mstEdges = 0
        SET     $3,0            % mstWeight = 0
        SET     $4,0            % idx = 0..NE-1
5H      CMP     $255,$4,NE
        BNN     $255,Done
        MUL     $5,$4,24
        LDO     $6,$0,$5        % w
        ADD     $255,$5,8
        LDO     $7,$0,$255      % u
        ADD     $255,$5,16
        LDO     $8,$0,$255      % v

        % Find(u) -> $9, Find(v) -> $10
        SET     $10,$7
        PUSHJ   $9,Find
        SET     $11,$8
        PUSHJ   $10,Find
        CMP     $255,$9,$10
        BZ      $255,6F         % same component -> skip cycle edge
        % Union: Parent[ru] = rv
        SL      $11,$9,3
        STO     $10,$1,$11
        ADD     $2,$2,1
        ADD     $3,$3,$6
6H      ADD     $4,$4,1
        JMP     5B

Done    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $6,$2
        PUSHJ   $5,PrintUInt
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        SET     $6,$3
        PUSHJ   $5,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

Find    LDA     $1,Parent
1H      SL      $2,$0,3
        LDO     $3,$1,$2
        CMP     $255,$3,$0
        BZ      $255,2F
        SET     $0,$3
        JMP     1B
2H      POP     1,0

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
