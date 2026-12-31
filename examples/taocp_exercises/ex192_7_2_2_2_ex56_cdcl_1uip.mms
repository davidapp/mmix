% TAOCP Vol. 4B, Section 7.2.2.2 Algorithm C (1-UIP Conflict-Driven Clause Learning CDCL!) / Exercise 56 [40]
% Full 1-UIP Resolution Conflict Analysis + Non-Chronological Backjumping + VSIDS Activity CDCL Solver!
%   Core industrial SAT architecture (TAOCP Vol. 4B §7.2.2.2 Algorithm C):
%     - Maintains full Implication Graph: Val[v], Level[v], Reason[v] (antecedent clause ID or -1 for decision!)
%     - Unit Propagation records antecedent clause Reason[v] = c for every implied literal!
%     - On conflict at CurLvl > 0:
%         1) TRUE 1-UIP RESOLUTION: marks literals of conflict clause; walks Trail BACKWARD resolving out
%            each current-level implied literal against its Reason[v] clause until ONLY ONE literal remains
%            at CurLvl (the First Unique Implication Point, 1-UIP!)!
%         2) Bumps VSIDS activity score for every variable participating in the conflict resolution!
%         3) Computes exact asserting backjump level = max level among non-UIP learned literals (0 if unit!)
%         4) Appends the FULL untruncated asserting 1-UIP clause dynamically to ClDB & backjumps!
%   Benchmarks BOTH:
%     - Instance 1: Pigeonhole Principle PHP(4,3) (12 vars, 22 clauses: 4 pigeons into 3 holes!) -> UNSAT!
%     - Instance 2: 8-var 14-clause 3-SAT instance -> SAT (audits 14/14 clauses satisfied!)

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2.2-56 [40] Full 1-UIP CDCL (Alg C): PHP(4,3)_sat=",0
M1      BYTE    " (1uip_learned=",0
M2      BYTE    ", backjumps=",0
M3      BYTE    ") | SAT8=",0
M4      BYTE    " (14/14)",10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% Compact input clause tables: 4 octas (32 bytes) per initial clause { LEN, L0, L1, L2 }
% Instance 1: PHP(4,3) — 4 pigeons (p=0..3) in 3 holes (h=0..2), var = p*3 + h + 1 (1..12):
PhpInit OCTA    3,  1,  2,  3           % p0 in h0|h1|h2
        OCTA    3,  4,  5,  6           % p1 in h0|h1|h2
        OCTA    3,  7,  8,  9           % p2 in h0|h1|h2
        OCTA    3, 10, 11, 12           % p3 in h0|h1|h2
        OCTA    2, -1, -4,  0           % hole 0 pairs
        OCTA    2, -1, -7,  0
        OCTA    2, -1,-10,  0
        GREG    @
Php2    OCTA    2, -4, -7,  0
        OCTA    2, -4,-10,  0
        OCTA    2, -7,-10,  0
        OCTA    2, -2, -5,  0           % hole 1 pairs
        OCTA    2, -2, -8,  0
        OCTA    2, -2,-11,  0
        OCTA    2, -5, -8,  0
        GREG    @
Php3    OCTA    2, -5,-11,  0
        OCTA    2, -8,-11,  0
        OCTA    2, -3, -6,  0           % hole 2 pairs
        OCTA    2, -3, -9,  0
        OCTA    2, -3,-12,  0
        OCTA    2, -6, -9,  0
        OCTA    2, -6,-12,  0
        OCTA    2, -9,-12,  0
        GREG    @
% Instance 2: 8-var 14-clause 3-SAT (SAT)
Sat8Init OCTA   3,  1,  2,  3
        OCTA    3, -1, -2,  4
        OCTA    3, -1, -3, -4
        OCTA    3,  2, -4,  5
        OCTA    3, -2,  3, -5
        OCTA    3,  4,  5,  6
        OCTA    3, -4, -5, -6
        GREG    @
Sat8b   OCTA    3,  1,  6,  7
        OCTA    3, -6, -7,  8
        OCTA    3,  3, -7, -8
        OCTA    3, -3,  5,  8
        OCTA    3, -1, -6,  8
        OCTA    3,  2,  7, -8
        OCTA    3, -2, -5,  7
        GREG    @
% Dynamic Clause DB: 256 clauses * 128 bytes (shift 7!) = 32768B: { LEN(0), L1(8)..L15(120) } -> ZERO truncation!
ClDB    LOC     @+32768
        GREG    @
NV      OCTA    12
NCl     OCTA    22
Learned OCTA    0
BJump   OCTA    0
CurLvl  OCTA    0
TrailSp OCTA    0
Val     LOC     @+112           % Val[1..13]
        GREG    @
