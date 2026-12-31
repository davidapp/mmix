% TAOCP Vol. 4B, Section 7.2.2.2 Exercise 14 / Aspvall-Plass-Tarjan 2-SAT via SCC [27]
% Linear-Time 2-SAT Solver via Kosaraju's Strongly Connected Components (Implication Graph):
%   For 4 variables x0..x3 (8 literal nodes: +v = 2*v, -v = 2*v+1):
%   Each clause (a v b) adds two directed implication edges: (~a -> b) and (~b -> a).
%   Formula is SAT iff for every v, comp[2*v] != comp[2*v+1]; assignment x_v = (comp[2*v] > comp[2*v+1])!
%   Instance 1 (SAT, 6 clauses): finds valid assignment & verifies 6/6 clauses satisfied!
%   Instance 2 (UNSAT, adds contradictory cycle x0->x1->~x0 and ~x0->x1->x0): detects comp[0]==comp[1] -> 0!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2.2-14 [27] 2-SAT (Kosaraju SCC): F1_sat=",0
M1      BYTE    " (verified=",0
M2      BYTE    "/6) | F2_unsat=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NV      IS      4
NLit    IS      8               % literals 0..7: 2*v = +x_v, 2*v+1 = ~x_v
% F1: (x0 v x1), (~x0 v x2), (~x1 v x2), (~x2 v x3), (~x3 v x0), (x1 v ~x3)
% Encoded as literal IDs (0=+x0, 1=~x0, 2=+x1, 3=~x1, 4=+x2, 5=~x2, 6=+x3, 7=~x3)
F1      OCTA    0,2,  1,4,  3,4,  5,6,  7,0,  2,7
NF1     IS      6
% F2: (x0 v x1), (x0 v ~x1), (~x0 v x1), (~x0 v ~x1) -> UNSAT!
F2      OCTA    0,2,  0,3,  1,2,  1,3
NF2     IS      4
        GREG    @
% Adjacency bitmasks for 8 literal nodes (forward & reverse implication graphs)
Fwd     LOC     @+64
Rev     LOC     @+64
Vis     LOC     @+64
Order   LOC     @+64
        GREG    @
Comp    LOC     @+64
Assign  LOC     @+32
OrdLen  OCTA    0
CurComp OCTA    0

        LOC     #100
Main    % 1) Solve F1 (SAT)
        LDA     $1,F1
        SET     $2,NF1
        PUSHJ   $0,Solve2SAT    % $0 = 1 (SAT)

        % Verify all 6 clauses of F1 under Assign[0..3]
        LDA     $1,F1
        LDA     $2,Assign
        SET     $3,0            % verified count
        SET     $4,0
1H      SL      $5,$4,4
        LDO     $6,$1,$5        % lit a
        ADD     $5,$5,8
        LDO     $7,$1,$5        % lit b
        SRU     $8,$6,1
        SL      $8,$8,3
        LDO     $8,$2,$8        % val(var_a) in {0,1}
        AND     $9,$6,1         % neg?
        XOR     $8,$8,$9        % truth(a)
        SRU     $10,$7,1
        SL      $10,$10,3
        LDO     $10,$2,$10
        AND     $11,$7,1
        XOR     $10,$10,$11     % truth(b)
        OR      $8,$8,$10
        ADD     $3,$3,$8
        ADD     $4,$4,1
        CMP     $255,$4,NF1
        BN      $255,1B
        SET     $1,$3           % $1 = 6

        % 2) Solve F2 (UNSAT)
        LDA     $3,F2
        SET     $4,NF2
        PUSHJ   $2,Solve2SAT    % $2 = 0 (UNSAT)

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $4,$0
        PUSHJ   $3,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $4,$1
        PUSHJ   $3,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $4,$2
        PUSHJ   $3,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% Solve2SAT($0 = clausePtr, $1 = nClauses) -> $0 = 1 if SAT else 0 (fills Assign[0..3])
Solve2SAT GET   $2,rJ
        LDA     $3,Fwd
        LDA     $4,Rev
        LDA     $5,Vis
        LDA     $6,Comp
        SET     $7,0
        SET     $8,0
1H      SL      $9,$7,3
        STO     $8,$3,$9
        STO     $8,$4,$9
        STO     $8,$5,$9
        NEG     $10,0,1
        STO     $10,$6,$9       % Comp[u] = -1
        ADD     $7,$7,1
        CMP     $255,$7,NLit
        BN      $255,1B

        % Build implication graph: (a v b) => (~a -> b) and (~b -> a)
        SET     $7,0
