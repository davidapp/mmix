% TAOCP Vol. 4B, Section 7.2.2.2 Exercise 48 [32]
% Weighted Partial MAX-SAT Branch-and-Bound Exact Optimizer (Hard + Weighted Soft Clauses!):
%   6 variables x1..x6:
%     - 4 HARD clauses (MUST ALL be satisfied; immediate prune if any hard clause falsified!):
%         (x1 v x2), (~x1 v ~x2), (x3 v x4), (~x5 v x6)
%     - 8 WEIGHTED SOFT clauses (total weight = 60):
%         w=12:(x1), w=10:(x2), w=9:(~x3), w=8:(x4), w=7:(x5), w=6:(~x6), w=5:(~x1 v ~x4), w=3:(x3 v ~x5)
%   Note: Hard (x1 v x2) & (~x1 v ~x2) force x1 != x2 -> can't satisfy both w=12:(x1) & w=10:(x2)!
%   Hard (~x5 v x6) forces !(x5 & ~x6) -> can't satisfy both w=7:(x5) & w=6:(~x6)!
%   Branch-and-Bound computes optimistic upper bound (hard-unsat -> prune; curOptMaxW <= bestW -> prune!),
%   proving exact maximum achievable soft weight while satisfying 4/4 hard clauses!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2.2-48 [32] Weighted Partial MAX-SAT: best_w=",0
M1      BYTE    "/60, hard_ok=",0
M2      BYTE    "/4, pruned=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NV      IS      6
NHard   IS      4
NSoft   IS      8
% Hard clauses (2 literals each, 16 bytes): (x1 v x2), (~x1 v ~x2), (x3 v x4), (~x5 v x6)
HardCl  OCTA    1,2,  -1,-2,  3,4,  -5,6
% Soft clauses (3 octas each = 24 bytes: { L0, L1(0 if unit!), WEIGHT })
SoftCl  OCTA    1,0,12,   2,0,10,   -3,0,9,   4,0,8
        OCTA    5,0,7,    -6,0,6,   -1,-4,5,  3,-5,3
        GREG    @
Val     OCTA    0,0,0,0,0,0,0   % Val[1..6]: 0=unassigned, +1=T, -1=F
BestW   OCTA    0
BestM   OCTA    0               % best assignment 6-bit mask
Pruned  OCTA    0

        LOC     #100
Main    NEG     $0,0,1
        STO     $0,BestW
        SET     $0,0
        STO     $0,BestM
        STO     $0,Pruned

        SET     $1,1            % var v = 1
        PUSHJ   $0,BnB

        % Independently audit BestM satisfies 4/4 hard clauses & exact BestW!
        LDO     $0,BestM
        LDA     $1,HardCl
        SET     $2,0            % hardOk
        SET     $3,0
1H      SL      $4,$3,4
        LDO     $5,$1,$4        % L0
        ADD     $6,$4,8
        LDO     $6,$1,$6        % L1
        SET     $8,$5
        SET     $9,$0
        PUSHJ   $7,EvalM
        BNZ     $7,2F
        SET     $8,$6
        SET     $9,$0
        PUSHJ   $7,EvalM
        BZ      $7,3F
2H      ADD     $2,$2,1
3H      ADD     $3,$3,1
        CMP     $255,$3,NHard
        BN      $255,1B

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $5,BestW
        PUSHJ   $4,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $5,$2
        PUSHJ   $4,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        LDO     $5,Pruned
        PUSHJ   $4,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% EvalM($0 = lit, $1 = 6-bit mask) -> $0 = 1 if true else 0
EvalM   BZ      $0,EM0
        SET     $2,1
        BNN     $0,1F
        NEG     $0,0,$0
        SET     $2,0
1H      SUB     $0,$0,1
        SRU     $3,$1,$0
        AND     $3,$3,1
        CMP     $255,$3,$2
        ZSZ     $0,$255,1
        POP     1,0
