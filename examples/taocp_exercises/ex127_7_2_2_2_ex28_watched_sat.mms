% TAOCP Vol. 4B, Section 7.2.2.2 Algorithm B / Exercise 28 [32]
% Knuth's Two-Watched-Literals SAT Solver (Algorithm B — Core of Modern CDCL Solvers!):
%   Each 3-SAT clause maintains 2 watched literal indices (w0, w1) in [0..2].
%   When a literal becomes FALSE, ONLY clauses watching that literal are visited:
%     - If the other watched literal is TRUE -> clause already satisfied!
%     - Else if the 3rd (unwatched) literal is NOT FALSE -> swap watch pointer (zero work on backtrack!)
%     - Else if other watched literal is UNDEF -> UNIT PROPAGATE it!
%     - Else -> CONFLICT!
%   Solves 6-var 10-clause 3-SAT (verifies 10/10 satisfied) and counts lazy watch swaps!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2.2-28 [32] Watched-Literals SAT (Alg B): sat=",0
M1      BYTE    " (clauses=",0
M2      BYTE    "/10, watch_swaps=",0
End     BYTE    ")",10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NV      IS      6
NC      IS      10
% 10 3-SAT clauses (24 bytes each = 3 signed literals in {-6..-1, +1..+6})
Clauses OCTA    1,2,3,    -1,2,4,   -2,3,5,   -3,4,6,   -4,5,1
        OCTA    -5,6,2,   -6,-1,3,  -1,-2,4,  -3,-4,5,  -2,-5,6
        GREG    @
% Watch indices per clause: W0[c], W1[c] in {0, 1, 2} (lazy invariant: NEVER need restoring on backtrack!)
W0      OCTA    0,0,0,0,0,0,0,0,0,0
W1      OCTA    1,1,1,1,1,1,1,1,1,1
Val     OCTA    0,0,0,0,0,0,0   % Val[1..6]: 0=undef, +1=T, -1=F
        GREG    @
Trail   LOC     @+80            % assigned vars stack
TrailSp OCTA    0
Swaps   OCTA    0

        LOC     #100
Main    SET     $0,0
        STO     $0,TrailSp
        STO     $0,Swaps
        PUSHJ   $0,SolveW       % $0 = 1 (SAT)

        % Verify all 10 clauses satisfied under Val[1..6]
        LDA     $1,Clauses
        LDA     $2,Val
        SET     $3,0            % satCnt
        SET     $4,0
1H      MUL     $5,$4,24
        SET     $6,0
        SET     $7,0
2H      SL      $8,$7,3
        ADD     $8,$5,$8
        LDO     $9,$1,$8        % lit
        SET     $10,$9
        SET     $11,1
        BNN     $10,3F
        NEG     $10,0,$10
        NEG     $11,0,1
3H      SL      $10,$10,3
        LDO     $12,$2,$10
        CMP     $255,$12,$11
        BNZ     $255,4F
        SET     $6,1
4H      ADD     $7,$7,1
        CMP     $255,$7,3
        BN      $255,2B
        ADD     $3,$3,$6
        ADD     $4,$4,1
        CMP     $255,$4,NC
        BN      $255,1B

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $5,$0
        PUSHJ   $4,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $5,$3
        PUSHJ   $4,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        LDO     $5,Swaps
        PUSHJ   $4,PrintUInt
        LDA     $255,End
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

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

% Propagate($0 = qHead start index in Trail) -> $0 = 1 if OK, 0 if CONFLICT
% Processes newly assigned falsified literals using ONLY two watched pointers per clause!
Propagate GET   $1,rJ
        LDA     $2,Trail
        LDA     $3,Clauses
        LDA     $4,W0
        LDA     $5,W1
        LDA     $6,Val

QStep   LDO     $7,TrailSp
        CMP     $255,$0,$7
        BNN     $255,PropOk
        SL      $8,$0,3
        LDO     $9,$2,$8        % assigned var v
        ADD     $0,$0,1
        SL      $10,$9,3
        LDO     $11,$6,$10      % Val[v] in {+1, -1}
        % The falsified literal is -Val[v] * v
        MUL     $12,$11,$9
        NEG     $12,0,$12       % falseLit

        % Scan clauses watching falseLit ($12)
        SET     $13,0           % c = 0..NC-1
ClLp    CMP     $255,$13,NC
        BNN     $255,QStep
        MUL     $14,$13,24      % clause offset
        SL      $15,$13,3       % &W0[c], &W1[c]
        LDO     $16,$4,$15      % i0 = W0[c]
        LDO     $17,$5,$15      % i1 = W1[c]
        SL      $18,$16,3
        ADD     $18,$14,$18
        LDO     $19,$3,$18      % lit0
        SL      $18,$17,3
        ADD     $18,$14,$18
        LDO     $20,$3,$18      % lit1
        % Does clause c watch falseLit?
        CMP     $255,$19,$12
        BZ      $255,HitW0
        CMP     $255,$20,$12
        BZ      $255,HitW1
        JMP     NextCl

