% TAOCP Vol. 4B, Section 7.2.2.2 Algorithm W (WalkSAT) / Exercise 32 [28]
% Knuth's WalkSAT Stochastic Local Search 3-SAT Solver (Algorithm W — TAOCP Vol. 4B §7.2.2.2!):
%   10-variable, 20-clause 3-SAT benchmark instance (starting from all-FALSE assignment!).
%   At each flip step:
%     1) Collect all currently UNSATISFIED clauses; if 0 -> SOLVED!
%     2) Pick a random unsatisfied clause C using MMIX LCG.
%     3) For each of the 3 variables v in C, compute break(v) = # currently satisfied clauses that
%        become falsified if v is flipped!
%     4) If minBreak == 0 (free move!) -> ALWAYS flip that zero-break variable!
%        Else with noise prob p = 3/8 -> flip a random variable in C; with 5/8 -> flip minBreak var!
%   Rapidly converges to a satisfying model, audits 20/20 clauses TRUE, and reports exact flip count!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2.2-32 [28] WalkSAT (Alg W, 10v/20c): sat=",0
M1      BYTE    " (verified=",0
M2      BYTE    "/20, flips=",0
End     BYTE    ")",10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NV      IS      10
NC      IS      20
% 20 3-SAT clauses over vars 1..10 (signed literals; plant solution e.g. 1011010110, multiple solutions!)
% 24 bytes per clause -> split into 2 blocks with GREG @
Clauses OCTA    1,2,3,    -1,3,4,   2,-3,5,   -2,4,6,   3,-5,7
        OCTA    -4,6,8,   5,-6,9,   -5,7,10,  6,-8,1,   -7,8,2
        GREG    @
Cl2     OCTA    8,-9,3,   -8,10,4,  9,-10,5,  -9,1,6,   10,-1,7
        OCTA    -10,2,8,  1,-4,9,   -2,5,-7,  3,-6,10,  -1,-3,8
        GREG    @
LcgA    OCTA    #5851F42D4C957F2D
LcgC    OCTA    #14057B7EF767814F
Seed    OCTA    135792468
Unsat   LOC     @+168           % list of unsatisfied clause indices
Assign  OCTA    0               % 10-bit assignment mask (bit (v-1) = truth value of x_v!)
Flips   OCTA    0

        LOC     #100
Main    SET     $0,0            % start from all-FALSE assignment (0x000)
        STO     $0,Assign
        STO     $0,Flips

WalkLp  % 1) Scan all 20 clauses -> collect unsatisfied clause indices into Unsat[]
        LDO     $0,Assign
        LDA     $1,Unsat
        SET     $2,0            % nUnsat = 0
        SET     $3,0            % c = 0..19
1H      SET     $5,$3
        SET     $6,$0
        PUSHJ   $4,IsSat        % $4 = 1 if clause c satisfied else 0
        BNZ     $4,2F
        SL      $5,$2,3
        STO     $3,$1,$5
        ADD     $2,$2,1
2H      ADD     $3,$3,1
        CMP     $255,$3,NC
        BN      $255,1B

        BZ      $2,Solved       % 0 unsatisfied clauses -> SAT!

        % 2) Pick random unsatisfied clause c = Unsat[rand % nUnsat]
        PUSHJ   $3,NextRand
        SRU     $3,$3,32
        DIVU    $4,$3,$2
        GET     $4,rR
        SL      $4,$4,3
        LDO     $5,$1,$4        % chosen clause c

        % 3) Compute break count for each of the 3 variables in clause c!
        LDA     $6,Clauses
        MUL     $7,$5,24
        SET     $8,999          % bestBrk
        SET     $9,1            % bestVar
        SET     $10,0           % k = 0..2
BrkLp   SL      $11,$10,3
        ADD     $11,$7,$11
        LDO     $12,$6,$11      % lit
        BNN     $12,3F
        NEG     $12,0,$12       % var v in 1..10
3H      % Flip bit (v-1) in Assign ($0) -> candAssign ($13)
        SUB     $14,$12,1
        SET     $15,1
        SLU     $15,$15,$14
        XOR     $13,$0,$15      % candAssign
        % Count how many currently SAT clauses become UNSAT under candAssign!
        SET     $16,0           % brk = 0
        SET     $17,0           % j = 0..19
4H      SET     $19,$17
        SET     $20,$0
        PUSHJ   $18,IsSat
        BZ      $18,5F          % wasn't satisfied before
        SET     $19,$17
        SET     $20,$13
        PUSHJ   $18,IsSat
        BNZ     $18,5F          % still satisfied
        ADD     $16,$16,1       % broken!
5H      ADD     $17,$17,1
        CMP     $255,$17,NC
        BN      $255,4B

        CMP     $255,$16,$8
        BNN     $255,6F
        SET     $8,$16
        SET     $9,$12
6H      ADD     $10,$10,1
        CMP     $255,$10,3
        BN      $255,BrkLp

        % 4) WalkSAT decision: if bestBrk == 0 -> take free move; else with p=3/8 pick random literal in C!
        BZ      $8,DoFlip
        PUSHJ   $10,NextRand
        SRU     $10,$10,32
        AND     $11,$10,7       % 0..7
        CMP     $255,$11,3
        BNN     $255,DoFlip     % greedy min-break (5/8)
        % Noise move (3/8): pick random k in 0..2
        SRU     $10,$10,3
        DIVU    $11,$10,3
        GET     $11,rR
        SL      $11,$11,3
        ADD     $11,$7,$11
        LDO     $9,$6,$11
        BNN     $9,DoFlip
        NEG     $9,0,$9

DoFlip  % Flip var $9 in Assign!
        SUB     $10,$9,1
        SET     $11,1
        SLU     $11,$11,$10
        XOR     $0,$0,$11
        STO     $0,Assign
        LDO     $12,Flips
        ADD     $12,$12,1
        STO     $12,Flips
        JMP     WalkLp

Solved  % Independently audit all 20 clauses under final Assign!
        LDO     $0,Assign
        SET     $1,0            % verCnt
        SET     $2,0
7H      SET     $4,$2
        SET     $5,$0
        PUSHJ   $3,IsSat
        ADD     $1,$1,$3
        ADD     $2,$2,1
        CMP     $255,$2,NC
        BN      $255,7B

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $4,1
        PUSHJ   $3,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $4,$1
        PUSHJ   $3,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        LDO     $4,Flips
        PUSHJ   $3,PrintUInt
        LDA     $255,End
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% IsSat($0 = clauseIdx, $1 = assignMask) -> $0 = 1 if satisfied else 0
IsSat   LDA     $2,Clauses
        MUL     $3,$0,24
        SET     $4,0
1H      SL      $5,$4,3
        ADD     $5,$3,$5
        LDO     $6,$2,$5        % signed lit
        SET     $7,1            % want = 1
        BNN     $6,2F
        NEG     $6,0,$6
        SET     $7,0            % want = 0
2H      SUB     $6,$6,1
        SRU     $8,$1,$6
        AND     $8,$8,1
        CMP     $255,$8,$7
        BNZ     $255,3F
        SET     $0,1
        POP     1,0
3H      ADD     $4,$4,1
        CMP     $255,$4,3
        BN      $255,1B
        SET     $0,0
        POP     1,0

NextRand LDO    $0,Seed
        LDO     $1,LcgA
        LDO     $2,LcgC
        MULU    $0,$0,$1
        ADDU    $0,$0,$2
        STO     $0,Seed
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