2H      CMP     $255,$7,$1
        BNN     $255,Pass1
        SL      $8,$7,4
        LDO     $9,$0,$8        % a
        ADD     $8,$8,8
        LDO     $10,$0,$8       % b
        XOR     $11,$9,1        % ~a
        XOR     $12,$10,1       % ~b
        % Edge ~a -> b
        SL      $13,$11,3
        LDO     $14,$3,$13
        SET     $15,1
        SLU     $15,$15,$10
        OR      $14,$14,$15
        STO     $14,$3,$13      % Fwd[~a] |= 1<<b
        SL      $13,$10,3
        LDO     $14,$4,$13
        SET     $15,1
        SLU     $15,$15,$11
        OR      $14,$14,$15
        STO     $14,$4,$13      % Rev[b] |= 1<<~a
        % Edge ~b -> a
        SL      $13,$12,3
        LDO     $14,$3,$13
        SET     $15,1
        SLU     $15,$15,$9
        OR      $14,$14,$15
        STO     $14,$3,$13      % Fwd[~b] |= 1<<a
        SL      $13,$9,3
        LDO     $14,$4,$13
        SET     $15,1
        SLU     $15,$15,$12
        OR      $14,$14,$15
        STO     $14,$4,$13      % Rev[a] |= 1<<~b
        ADD     $7,$7,1
        JMP     2B

Pass1   % Kosaraju Pass 1: DFS on Fwd to compute finish order
        SET     $7,0
        STO     $7,OrdLen
        SET     $7,0
3H      SL      $8,$7,3
        LDO     $9,$5,$8
        BNZ     $9,4F
        SET     $11,$7
        PUSHJ   $10,Dfs1
4H      ADD     $7,$7,1
        CMP     $255,$7,NLit
        BN      $255,3B

        % Kosaraju Pass 2: DFS on Rev in reverse finish order assigning Comp[u] = 0,1,...
        SET     $7,0
        STO     $7,CurComp
        LDA     $8,Order
        SET     $7,NLit-1
5H      SL      $9,$7,3
        LDO     $10,$8,$9       % u = Order[i]
        SL      $11,$10,3
        LDO     $12,$6,$11      % Comp[u]
        BNN     $12,6F
        SET     $14,$10
        PUSHJ   $13,Dfs2
        LDO     $13,CurComp
        ADD     $13,$13,1
        STO     $13,CurComp
6H      SUB     $7,$7,1
        BNN     $7,5B

        % Check satisfiability & build model: Assign[v] = (Comp[2v] > Comp[2v+1]) ? 1 : 0
        LDA     $7,Assign
        SET     $8,0            % v = 0..3
7H      SL      $9,$8,1         % 2*v
        SL      $10,$9,3
        LDO     $11,$6,$10      % Comp[+v]
        ADD     $10,$10,8
        LDO     $12,$6,$10      % Comp[~v]
        CMP     $255,$11,$12
        BZ      $255,IsUnsat    % +v and ~v in same SCC -> UNSAT!
        ZSP     $13,$255,1      % 1 iff Comp[+v] > Comp[~v]
        SL      $14,$8,3
        STO     $13,$7,$14
        ADD     $8,$8,1
        CMP     $255,$8,NV
        BN      $255,7B

        SET     $0,1
        PUT     rJ,$2
        POP     1,0
IsUnsat SET     $0,0
        PUT     rJ,$2
        POP     1,0

Dfs1    GET     $1,rJ
        LDA     $2,Vis
        LDA     $3,Fwd
        SL      $4,$0,3
        SET     $5,1
        STO     $5,$2,$4
        LDO     $5,$3,$4        % adj mask
        SET     $6,0            % w = 0..7
1H      SET     $7,1
        SLU     $7,$7,$6
        AND     $255,$5,$7
        BZ      $255,2F
        SL      $8,$6,3
        LDO     $9,$2,$8
        BNZ     $9,2F
        SET     $11,$6
        PUSHJ   $10,Dfs1
2H      ADD     $6,$6,1
        CMP     $255,$6,NLit
        BN      $255,1B
        LDA     $6,Order
        LDO     $7,OrdLen
        SL      $8,$7,3
        STO     $0,$6,$8
        ADD     $7,$7,1
        STO     $7,OrdLen
        PUT     rJ,$1
        POP     0,0

Dfs2    GET     $1,rJ
        LDA     $2,Comp
        LDA     $3,Rev
        SL      $4,$0,3
        LDO     $5,CurComp
        STO     $5,$2,$4        % Comp[u] = CurComp
        LDO     $5,$3,$4        % rev adj mask
        SET     $6,0
1H      SET     $7,1
        SLU     $7,$7,$6
        AND     $255,$5,$7
        BZ      $255,2F
        SL      $8,$6,3
        LDO     $9,$2,$8
        BNN     $9,2F
        SET     $11,$6
        PUSHJ   $10,Dfs2
2H      ADD     $6,$6,1
        CMP     $255,$6,NLit
        BN      $255,1B
        PUT     rJ,$1
        POP     0,0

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