Level   LOC     @+112           % Level[1..13]
Reason  LOC     @+112           % Reason[1..13]: clause index >=0, or -1 for decision!
        GREG    @
Act     LOC     @+112           % VSIDS activity score Act[1..13]
Seen    LOC     @+112           % 1-UIP conflict analysis seen flags
        GREG    @
Trail   LOC     @+112           % assigned vars stack
LearnB  LOC     @+128           % learned 1-UIP clause literals (up to 15)

        LOC     #100
Main    % 1) Solve PHP(4,3) -> provably UNSAT via TRUE 1-UIP resolution & non-chronological backjumping!
        LDA     $1,PhpInit
        SET     $2,12           % NV = 12
        SET     $3,22           % NCl = 22
        PUSHJ   $0,RunCDCL      % $0 = 0 (UNSAT!)
        LDO     $1,Learned
        LDO     $2,BJump

        % 2) Solve 8-var 14-clause 3-SAT -> SAT!
        LDA     $4,Sat8Init
        SET     $5,8            % NV = 8
        SET     $6,14           % NCl = 14
        PUSHJ   $3,RunCDCL      % $3 = 1 (SAT!)

        % Audit all 14 clauses of Sat8Init satisfied under Val[1..8]!
        LDA     $4,Sat8Init
        SET     $5,0            % satCnt
        SET     $6,0
1H      SL      $7,$6,5         % 32 * c
        SET     $8,0            % ok
        SET     $9,1            % lit 1..3
2H      SL      $10,$9,3
        ADD     $10,$7,$10
        LDO     $12,$4,$10
        PUSHJ   $11,EvalLit
        CMP     $255,$11,1
        BNZ     $255,3F
        SET     $8,1
3H      ADD     $9,$9,1
        CMP     $255,$9,3
        BNP     $255,2B
        ADD     $5,$5,$8
        ADD     $6,$6,1
        CMP     $255,$6,14
        BN      $255,1B
        CMP     $255,$5,14
        ZSZ     $4,$255,1
        AND     $3,$3,$4

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $6,$0
        PUSHJ   $5,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $6,$1
        PUSHJ   $5,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $6,$2
        PUSHJ   $5,PrintUInt
        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        SET     $6,$3
        PUSHJ   $5,PrintUInt
        LDA     $255,M4
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% RunCDCL($0 = compactClausesPtr(32B/clause), $1 = numVars, $2 = numClauses) -> $0 = 1(SAT) or 0(UNSAT)
RunCDCL GET     $3,rJ
        STO     $1,NV
        STO     $2,NCl
        SET     $4,0
        STO     $4,Learned
        STO     $4,BJump
        STO     $4,CurLvl
        STO     $4,TrailSp

        % Unpack initial clauses (32B each -> 128B each in ClDB)
        LDA     $5,ClDB
        SET     $6,0            % c = 0..numClauses-1
1H      CMP     $255,$6,$2
        BNN     $255,ClrArr
        SL      $7,$6,5         % src off = c * 32
        SL      $8,$6,7         % dst off = c * 128
        SET     $9,0            % k = 0..3
2H      SL      $10,$9,3
        ADD     $11,$7,$10
        LDO     $12,$0,$11
        ADD     $13,$8,$10
        STO     $12,$5,$13
        ADD     $9,$9,1
        CMP     $255,$9,4
        BN      $255,2B
        ADD     $6,$6,1
        JMP     1B

ClrArr  LDA     $5,Val
        LDA     $6,Level
        LDA     $7,Reason
        LDA     $8,Act
        SET     $9,0
        NEG     $10,0,1
        SET     $11,0
3H      SL      $12,$11,3
        STO     $9,$5,$12
        STO     $9,$6,$12
        STO     $10,$7,$12      % Reason = -1
        STO     $9,$8,$12       % Act = 0
        ADD     $11,$11,1
        CMP     $255,$11,14
        BN      $255,3B

CDCL    % 1) Unit Propagation -> returns $4 = -1 (OK) or conflict clause index >= 0!
        PUSHJ   $4,UnitProp
        BN      $4,NoConf

        % Conflict in clause $4!
        LDO     $5,CurLvl
        BZ      $5,RetUnsat     % Level-0 conflict -> provably UNSAT!

        % 2) TRUE 1-UIP Conflict Analysis via Resolution!
        SET     $7,$4           % conflict clause idx
        PUSHJ   $6,Analyze1UIP  % $6 = asserting backjump level (0 <= bjLvl < CurLvl)
        LDO     $7,BJump
        ADD     $7,$7,1
        STO     $7,BJump

        % 3) Non-chronological backjump to level $6 (unwinding Trail down to Level[v] <= $6!)
        STO     $6,CurLvl
        LDA     $8,Trail
        LDA     $9,Val
        LDA     $10,Level
        LDA     $11,Reason
        LDO     $12,TrailSp
