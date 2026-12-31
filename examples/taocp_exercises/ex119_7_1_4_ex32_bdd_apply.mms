% TAOCP Vol. 4A, Section 7.1.4 Exercise 32 / Algorithm S (ROBDD Apply Synthesis) [30]
% Reduced Ordered Binary Decision Diagram (ROBDD) Synthesis `Apply(op, f, g)` with
% Canonical Unique-Table Sharing (`MakeNode` eliminates redundant nodes lo==hi & deduplicates!):
%   f(x1,x2,x3,x4) = (x1 & x2) | x3      (#SAT = 10)
%   g(x1,x2,x3,x4) = (x2 & x4) | x1      (#SAT = 10)
%   Synthesizes h1 = Apply(AND, f, g) and h2 = Apply(OR, f, g),
%   computes exact #SAT(h1) = 7, #SAT(h2) = 13, and verifies BOTH against all 16 truth-table rows!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.1.4-32 [30] ROBDD Apply: #SAT(f&g)=",0
M1      BYTE    ", #SAT(f|g)=",0
M2      BYTE    ", nodes=",0
M3      BYTE    ", tt_match=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% BDD Node Pool: 24 bytes each = { VAR(0: 1..4, 5=sink), LO(8), HI(16) }
% Node 0 = FALSE sink (VAR=5), Node 1 = TRUE sink (VAR=5)
NextId  OCTA    2
CurOp   OCTA    0               % 0 = AND, 1 = OR
        GREG    @
Nodes   LOC     @+1536          % up to 64 canonical BDD nodes

        LOC     #100
Main    % Initialize sink nodes 0 (FALSE) and 1 (TRUE) with VAR = 5
        LDA     $0,Nodes
        SET     $1,5
        SET     $2,0
        STO     $1,$0,0         % Node 0: VAR=5, LO=0, HI=0
        STO     $2,$0,8
        STO     $2,$0,16
        STO     $1,$0,24        % Node 1: VAR=5, LO=1, HI=1
        SET     $2,1
        STO     $2,$0,32
        STO     $2,$0,40

        % Build basic variable BDDs: X1..X4 = MakeNode(v, 0, 1)
        SET     $2,1
        SET     $3,0
        SET     $4,1
        PUSHJ   $1,MakeNode     % $1 = x1
        SET     $3,2
        SET     $4,0
        SET     $5,1
        PUSHJ   $2,MakeNode     % $2 = x2
        SET     $4,3
        SET     $5,0
        SET     $6,1
        PUSHJ   $3,MakeNode     % $3 = x3
        SET     $5,4
        SET     $6,0
        SET     $7,1
        PUSHJ   $4,MakeNode     % $4 = x4

        % Build f = (x1 & x2) | x3
        SET     $6,0            % AND
        SET     $7,$1
        SET     $8,$2
        PUSHJ   $5,ApplyOp      % $5 = x1 & x2
        SET     $7,1            % OR
        SET     $8,$5
        SET     $9,$3
        PUSHJ   $6,ApplyOp      % $6 = f = (x1 & x2) | x3

        % Build g = (x2 & x4) | x1
        SET     $8,0            % AND
        SET     $9,$2
        SET     $10,$4
        PUSHJ   $7,ApplyOp      % $7 = x2 & x4
        SET     $9,1            % OR
        SET     $10,$7
        SET     $11,$1
        PUSHJ   $8,ApplyOp      % $8 = g = (x2 & x4) | x1

        % Synthesize h1 = f & g, h2 = f | g
        SET     $10,0
        SET     $11,$6
        SET     $12,$8
        PUSHJ   $9,ApplyOp      % $9 = h1 = f & g

        SET     $11,1
        SET     $12,$6
        SET     $13,$8
        PUSHJ   $10,ApplyOp     % $10 = h2 = f | g

        % Verify ALL 16 truth-table assignments for both h1 and h2, counting #SAT!
        SET     $11,0           % sat1
        SET     $12,0           % sat2
        SET     $13,1           % tt_match = 1
        SET     $14,0           % assign = 0..15 (bit0=x1, bit1=x2, bit2=x3, bit3=x4)
VerLp   AND     $15,$14,1       % x1
        SRU     $16,$14,1
        AND     $16,$16,1       % x2
        SRU     $17,$14,2
        AND     $17,$17,1       % x3
        SRU     $18,$14,3
        AND     $18,$18,1       % x4
        AND     $19,$15,$16
        OR      $19,$19,$17     % f_true
        AND     $20,$16,$18
        OR      $20,$20,$15     % g_true
        AND     $21,$19,$20     % exp1 = f & g
        OR      $22,$19,$20     % exp2 = f | g

        SET     $24,$9
        SET     $25,$14
        PUSHJ   $23,EvalBdd     % bdd1
        CMP     $255,$23,$21
        BZ      $255,1F
        SET     $13,0
1H      ADD     $11,$11,$23

        SET     $24,$10
        SET     $25,$14
        PUSHJ   $23,EvalBdd     % bdd2
        CMP     $255,$23,$22
        BZ      $255,2F
        SET     $13,0
2H      ADD     $12,$12,$23

        ADD     $14,$14,1
        CMP     $255,$14,16
        BN      $255,VerLp

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $16,$11
        PUSHJ   $15,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $16,$12
        PUSHJ   $15,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        LDO     $16,NextId
        PUSHJ   $15,PrintUInt
        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        SET     $16,$13
        PUSHJ   $15,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% MakeNode($0 = var, $1 = lo, $2 = hi) -> $0 = canonical ROBDD node id
MakeNode CMP    $255,$1,$2
        BNZ     $255,1F
        SET     $0,$1           % reduction rule: lo == hi -> return lo!
        POP     1,0
1H      % Unique table search in Nodes[2..NextId-1]
        LDA     $3,Nodes
        LDO     $4,NextId
        SET     $5,2
2H      CMP     $255,$5,$4
        BNN     $255,AllocN
        MUL     $6,$5,24
        LDO     $7,$3,$6
        CMP     $255,$7,$0
        BNZ     $255,3F
        ADD     $255,$6,8
        LDO     $7,$3,$255
        CMP     $255,$7,$1
        BNZ     $255,3F
        ADD     $255,$6,16
        LDO     $7,$3,$255
        CMP     $255,$7,$2
        BNZ     $255,3F
        SET     $0,$5           % shared canonical node hit!
        POP     1,0
3H      ADD     $5,$5,1
        JMP     2B
AllocN  MUL     $6,$4,24
        STO     $0,$3,$6
        ADD     $255,$6,8
        STO     $1,$3,$255
        ADD     $255,$6,16
        STO     $2,$3,$255
        ADD     $5,$4,1
        STO     $5,NextId
        SET     $0,$4
        POP     1,0

% ApplyOp($0 = op(0=AND,1=OR), $1 = u, $2 = v) -> $0 = synthesized ROBDD root
ApplyOp % Base cases: both sinks (u <= 1 && v <= 1)
        CMP     $255,$1,1
        BP      $255,ANotSink
        CMP     $255,$2,1
        BP      $255,ANotSink
        BNZ     $0,OpOr
        AND     $0,$1,$2
        POP     1,0
OpOr    OR      $0,$1,$2
        POP     1,0

ANotSink GET    $3,rJ
        LDA     $4,Nodes
        MUL     $5,$1,24
        LDO     $6,$4,$5        % var(u)
        MUL     $7,$2,24
        LDO     $8,$4,$7        % var(v)
        % topVar = min(var(u), var(v))
        SET     $9,$6
        CMP     $255,$8,$9
        BNN     $255,1F
        SET     $9,$8
1H      % Cofactors uLo, uHi (if var(u)==topVar take children else stay at u)
        SET     $10,$1
        SET     $11,$1
        CMP     $255,$6,$9
        BNZ     $255,2F
        ADD     $255,$5,8
        LDO     $10,$4,$255     % u.LO
        ADD     $255,$5,16
        LDO     $11,$4,$255     % u.HI
2H      SET     $12,$2
        SET     $13,$2
        CMP     $255,$8,$9
        BNZ     $255,3F
        ADD     $255,$7,8
        LDO     $12,$4,$255     % v.LO
        ADD     $255,$7,16
        LDO     $13,$4,$255     % v.HI
3H      % Recurse: lo = ApplyOp(op, uLo, vLo); hi = ApplyOp(op, uHi, vHi)
        SET     $15,$0
        SET     $16,$10
        SET     $17,$12
        PUSHJ   $14,ApplyOp     % $14 = lo
        SET     $16,$0
        SET     $17,$11
        SET     $18,$13
        PUSHJ   $15,ApplyOp     % $15 = hi
        SET     $17,$9
        SET     $18,$14
        SET     $19,$15
        PUSHJ   $16,MakeNode
        SET     $0,$16
        PUT     rJ,$3
        POP     1,0

% EvalBdd($0 = root, $1 = bitAssign) -> $0 in {0, 1}
EvalBdd LDA     $2,Nodes
1H      CMP     $255,$0,1
        BNP     $255,2F
        MUL     $3,$0,24
        LDO     $4,$2,$3        % var in 1..4
        SUB     $4,$4,1
        SRU     $5,$1,$4
        AND     $5,$5,1
        BNZ     $5,GoH
        ADD     $3,$3,8
        LDO     $0,$2,$3
        JMP     1B
GoH     ADD     $3,$3,16
        LDO     $0,$2,$3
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
