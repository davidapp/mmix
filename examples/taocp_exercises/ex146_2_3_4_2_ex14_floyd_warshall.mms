% TAOCP Vol. 1, Section 2.3.4.2 Exercise 14 [24]
% Floyd-Warshall All-Pairs Shortest Paths & Graph Diameter / Transitive Closure:
%   5-vertex weighted directed graph (INF = 9999):
%     0->1(3), 0->2(8), 0->4(-4) [negative edge weight, no negative cycle!],
%     1->3(1), 1->4(7), 2->1(4), 3->0(2), 3->2(-5), 4->3(6)
%   Computes exact shortest path matrix D[5][5] (CLRS/TAOCP benchmark graph!):
%     Row 0: [0, 1, -3, 2, -4],  Row 4: [8, 5, 1, 6, 0],  sum_all = 28, min_dist = -5!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 2.3.4.2-14 [24] Floyd-Warshall (5v, neg edges): row0=[",0
M1      BYTE    "], sum=",0
M2      BYTE    ", min=",0
Sp      BYTE    " ",0
Minus   BYTE    "-",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NV      IS      5
INF     IS      9999
        GREG    @
Dist    OCTA    0,    3,    8,    INF,  -4
        OCTA    INF,  0,    INF,  1,    7
        OCTA    INF,  4,    0,    INF,  INF
        OCTA    2,    INF,  -5,   0,    INF
        OCTA    INF,  INF,  INF,  6,    0

        LOC     #100
Main    LDA     $0,Dist
        SET     $1,0            % k = 0..4
LpK     SET     $2,0            % i = 0..4
LpI     MUL     $3,$2,5
        ADD     $4,$3,$1
        SL      $4,$4,3
        LDO     $5,$0,$4        % D[i][k]
        SET     $6,0            % j = 0..4
LpJ     MUL     $7,$1,5
        ADD     $7,$7,$6
        SL      $7,$7,3
        LDO     $8,$0,$7        % D[k][j]
        ADD     $9,$5,$8        % cand = D[i][k] + D[k][j]
        ADD     $10,$3,$6
        SL      $10,$10,3
        LDO     $11,$0,$10      % D[i][j]
        CMP     $255,$9,$11
        BNN     $255,NoRel
        STO     $9,$0,$10
NoRel   ADD     $6,$6,1
        CMP     $255,$6,NV
        BN      $255,LpJ
        ADD     $2,$2,1
        CMP     $255,$2,NV
        BN      $255,LpI
        ADD     $1,$1,1
        CMP     $255,$1,NV
        BN      $255,LpK

        % Compute total sum & minimum entry over all 25 pairs
        SET     $1,0            % sum
        SET     $2,INF          % minVal
        SET     $3,0
1H      SL      $4,$3,3
        LDO     $5,$0,$4
        ADD     $1,$1,$5
        CMP     $255,$5,$2
        BNN     $255,2F
        SET     $2,$5
2H      ADD     $3,$3,1
        CMP     $255,$3,25
        BN      $255,1B

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $3,0
3H      BZ      $3,4F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
4H      SL      $4,$3,3
        LDO     $6,$0,$4
        PUSHJ   $5,PrintSInt
        ADD     $3,$3,1
        CMP     $255,$3,NV
        BN      $255,3B

        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $6,$1
        PUSHJ   $5,PrintSInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $6,$2
        PUSHJ   $5,PrintSInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

PrintSInt BNN   $0,1F
        GET     $1,rJ
        LDA     $255,Minus
        TRAP    0,Fputs,StdOut
        NEG     $0,0,$0
        PUT     rJ,$1
1H      LDA     $1,NumBuf
        ADD     $2,$1,31
        SET     $3,0
        STB     $3,$2,0
2H      DIVU    $0,$0,10
        GET     $4,rR
        ADD     $4,$4,'0'
        SUB     $2,$2,1
        STB     $4,$2,0
        BNZ     $0,2B
        SET     $255,$2
        TRAP    0,Fputs,StdOut
        POP     0,0