UnwLp   BZ      $12,UnwDn
        SUB     $13,$12,1
        SL      $14,$13,3
        LDO     $15,$8,$14      % var
        SL      $16,$15,3
        LDO     $17,$10,$16     % Level[var]
        CMP     $255,$17,$6
        BNP     $255,UnwDn
        SET     $18,0
        NEG     $19,0,1
        STO     $18,$9,$16      % Val[var] = 0
        STO     $18,$10,$16     % Level[var] = 0
        STO     $19,$11,$16     % Reason[var] = -1
        SET     $12,$13
        JMP     UnwLp
UnwDn   STO     $12,TrailSp
        JMP     CDCL

NoConf  % 4) VSIDS Decision: pick unassigned variable v in 1..NV with HIGHEST Act[v]!
        LDA     $5,Val
        LDA     $6,Act
        LDO     $7,NV
        SET     $8,0            % bestVar = 0
        NEG     $9,0,1          % bestAct = -1
        SET     $10,1
PickV   CMP     $255,$10,$7
        BP      $255,GotV
        SL      $11,$10,3
        LDO     $12,$5,$11
        BNZ     $12,NxtPV
        LDO     $13,$6,$11
        CMP     $255,$13,$9
        BNP     $255,NxtPV
        SET     $9,$13
        SET     $8,$10
NxtPV   ADD     $10,$10,1
        JMP     PickV

GotV    BZ      $8,RetSat
        LDO     $10,CurLvl
        ADD     $10,$10,1
        STO     $10,CurLvl
        SL      $11,$8,3
        SET     $12,1
        STO     $12,$5,$11      % Val[v] = +1
        LDA     $13,Level
        STO     $10,$13,$11     % Level[v] = CurLvl
        LDA     $13,Reason
        NEG     $12,0,1
        STO     $12,$13,$11     % Reason[v] = -1 (decision)
        LDA     $13,Trail
        LDO     $14,TrailSp
        SL      $15,$14,3
        STO     $8,$13,$15
        ADD     $14,$14,1
        STO     $14,TrailSp
        JMP     CDCL

RetSat  SET     $0,1
        PUT     rJ,$3
        POP     1,0
RetUnsat SET    $0,0
        PUT     rJ,$3
        POP     1,0

% EvalLit($0 = signed lit) -> $0 = +1(T), -1(F), 0(UNDEF)
EvalLit SET     $1,$0
        SET     $2,1
        BNN     $1,1F
        NEG     $1,0,$1
        NEG     $2,0,1
1H      LDA     $3,Val
        SL      $1,$1,3
        LDO     $4,$3,$1
        MUL     $0,$4,$2
        POP     1,0

% UnitProp() -> $0 = -1 if OK, or conflict clause index c >= 0!
UnitProp GET    $1,rJ
        LDA     $2,ClDB
        LDA     $3,Val
        LDA     $4,Level
        LDA     $5,Reason
        LDA     $6,Trail

UPLp    SET     $7,0            % changed = 0
        LDO     $8,NCl
        SET     $9,0            % c = 0..NCl-1
ClLp    CMP     $255,$9,$8
        BNN     $255,ChkChg
        SL      $10,$9,7        % c * 128
        LDO     $11,$2,$10      % len
        SET     $12,0           % sat = 0
        SET     $13,0           % nUndef = 0
        SET     $14,0           % lastUndefLit
        SET     $15,1           % k = 1..len
LitLp   CMP     $255,$15,$11
        BP      $255,EndC
        SL      $16,$15,3
        ADD     $16,$10,$16
        LDO     $16,$2,$16      % lit (preserved below PUSHJ $17 hole)
        SET     $18,$16
        PUSHJ   $17,EvalLit
        CMP     $255,$17,1
        BNZ     $255,1F
        SET     $12,1
        JMP     EndC
1H      BNZ     $17,2F          % FALSE
        ADD     $13,$13,1
        SET     $14,$16
2H      ADD     $15,$15,1
        JMP     LitLp

EndC    BNZ     $12,NxtC
        BNZ     $13,ChkUnit
        SET     $0,$9           % CONFLICT in clause $9!
        PUT     rJ,$1
        POP     1,0

ChkUnit CMP     $255,$13,1
        BNZ     $255,NxtC
        % UNIT PROPAGATE $14 with antecedent Reason[v] = $9!
        SET     $16,$14
        SET     $17,1
        BNN     $16,3F
        NEG     $16,0,$16
        NEG     $17,0,1
