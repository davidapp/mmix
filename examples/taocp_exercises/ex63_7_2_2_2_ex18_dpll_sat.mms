% TAOCP Vol. 4B, Section 7.2.2.2 Algorithm A/D / Exercise 18 [30]
% DPLL 3-SAT Solver with Unit Propagation & Conflict Backtracking!
% Clause representation: 3 signed literals (l1, l2, l3) in {-n..-1, +1..+n}, 0 = unused slot.
%   Formula 1 (SAT, 5 vars, 7 clauses): forced chain + XOR constraints -> verifies 7/7 clauses satisfied!
%   Formula 2 (UNSAT, 3 vars, 8 clauses = all 8 3-CNF polarity combinations of x1,x2,x3) -> proves UNSAT (0)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2.2-18 [30] DPLL 3-SAT: F1_sat=",0
Mid1    BYTE    " (clauses=",0
Mid2    BYTE    "/7, model=",0
Mid3    BYTE    ") | F2_unsat=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% Formula 1: 5 vars, 7 clauses (24 bytes each = 3 octas)
F1      OCTA    1,2,3           % (x1 v x2 v x3)
        OCTA    -1,2,4          % (~x1 v x2 v x4)
        OCTA    -2,-3,5         % (~x2 v ~x3 v x5)
        OCTA    -4,-5,1         % (~x4 v ~x5 v x1)
        OCTA    -1,-2,3         % (~x1 v ~x2 v x3)
        OCTA    3,-5,-4         % (x3 v ~x5 v ~x4)
        OCTA    1,-3,4          % (x1 v ~x3 v x4)
NF1     IS      7
        GREG    @
% Formula 2: all 8 polarity combinations of (x1, x2, x3) -> provably UNSAT!
F2      OCTA    1,2,3
        OCTA    1,2,-3
        OCTA    1,-2,3
        OCTA    1,-2,-3
        OCTA    -1,2,3
        OCTA    -1,2,-3
        OCTA    -1,-2,3
        OCTA    -1,-2,-3
NF2     IS      8
        GREG    @
CurF    OCTA    0
CurNC   OCTA    0
CurNV   OCTA    0
% Val[1..5]: 0 = unassigned, 1 = True, -1 = False
Val     OCTA    0,0,0,0,0,0
Saved1  OCTA    0,0,0,0,0,0
Trail   LOC     @+80            % assignment undo stack (var indices)
TrailSp OCTA    0

        LOC     #100
Main    % 1) Solve Formula 1 (SAT)
        LDA     $1,F1
        SET     $2,NF1
        SET     $3,5
        PUSHJ   $0,SolveDPLL    % $0 = 1 (SAT)
        % Save model and count satisfied clauses
        LDA     $1,Val
        LDA     $2,Saved1
        SET     $3,1
1H      SL      $4,$3,3
        LDO     $5,$1,$4
        STO     $5,$2,$4
        ADD     $3,$3,1
        CMP     $255,$3,5
        BNP     $255,1B

        % Independently count satisfied clauses in F1
        LDA     $1,F1
        SET     $3,0            % satCnt
        SET     $4,0            % c = 0..6
2H      MUL     $5,$4,24
        SET     $6,0            % sat = 0
        SET     $7,0            % k = 0..2
3H      SL      $8,$7,3
        ADD     $8,$5,$8
        LDO     $9,$1,$8        % lit
        BZ      $9,4F
        SET     $10,$9
        SET     $11,1           % want = +1
        BNN     $10,5F
        NEG     $10,0,$10       % var = -lit
        NEG     $11,0,1         % want = -1
5H      SL      $10,$10,3
        LDO     $12,$2,$10      % Saved1[var]
        CMP     $255,$12,$11
        BNZ     $255,4F
        SET     $6,1
4H      ADD     $7,$7,1
        CMP     $255,$7,3
        BN      $255,3B
        ADD     $3,$3,$6
        ADD     $4,$4,1
        CMP     $255,$4,NF1
        BN      $255,2B
        SET     $1,$3           % $1 = satCnt (7)

        % 2) Solve Formula 2 (UNSAT)
        LDA     $3,F2
        SET     $4,NF2
        SET     $5,3
        PUSHJ   $2,SolveDPLL    % $2 = 0 (UNSAT)

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $4,$0
        PUSHJ   $3,PrintUInt
        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        SET     $4,$1
        PUSHJ   $3,PrintUInt
        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        LDA     $3,Saved1
        SET     $4,1
6H      SL      $5,$4,3
        LDO     $6,$3,$5        % +1 or -1
        SET     $7,0
        BNP     $6,7F
        SET     $7,1
7H      PUSHJ   $6,PrintUInt
        ADD     $4,$4,1
        CMP     $255,$4,5
        BNP     $255,6B
        LDA     $255,Mid3
        TRAP    0,Fputs,StdOut
        SET     $4,$2
        PUSHJ   $3,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% SolveDPLL($0 = formulaPtr, $1 = nClauses, $2 = nVars) -> $0 = 1(SAT) / 0(UNSAT)