HitW0   % W0[c] became FALSE; other watched lit is lit1 ($20)
        SET     $21,$16         % badIdx = i0
        SET     $22,$17         % othIdx = i1
        SET     $23,$20         % othLit = lit1
        SET     $24,0           % which = 0
        JMP     HandleW
HitW1   SET     $21,$17         % badIdx = i1
        SET     $22,$16         % othIdx = i0
        SET     $23,$19         % othLit = lit0
        SET     $24,1           % which = 1

HandleW % Check other watched literal first
        SET     $26,$23
        PUSHJ   $25,EvalLit     % $25 = val(othLit)
        BP      $25,NextCl      % othLit is TRUE -> clause satisfied!

        % Unwatched 3rd index is (3 - i0 - i1)!
        SET     $26,3
        SUB     $26,$26,$21
        SUB     $26,$26,$22     % thirdIdx in {0, 1, 2}
        SL      $27,$26,3
        ADD     $27,$14,$27
        LDO     $28,$3,$27      % thirdLit
        SET     $30,$28
        PUSHJ   $29,EvalLit     % $29 = val(thirdLit)
        BN      $29,NoSwap      % thirdLit is also FALSE -> cannot move watch!

        % Lazy Watch Swap! Replace bad watch with thirdIdx (never needs undoing on backtrack!)
        BNZ     $24,UpdW1
        STO     $26,$4,$15      % W0[c] = thirdIdx
        JMP     IncSw
UpdW1   STO     $26,$5,$15      % W1[c] = thirdIdx
IncSw   LDO     $30,Swaps
        ADD     $30,$30,1
        STO     $30,Swaps
        JMP     NextCl

NoSwap  % Both watched-bad and 3rd literal are FALSE!
        BN      $25,PropConf    % othLit is FALSE -> CONFLICT!
        % othLit is UNDEF -> UNIT PROPAGATION! Force othLit = TRUE!
        SET     $27,$23
        SET     $28,1
        BNN     $27,UPos
        NEG     $27,0,$27
        NEG     $28,0,1
UPos    SL      $29,$27,3
        STO     $28,$6,$29      % Val[var] = sign
        LDO     $30,TrailSp
        SL      $31,$30,3
        STO     $27,$2,$31
        ADD     $30,$30,1
        STO     $30,TrailSp

NextCl  ADD     $13,$13,1
        JMP     ClLp

PropOk  SET     $0,1
        PUT     rJ,$1
        POP     1,0
PropConf SET    $0,0
        PUT     rJ,$1
        POP     1,0

% SolveW() -> $0 = 1 (SAT) / 0 (UNSAT)
SolveW  GET     $0,rJ
        LDA     $1,Val
        LDA     $2,Trail
        % Pick first unassigned var in 1..NV
        SET     $3,1
1H      CMP     $255,$3,NV
        BP      $255,WSat
        SL      $4,$3,3
        LDO     $5,$1,$4
        BZ      $5,Decide
        ADD     $3,$3,1
        JMP     1B

Decide  LDO     $6,TrailSp      % savedSp
        % Try Val[v] = -1 first (forces real watch swaps & propagation!)
        NEG     $7,0,1
        STO     $7,$1,$4
        SL      $8,$6,3
        STO     $3,$2,$8
        ADD     $8,$6,1
        STO     $8,TrailSp
        SET     $10,$6
        PUSHJ   $9,Propagate
        BZ      $9,UndoTry1
        PUSHJ   $9,SolveW
        BNZ     $9,WSat

UndoTry1 LDO    $8,TrailSp
2H      CMP     $255,$8,$6
        BNP     $255,Try2
        SUB     $8,$8,1
        SL      $9,$8,3
        LDO     $10,$2,$9
        SL      $10,$10,3
        SET     $11,0
        STO     $11,$1,$10
        JMP     2B

Try2    STO     $6,TrailSp
        SET     $7,1
        STO     $7,$1,$4
        SL      $8,$6,3
        STO     $3,$2,$8
        ADD     $8,$6,1
        STO     $8,TrailSp
        SET     $10,$6
        PUSHJ   $9,Propagate
        BZ      $9,UndoTry2
        PUSHJ   $9,SolveW
        BNZ     $9,WSat

UndoTry2 LDO    $8,TrailSp
3H      CMP     $255,$8,$6
        BNP     $255,WUnsat
        SUB     $8,$8,1
        SL      $9,$8,3
        LDO     $10,$2,$9
        SL      $10,$10,3
        SET     $11,0
        STO     $11,$1,$10
        JMP     3B

WUnsat  STO     $6,TrailSp
        PUT     rJ,$0
        SET     $0,0
        POP     1,0
WSat    PUT     rJ,$0
        SET     $0,1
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