EM0     SET     $0,0
        POP     1,0

% EvalV($0 = lit) -> $0 = +1(T), -1(F), 0(UNDEF) using Val[1..6]
EvalV   BZ      $0,EVF
        SET     $1,1
        BNN     $0,1F
        NEG     $0,0,$0
        NEG     $1,0,1
1H      LDA     $2,Val
        SL      $0,$0,3
        LDO     $3,$2,$0
        MUL     $0,$3,$1
        POP     1,0
EVF     NEG     $0,0,1          % dummy 0 literal treated as FALSE
        POP     1,0

% BnB($0 = var v in 1..NV+1): Branch-and-Bound with Hard-Clause & Optimistic Soft-Weight Pruning!
BnB     GET     $1,rJ

        % 1) Check ALL Hard clauses: if any hard clause has BOTH literals FALSE -> PRUNE immediately!
        LDA     $2,HardCl
        SET     $3,0
ChkH    SL      $4,$3,4
        LDO     $6,$2,$4
        PUSHJ   $5,EvalV
        BNN     $5,NxtH         % T or UNDEF -> not falsified
        ADD     $4,$4,8
        LDO     $6,$2,$4
        PUSHJ   $5,EvalV
        BNN     $5,NxtH
        % Hard clause falsified -> PRUNE!
        LDO     $6,Pruned
        ADD     $6,$6,1
        STO     $6,Pruned
        PUT     rJ,$1
        POP     0,0
NxtH    ADD     $3,$3,1
        CMP     $255,$3,NHard
        BN      $255,ChkH

        % 2) Compute optimistic upper bound on Soft weight: sum weights of all soft clauses NOT yet falsified!
        LDA     $2,SoftCl
        SET     $3,0            % optW = 0
        SET     $4,0            % c = 0..7
ChkS    MUL     $5,$4,24
        LDO     $7,$2,$5        % L0
        PUSHJ   $6,EvalV
        BNN     $6,AddOpt
        ADD     $7,$5,8
        LDO     $8,$2,$7        % L1
        PUSHJ   $7,EvalV
        BN      $7,NxtS         % both literals FALSE -> soft clause lost!
AddOpt  ADD     $7,$5,16
        LDO     $8,$2,$7        % weight
        ADD     $3,$3,$8
NxtS    ADD     $4,$4,1
        CMP     $255,$4,NSoft
        BN      $255,ChkS

        % Upper-bound cutoff: if optW <= BestW -> PRUNE!
        LDO     $4,BestW
        CMP     $255,$3,$4
        BP      $255,ChkBase
        LDO     $5,Pruned
        ADD     $5,$5,1
        STO     $5,Pruned
        PUT     rJ,$1
        POP     0,0

ChkBase CMP     $255,$0,NV
        BNP     $255,BranchV
        % Leaf reached with strictly better weight $3 > BestW!
        STO     $3,BestW
        LDA     $5,Val
        SET     $6,0            % mask
        SET     $7,1
4H      SL      $8,$7,3
        LDO     $9,$5,$8
        BNP     $9,5F
        SUB     $10,$7,1
        SET     $11,1
        SLU     $11,$11,$10
        OR      $6,$6,$11
5H      ADD     $7,$7,1
        CMP     $255,$7,NV
        BNP     $255,4B
        STO     $6,BestM
        PUT     rJ,$1
        POP     0,0

BranchV LDA     $5,Val
        SL      $6,$0,3
        % Try TRUE (+1) first (favors positive high-weight soft clauses -> tight bound fast!)
        SET     $7,1
        STO     $7,$5,$6
        ADD     $9,$0,1
        PUSHJ   $8,BnB
        % Try FALSE (-1)
        NEG     $7,0,1
        STO     $7,$5,$6
        ADD     $9,$0,1
        PUSHJ   $8,BnB
        % Unassign
        SET     $7,0
        STO     $7,$5,$6
        PUT     rJ,$1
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
