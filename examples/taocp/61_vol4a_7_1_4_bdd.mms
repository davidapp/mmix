% TAOCP Vol. 4A, Section 7.1.4 - Reduced Ordered Binary Decision Diagram (ROBDD)
% Represents f(x1,x2,x3,x4) = [x1 + x2 + x3 + x4 >= 2] as an 8-node ROBDD:
%   Node 0 = FALSE (var=5), Node 1 = TRUE (var=5)
%   Node 2..7 = decision nodes {VAR, LO, HI}
% Runs Knuth's Algorithm 7.1.4C (Bottom-up #SAT solution counter) -> 11 solutions,
% and evaluates f(1,0,1,0) = 1 and f(0,0,1,0) = 0 directly on the ROBDD!

VAR     IS      0
LO      IS      8
HI      IS      16
BSZ     IS      24

        LOC     Data_Segment
        GREG    @
% ROBDD nodes 0..7 in bottom-up topological order (Root = Node 7)
Bdd     OCTA    5,0,0           % 0: FALSE terminal
        OCTA    5,1,1           % 1: TRUE  terminal
        OCTA    4,0,1           % 2: x4 ? 1 : 0  (need 1 from x4)
        OCTA    3,0,2           % 3: x3 ? N2 : 0 (need 2 from x3,x4)
        OCTA    3,2,1           % 4: x3 ? 1 : N2 (need 1 from x3,x4)
        OCTA    2,3,4           % 5: x2 ? N4 : N3 (need 2 from x2..x4)
        OCTA    2,4,1           % 6: x2 ? 1 : N4 (need 1 from x2..x4)
        OCTA    1,5,6           % 7: Root (need 2 from x1..x4)
        GREG    @
Cnt     LOC     @+64            % DP count C[0..7]
Vec1    OCTA    0,1,0,1,0       % 1-based assignment (1,0,1,0) -> sum=2 -> 1
Vec2    OCTA    0,0,0,1,0       % 1-based assignment (0,0,1,0) -> sum=1 -> 0
S1      BYTE    "7.1.4C ROBDD #SAT(x1+x2+x3+x4>=2) = ",0
S2      BYTE    ", f(1,0,1,0)=",0
S3      BYTE    ", f(0,0,1,0)=",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $0,Bdd
        LDA     $1,Cnt

        % --- TAOCP Algorithm 7.1.4C: Bottom-up ROBDD model counting (#SAT) ---
        SET     $255,0; STO $255,$1,0   % C[0] = 0
        SET     $255,1; STO $255,$1,8   % C[1] = 1
        SET     $2,2            % u = 2..7
CntLp   MUL     $3,$2,BSZ; ADDU $3,$0,$3
        LDO     $4,$3,VAR       % vu = VAR(u)
        LDO     $5,$3,LO        % lo = LO(u)
        LDO     $6,$3,HI        % hi = HI(u)
        % termLo = C[lo] << (VAR(lo) - vu - 1)
        MUL     $7,$5,BSZ; ADDU $7,$0,$7; LDO $8,$7,VAR
        SUB     $8,$8,$4; SUB $8,$8,1
        SLU     $9,$5,3; LDO $10,$1,$9
        SLU     $10,$10,$8
        % termHi = C[hi] << (VAR(hi) - vu - 1)
        MUL     $7,$6,BSZ; ADDU $7,$0,$7; LDO $8,$7,VAR
        SUB     $8,$8,$4; SUB $8,$8,1
        SLU     $9,$6,3; LDO $11,$1,$9
        SLU     $11,$11,$8
        % C[u] = termLo + termHi
        ADDU    $10,$10,$11
        SLU     $9,$2,3; STO $10,$1,$9
        ADDU    $2,$2,1
        CMP     $255,$2,8
        PBN     $255,CntLp

        % Multiply root C[7] by 2^(VAR(7) - 1) (here VAR(7)=1 so *1 -> 11)
        LDO     $2,$1,56        % C[7] = 11

        % Print #SAT, f(1,0,1,0), f(0,0,1,0)
        LDA     $255,S1; TRAP 0,Fputs,StdOut
        SET     $4,$2; PUSHJ $3,PrintUInt

        LDA     $255,S2; TRAP 0,Fputs,StdOut
        LDA     $4,Vec1; PUSHJ $3,EvalBdd
        SET     $5,$3; PUSHJ $4,PrintUInt

        LDA     $255,S3; TRAP 0,Fputs,StdOut
        LDA     $4,Vec2; PUSHJ $3,EvalBdd
        SET     $5,$3; PUSHJ $4,PrintUInt

        LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% EvalBdd($0 = Vec[1..4]) -> 0 or 1 in $0
EvalBdd LDA     $1,Bdd
        SET     $2,7            % start at Root = 7
EvLp    CMP     $255,$2,2
        BN      $255,EvDone     % node 0 or 1 -> terminal result!
        MUL     $3,$2,BSZ; ADDU $3,$1,$3
        LDO     $4,$3,VAR       % var index 1..4
        SLU     $5,$4,3
        LDO     $6,$0,$5        % bit value x_var
        BZ      $6,GoLo
        LDO     $2,$3,HI; JMP EvLp
GoLo    LDO     $2,$3,LO; JMP EvLp
EvDone  SET     $0,$2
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
