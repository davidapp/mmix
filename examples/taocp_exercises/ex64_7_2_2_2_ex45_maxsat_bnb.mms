% TAOCP Vol. 4B, Section 7.2.2.2 Exercise 45 [35]
% Branch-and-Bound MAX-2-SAT Exact Optimizer with Upper-Bound Pruning:
%   Over-constrained 4-variable, 10-clause 2-SAT instance (includes all 4 clauses
%   over {x1,x2} so at most 3 of those 4 can be satisfied -> theoretical max <= 9/10!).
%   Prunes any partial branch whenever (totalClauses - falsifiedClauses) <= bestSat.
%   Finds exact optimum 9/10, records optimal assignment, and reports pruned subtrees!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2.2-45 [35] MAX-2-SAT B&B: max_sat=",0
Mid1    BYTE    "/10, assign=",0
Mid2    BYTE    ", pruned=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NV      IS      4
NC      IS      10
% 10 2-SAT clauses (16 bytes each = 2 signed literals in {-4..-1, +1..+4})
% Clauses 0..3 cover all 4 combinations of (x1, x2) -> UNSAT subsystem (max 3/4)
% Clauses 4..9 are all simultaneously satisfiable when x1=1, x2=1, x3=1, x4=0 (Wait: exact max = 9!)
Clauses OCTA    1,2,   1,-2,  -1,2,  -1,-2
        OCTA    1,3,   2,4,   -3,4,   3,-4
        OCTA    1,-4,  2,-3
        GREG    @
Assign  OCTA    0,0,0,0,0       % Assign[1..4]: 0=undef, +1=T, -1=F
BestA   OCTA    0,0,0,0,0
BestSat OCTA    0
Pruned  OCTA    0

        LOC     #100
Main    SET     $0,0
        STO     $0,BestSat
        STO     $0,Pruned
        SET     $1,1            % start branching at var 1
        PUSHJ   $0,BnB

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $1,BestSat
        PUSHJ   $0,PrintUInt
        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        LDA     $0,BestA
        SET     $1,1
1H      SL      $2,$1,3
        LDO     $3,$0,$2
        SET     $5,0
        BNP     $3,2F
        SET     $5,1
2H      PUSHJ   $4,PrintUInt
        ADD     $1,$1,1
        CMP     $255,$1,NV
        BNP     $255,1B

        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        LDO     $1,Pruned
        PUSHJ   $0,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% BnB($0 = var index 1..NV+1): exact Branch-and-Bound with falsified-clause upper bound
BnB     GET     $1,rJ
        LDA     $2,Clauses
        LDA     $3,Assign
        % Evaluate current partial assignment: count satCnt ($4) and falsifiedCnt ($5)
        SET     $4,0            % sat
        SET     $5,0            % falsified
        SET     $6,0            % i = 0..NC-1
EvalLp  SL      $7,$6,4
        LDO     $8,$2,$7        % l1
        ADD     $7,$7,8
        LDO     $9,$2,$7        % l2
        % Evaluate l1 -> e1 in {-1(F), 0(U), +1(T)}
        SET     $10,$8
        SET     $11,1
        BNN     $10,E1Pos
        NEG     $10,0,$10
        NEG     $11,0,1
E1Pos   SL      $10,$10,3
        LDO     $12,$3,$10      % Assign[var1]
        MUL     $12,$12,$11     % +1 if T, -1 if F, 0 if U
        % Evaluate l2 -> e2 in {-1, 0, +1}
        SET     $10,$9
        SET     $11,1
        BNN     $10,E2Pos
        NEG     $10,0,$10
        NEG     $11,0,1
E2Pos   SL      $10,$10,3
        LDO     $13,$3,$10
        MUL     $13,$13,$11
        % Clause is SAT if e1==1 || e2==1; FALSIFIED if e1==-1 && e2==-1
        BP      $12,IsSat
        BP      $13,IsSat
        BNN     $12,NextEv
        BNN     $13,NextEv
        ADD     $5,$5,1         % both literals False -> falsified!
        JMP     NextEv
IsSat   ADD     $4,$4,1
NextEv  ADD     $6,$6,1
        CMP     $255,$6,NC
        BN      $255,EvalLp

        % Upper bound = NC - falsifiedCnt; prune if upperBound <= BestSat!
        SET     $6,NC
        SUB     $6,$6,$5        % upperBound
        LDO     $7,BestSat
        CMP     $255,$6,$7
        BP      $255,NoPrune
        LDO     $8,Pruned
        ADD     $8,$8,1
        STO     $8,Pruned
        PUT     rJ,$1
        POP     0,0

NoPrune % If leaf ($0 > NV): update BestSat & BestA!
        CMP     $255,$0,NV
        BNP     $255,Branch
        CMP     $255,$4,$7
        BNP     $255,BnBRet
        STO     $4,BestSat
        LDA     $8,BestA
        SET     $9,1
3H      SL      $10,$9,3
        LDO     $11,$3,$10
        STO     $11,$8,$10
        ADD     $9,$9,1
        CMP     $255,$9,NV
        BNP     $255,3B
        JMP     BnBRet

Branch  % Try Assign[$0] = +1 then -1
        SL      $8,$0,3
        SET     $9,1
        STO     $9,$3,$8
        ADD     $11,$0,1
        PUSHJ   $10,BnB
        NEG     $9,0,1
        STO     $9,$3,$8
        ADD     $11,$0,1
        PUSHJ   $10,BnB
        SET     $9,0
        STO     $9,$3,$8        % unassign
BnBRet  PUT     rJ,$1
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