3H      SL      $18,$16,3
        STO     $17,$3,$18
        LDO     $19,CurLvl
        STO     $19,$4,$18
        STO     $9,$5,$18       % Reason[v] = c
        LDO     $20,TrailSp
        SL      $21,$20,3
        STO     $16,$6,$21
        ADD     $20,$20,1
        STO     $20,TrailSp
        SET     $7,1

NxtC    ADD     $9,$9,1
        JMP     ClLp

ChkChg  BNZ     $7,UPLp
        NEG     $0,0,1
        PUT     rJ,$1
        POP     1,0

% Analyze1UIP($0 = conflict clause idx) -> $0 = exact non-chronological backjump level (< CurLvl)!
Analyze1UIP LDA $1,Seen
        SET     $2,0
        SET     $3,0
1H      SL      $4,$3,3
        STO     $2,$1,$4
        ADD     $3,$3,1
        CMP     $255,$3,14
        BN      $255,1B

        LDA     $2,ClDB
        LDA     $3,Level
        LDA     $4,Reason
        LDA     $5,Act
        LDA     $6,LearnB
        LDO     $7,CurLvl

        SET     $8,0            % numCurLvl = 0
        SET     $9,1            % outLen = 1 (slot 0 = 1-UIP literal!)
        SET     $10,0           % bjLvl = 0
        LDO     $11,TrailSp
        SET     $12,$0          % curClause
        SET     $13,0           % skipVar

ResStep SL      $14,$12,7       % curClause * 128
        LDO     $15,$2,$14      % len
        SET     $16,1           % k = 1..len
AbsLp   CMP     $255,$16,$15
        BP      $255,PickPiv
        SL      $17,$16,3
        ADD     $17,$14,$17
        LDO     $18,$2,$17      % lit
        SET     $19,$18
        BNN     $19,2F
        NEG     $19,0,$19       % var v
2H      CMP     $255,$19,$13
        BZ      $255,NxtAbs
        SL      $20,$19,3
        LDO     $21,$1,$20      % Seen[v]
        BNZ     $21,NxtAbs
        SET     $22,1
        STO     $22,$1,$20      % Seen[v] = 1
        LDO     $22,$5,$20
        ADD     $22,$22,1
        STO     $22,$5,$20      % VSIDS Act[v]++

        LDO     $23,$3,$20      % Level[v]
        BZ      $23,NxtAbs
        CMP     $255,$23,$7
        BNZ     $255,LowLvl
        ADD     $8,$8,1         % numCurLvl++
        JMP     NxtAbs
LowLvl  SL      $24,$9,3
        STO     $18,$6,$24      % LearnB[outLen++] = lit (untruncated!)
        ADD     $9,$9,1
        CMP     $255,$23,$10
        BNP     $255,NxtAbs
        SET     $10,$23         % bjLvl = max(bjLvl, Level[v])
NxtAbs  ADD     $16,$16,1
        JMP     AbsLp

PickPiv LDA     $14,Trail
WalkB   SUB     $11,$11,1
        SL      $15,$11,3
        LDO     $16,$14,$15     % v = Trail[trailCursor]
        SL      $17,$16,3
        LDO     $18,$1,$17      % Seen[v]
        BZ      $18,WalkB

        SET     $19,0
        STO     $19,$1,$17
        SUB     $8,$8,1
        BZ      $8,Got1UIP      % 1-UIP found!

        LDO     $12,$4,$17      % curClause = Reason[v]
        BN      $12,Got1UIP
        SET     $13,$16
        JMP     ResStep

Got1UIP LDA     $14,Val
        LDO     $18,$14,$17     % Val[v]
        MUL     $18,$18,$16
        NEG     $18,0,$18       % asserting 1-UIP literal = -Val[v] * v
        STO     $18,$6,0

        % Append full learned 1-UIP clause to ClDB (up to 256 clauses!)
        LDO     $19,NCl
        SET     $25,256
        CMP     $255,$19,$25
        BNN     $255,RetBJ
        SL      $20,$19,7       % NCl * 128
        STO     $9,$2,$20       % LEN = outLen
        SET     $21,0
CpL     CMP     $255,$21,$9
        BNN     $255,CommitL
        SL      $22,$21,3
        LDO     $23,$6,$22
        ADD     $24,$22,8
        ADD     $24,$20,$24
        STO     $23,$2,$24
        ADD     $21,$21,1
        JMP     CpL
CommitL ADD     $19,$19,1
        STO     $19,NCl
        LDO     $21,Learned
        ADD     $21,$21,1
        STO     $21,Learned

RetBJ   SET     $0,$10
        POP     1,0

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
