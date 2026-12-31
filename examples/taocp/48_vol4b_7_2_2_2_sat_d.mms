% TAOCP Vol. 4B, Section 7.2.2.2 - Backtracking 3-SAT Solver on Rivest Formula R
% Tests Knuth's iconic 4-variable 3-SAT benchmark formula R (TAOCP 7.2.2.2 eq. 6):
%   R' (first 7 clauses): (1,2,~3)(2,3,~4)(3,4,1)(4,~1,2)(~1,~2,3)(~2,~3,4)(~3,~4,~1)
%     -> SAT: 2 solutions (first: x1..x4 = 0101)
%   R  (all 8 clauses, adding (~4,1,~2)):
%     -> UNSAT: 0 solutions!

        LOC     Data_Segment
        GREG    @
% Each clause = 3 signed literals (+v means x_v=1, -v means x_v=0), v in 1..4
Clauses OCTA    1,2,-3
        OCTA    2,3,-4
        OCTA    3,4,1
        OCTA    4,-1,2
        OCTA    -1,-2,3
        OCTA    -2,-3,4
        OCTA    -3,-4,-1
        OCTA    -4,1,-2         % 8th clause makes Rivest R UNSAT!
        GREG    @
Assign  OCTA    0,-1,-1,-1,-1   % Assign[1..4]: -1=unassigned, 0=false, 1=true
FirstS  BYTE    "----",0
S1      BYTE    "7.2.2.2 Rivest R'(7 clauses): sols=",0
S1b     BYTE    ", first=",0
S2      BYTE    "7.2.2.2 Rivest R (8 clauses): sols=",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    % 1) Solve 7-clause R' -> 2 solutions, first = 0101
        SET     $1,1            % var = 1
        SET     $2,7            % numClauses = 7
        SET     $3,1            % saveFirst = 1
        PUSHJ   $0,SolveSat
        LDA     $255,S1; TRAP 0,Fputs,StdOut
        SET     $2,$0; PUSHJ $1,PrintUInt
        LDA     $255,S1b; TRAP 0,Fputs,StdOut
        LDA     $255,FirstS; TRAP 0,Fputs,StdOut
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        % 2) Solve full 8-clause R -> 0 solutions (UNSAT!)
        SET     $1,1
        SET     $2,8
        SET     $3,0
        PUSHJ   $0,SolveSat
        LDA     $255,S2; TRAP 0,Fputs,StdOut
        SET     $2,$0; PUSHJ $1,PrintUInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% CheckClauses($0 = numClauses) -> 1 if no clause is falsified, 0 if conflict!
CheckClauses LDA $1,Clauses
        LDA     $2,Assign
        SET     $3,0            % ci = 0..numClauses-1
CLp     CMP     $255,$3,$0
        BNN     $255,COk
        SET     $4,0            % openOrTrue = 0
        SET     $5,0            % li = 0..2
LLp     SLU     $6,$5,3
        LDO     $7,$1,$6        % lit (+v or -v)
        PBNN    $7,PosLit
        NEG     $8,0,$7         % var = -lit
        SLU     $8,$8,3
        LDO     $9,$2,$8        % val in {-1, 0, 1}
        CMP     $255,$9,1       % falsified iff val == 1
        BZ      $255,LNxt
        SET     $4,1; JMP CNext % unassigned (-1) or false (0) keeps clause alive!
PosLit  SLU     $8,$7,3
        LDO     $9,$2,$8
        BZ      $9,LNxt         % falsified iff val == 0
        SET     $4,1; JMP CNext % unassigned (-1) or true (1) keeps clause alive!
LNxt    ADDU    $5,$5,1
        CMP     $255,$5,3
        PBN     $255,LLp
        BZ      $4,CFail        % all 3 literals falsified -> conflict!
CNext   ADDU    $1,$1,24        % next 3-literal clause
        ADDU    $3,$3,1
        JMP     CLp
COk     SET     $0,1; POP 1,0
CFail   SET     $0,0; POP 1,0

% --- SolveSat($0=var 1..5, $1=numClauses, $2=saveFirst) -> count in $0 ---
SolveSat GET    $3,rJ
        CMP     $255,$0,5       % all 4 variables assigned?
        BN      $255,SBranch
        BZ      $2,SLeaf1
        LDA     $4,FirstS
        LDBU    $5,$4,0
        CMP     $255,$5,'-'     % record only the very first solution
        BNZ     $255,SLeaf1
        LDA     $6,Assign
        LDO     $5,$6,8;  ADDU $5,$5,'0'; STBU $5,$4,0
        LDO     $5,$6,16; ADDU $5,$5,'0'; STBU $5,$4,1
        LDO     $5,$6,24; ADDU $5,$5,'0'; STBU $5,$4,2
        LDO     $5,$6,32; ADDU $5,$5,'0'; STBU $5,$4,3
SLeaf1  SET     $0,1
        PUT     rJ,$3
        POP     1,0

SBranch SET     $4,0            % total = 0
        LDA     $5,Assign
        SLU     $6,$0,3         % offset for Assign[var]
        SET     $7,0            % try val = 0, then val = 1
TryVal  STO     $7,$5,$6
        SET     $9,$1; PUSHJ $8,CheckClauses
        BZ      $8,SkipVal      % conflict -> prune immediately (DPLL backtracking!)
        ADDU    $9,$0,1; SET $10,$1; SET $11,$2
        PUSHJ   $8,SolveSat
        ADDU    $4,$4,$8
SkipVal ADDU    $7,$7,1
        CMP     $255,$7,2
        PBN     $255,TryVal

        NEG     $255,0,1
        STO     $255,$5,$6      % unassign Assign[var] <- -1
        SET     $0,$4
        PUT     rJ,$3
        POP     1,0

PrintUInt PUT   rD,0
        LDA     $1,NumBuf+30
        SET     $2,0; STBU $2,$1,1
1H      DIVU    $0,$0,10
        GET     $3,rR; ADDU $3,$3,'0'
        STBU    $3,$1,0; SUBU $1,$1,1
        PBNZ    $0,1B
        ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