SolveDPLL GET   $3,rJ
        STO     $0,CurF
        STO     $1,CurNC
        STO     $2,CurNV
        SET     $4,0
        STO     $4,TrailSp
        LDA     $5,Val
        SET     $6,0
1H      SL      $7,$6,3
        STO     $4,$5,$7
        ADD     $6,$6,1
        CMP     $255,$6,6
        BN      $255,1B
        PUSHJ   $4,DPLL
        SET     $0,$4
        PUT     rJ,$3
        POP     1,0

% DPLL() -> $0 = 1 if satisfiable else 0 (with unit propagation + trail undo!)
DPLL    GET     $0,rJ
        LDO     $1,TrailSp      % savedSp for backtracking
        LDA     $2,Val
        LDO     $3,CurF
        LDO     $4,CurNC
        LDO     $5,CurNV

        % Unit Propagation Loop
UnitLp  SET     $6,0            % propagated = 0
        SET     $7,0            % ci = 0..CurNC-1
ClLoop  CMP     $255,$7,$4
        BNN     $255,EndUnit
        MUL     $8,$7,24
        SET     $9,0            % sat = 0
        SET     $10,0           % undefCnt = 0
        SET     $11,0           % lastUndefLit = 0
        SET     $12,0           % k = 0..2
LitLp   SL      $13,$12,3
        ADD     $13,$8,$13
        LDO     $14,$3,$13      % lit
        BZ      $14,NextLit
        SET     $15,$14         % var
        SET     $16,1           % sign
        BNN     $15,PosL
        NEG     $15,0,$15
        NEG     $16,0,1
PosL    SL      $17,$15,3
        LDO     $18,$2,$17      % Val[var]
        BNZ     $18,AssL
        ADD     $10,$10,1
        SET     $11,$14
        JMP     NextLit
AssL    CMP     $255,$18,$16
        BNZ     $255,NextLit
        SET     $9,1            % clause satisfied!
        JMP     ClDone
NextLit ADD     $12,$12,1
        CMP     $255,$12,3
        BN      $255,LitLp

ClDone  BNZ     $9,NextCl       % satisfied -> skip
        BZ      $10,Conflict    % 0 unassigned & unsatisfied -> CONFLICT!
        CMP     $255,$10,1
        BNZ     $255,NextCl     % >1 unassigned -> wait
        % Unit clause! Force lastUndefLit ($11) to True!
        SET     $15,$11
        SET     $16,1
        BNN     $15,Upos
        NEG     $15,0,$15
        NEG     $16,0,1
Upos    SL      $17,$15,3
        STO     $16,$2,$17      % Val[var] = sign
        LDA     $18,Trail
        LDO     $19,TrailSp
        SL      $20,$19,3
        STO     $15,$18,$20
        ADD     $19,$19,1
        STO     $19,TrailSp
        SET     $6,1            % propagated = 1
NextCl  ADD     $7,$7,1
        JMP     ClLoop

EndUnit BNZ     $6,UnitLp       % repeat unit propagation until fixpoint

        % Pick first unassigned variable v in 1..CurNV
        SET     $7,1
PickV   CMP     $255,$7,$5
        BP      $255,AllSat     % all variables assigned with 0 conflicts -> SAT!
        SL      $8,$7,3
        LDO     $9,$2,$8
        BZ      $9,BranchV
        ADD     $7,$7,1
        JMP     PickV

BranchV % Branch 1: try Val[v] = +1 (True)
        LDO     $10,TrailSp     % midSp
        SET     $11,1
        STO     $11,$2,$8
        LDA     $12,Trail
        SL      $13,$10,3
        STO     $7,$12,$13
        ADD     $13,$10,1
        STO     $13,TrailSp
        PUSHJ   $11,DPLL
        BNZ     $11,AllSat

        % Undo back to midSp ($10)
        LDO     $13,TrailSp
Undo1   CMP     $255,$13,$10
        BNP     $255,Branch2
        SUB     $13,$13,1
        SL      $14,$13,3
        LDO     $15,$12,$14
        SL      $15,$15,3
        SET     $16,0
        STO     $16,$2,$15
        JMP     Undo1

Branch2 STO     $10,TrailSp
        NEG     $11,0,1         % try Val[v] = -1 (False)
        STO     $11,$2,$8
        SL      $13,$10,3
        STO     $7,$12,$13
        ADD     $13,$10,1
        STO     $13,TrailSp
        PUSHJ   $11,DPLL
        BNZ     $11,AllSat

Conflict % Undo all trail assignments back to savedSp ($1) and return 0
        LDA     $12,Trail
        LDO     $13,TrailSp
UndoAll CMP     $255,$13,$1
        BNP     $255,Ret0
        SUB     $13,$13,1
        SL      $14,$13,3
        LDO     $15,$12,$14
        SL      $15,$15,3
        SET     $16,0
        STO     $16,$2,$15
        JMP     UndoAll
Ret0    STO     $1,TrailSp
        PUT     rJ,$0
        SET     $0,0
        POP     1,0

AllSat  SET     $11,1
        PUT     rJ,$0
        SET     $0,$11
        POP     1,0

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
