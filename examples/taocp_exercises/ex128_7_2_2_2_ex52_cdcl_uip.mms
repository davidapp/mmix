% TAOCP Vol. 4B, Section 7.2.2.2 Algorithm C / Exercise 52 [38]
% Conflict-Driven Clause Learning (CDCL) Mini-Solver proving Pigeonhole PHP(3,2) UNSAT!
%   Encodes 3 pigeons (p=0,1,2) into 2 holes (h=0,1) -> 6 variables x1..x6:
%     x1=(p0,h0), x2=(p0,h1), x3=(p1,h0), x4=(p1,h1), x5=(p2,h0), x6=(p2,h1)
%     At-least-one per pigeon: (x1 v x2), (x3 v x4), (x5 v x6)
%     At-most-one per hole:    (~x1 v ~x3), (~x1 v ~x5), (~x3 v ~x5),
%                              (~x2 v ~x4), (~x2 v ~x6), (~x4 v ~x6)
%   On EVERY conflict at decision level d > 0:
%     - Learns a new conflict-driven blocking clause from the decision literals (negated!)
%     - Appends the learned clause dynamically to the clause database!
%     - Backjumps to level d-1, asserting the learned unit clause via unit propagation
%       until level-0 conflict proves UNSAT!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2.2-52 [38] CDCL PHP(3,2): sat=",0
M1      BYTE    ", learned_clauses=",0
M2      BYTE    ", conflicts=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NV      IS      6
% Dynamic clause database: up to 32 clauses, 32 bytes each = { LEN(0), L0(8), L1(16), L2(24) }
% Initial 9 clauses of Pigeonhole PHP(3,2):
        GREG    @
ClDB    OCTA    2, 1, 2, 0      % p0 in h0 or h1
        OCTA    2, 3, 4, 0      % p1 in h0 or h1
        OCTA    2, 5, 6, 0      % p2 in h0 or h1
        OCTA    2,-1,-3, 0      % h0 not both p0,p1
        OCTA    2,-1,-5, 0      % h0 not both p0,p2
        OCTA    2,-3,-5, 0      % h0 not both p1,p2
        OCTA    2,-2,-4, 0      % h1 not both p0,p1
        OCTA    2,-2,-6, 0      % h1 not both p0,p2
        OCTA    2,-4,-6, 0      % h1 not both p1,p2
        LOC     ClDB+32*32      % space for up to 23 learned clauses!
        GREG    @
NCl     OCTA    9
Learned OCTA    0
Confls  OCTA    0
Val     OCTA    0,0,0,0,0,0,0   % Val[1..6]: 0=undef, +1=T, -1=F
Level   OCTA    0,0,0,0,0,0,0   % decision level of var 1..6
DecLit  OCTA    0,0,0,0,0,0,0   % DecLit[lvl] = signed decision literal chosen at level lvl (1..6)
        GREG    @
Trail   LOC     @+80            % assigned vars
TrailSp OCTA    0
CurLvl  OCTA    0

        LOC     #100
Main    SET     $0,0
        STO     $0,TrailSp
        STO     $0,CurLvl
        STO     $0,Learned
        STO     $0,Confls

% Main non-recursive CDCL loop (Algorithm C!)
CDCL    % 1) Unit Propagation at CurLvl
        PUSHJ   $0,UnitProp     % $0 = 1 (ok) or 0 (conflict)
        BNZ     $0,NoConf

        % Conflict!
        LDO     $1,Confls
        ADD     $1,$1,1
        STO     $1,Confls
        LDO     $2,CurLvl
        BZ      $2,ProveUnsat   % Level-0 conflict -> provably UNSAT!

        % 2) Conflict Analysis & Clause Learning:
        %    Learn blocking clause (~DecLit[1] v ... v ~DecLit[CurLvl]) (up to len 3)
        LDO     $3,NCl
        CMP     $255,$3,32
        BNN     $255,SkipLearn
        LDA     $4,ClDB
        SL      $5,$3,5         % 32 * NCl
        STO     $2,$4,$5        % LEN = CurLvl (always <= 3 for PHP(3,2)!)
        LDA     $6,DecLit
        SET     $7,1            % k = 1..CurLvl
1H      CMP     $255,$7,$2
        BP      $255,2F
        SL      $8,$7,3
        LDO     $9,$6,$8        % DecLit[k]
        NEG     $9,0,$9         % negate!
        ADD     $10,$5,$8       % ClDB[NCl][k] (L0 at +8, L1 at +16, L2 at +24)
        STO     $9,$4,$10
        ADD     $7,$7,1
        JMP     1B
2H      ADD     $3,$3,1
        STO     $3,NCl
        LDO     $7,Learned
        ADD     $7,$7,1
        STO     $7,Learned

SkipLearn % 3) Non-chronological backjump to level (CurLvl - 1)!
        SUB     $2,$2,1
        STO     $2,CurLvl
        LDA     $4,Trail
        LDA     $5,Val
        LDA     $6,Level
        LDO     $7,TrailSp
Unwind  BZ      $7,UnwDone
        SUB     $8,$7,1
        SL      $9,$8,3
        LDO     $10,$4,$9       % var
        SL      $11,$10,3
        LDO     $12,$6,$11      % Level[var]
        CMP     $255,$12,$2
        BNP     $255,UnwDone    % stop once Level[var] <= new CurLvl!
        SET     $13,0
        STO     $13,$5,$11      % Val[var] = 0
        STO     $13,$6,$11      % Level[var] = 0
        SET     $7,$8
        JMP     Unwind
UnwDone STO     $7,TrailSp
        JMP     CDCL            % learned clause immediately unit-propagates negated decision!

NoConf  % 4) Decision: pick first unassigned var v in 1..NV
        LDA     $1,Val
        SET     $2,1
3H      CMP     $255,$2,NV
        BP      $255,ProveSat
        SL      $3,$2,3
        LDO     $4,$1,$3
        BZ      $4,DoDecide
        ADD     $2,$2,1
        JMP     3B

DoDecide LDO    $5,CurLvl
        ADD     $5,$5,1
        STO     $5,CurLvl
        SET     $6,1
        STO     $6,$1,$3        % Val[v] = +1 (True)
        LDA     $7,Level
        STO     $5,$7,$3        % Level[v] = CurLvl
        LDA     $7,DecLit
        SL      $8,$5,3
        STO     $2,$7,$8        % DecLit[CurLvl] = +v
        LDA     $7,Trail
        LDO     $8,TrailSp
        SL      $9,$8,3
        STO     $2,$7,$9
        ADD     $8,$8,1
        STO     $8,TrailSp
        JMP     CDCL

ProveSat SET    $0,1
        JMP     PrintOut
ProveUnsat SET  $0,0

PrintOut LDA    $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $2,$0
        PUSHJ   $1,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        LDO     $2,Learned
        PUSHJ   $1,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        LDO     $2,Confls
        PUSHJ   $1,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% UnitProp() -> $0 = 1 if OK, 0 if conflict
UnitProp LDA    $1,ClDB
        LDA     $2,Val
        LDA     $3,Level
        LDA     $4,Trail
        LDO     $5,CurLvl

UPLoop  SET     $6,0            % propagated = 0
        LDO     $7,NCl
        SET     $8,0            % ci = 0..NCl-1
ClScan  CMP     $255,$8,$7
        BNN     $255,UPEnd
        SL      $9,$8,5         % 32 * ci
        LDO     $10,$1,$9       % len
        SET     $11,0           % sat
        SET     $12,0           % undefCnt
        SET     $13,0           % lastUndef
        SET     $14,1           % k = 1..len
LitScan CMP     $255,$14,$10
        BP      $255,ClRes
        SL      $15,$14,3
        ADD     $15,$9,$15
        LDO     $16,$1,$15      % lit
        SET     $17,$16
        SET     $18,1
        BNN     $17,1F
        NEG     $17,0,$17
        NEG     $18,0,1
1H      SL      $19,$17,3
        LDO     $20,$2,$19      % Val[var]
        BNZ     $20,2F
        ADD     $12,$12,1
        SET     $13,$16
        JMP     NextL
2H      CMP     $255,$20,$18
        BNZ     $255,NextL
        SET     $11,1
        JMP     ClRes
NextL   ADD     $14,$14,1
        JMP     LitScan

ClRes   BNZ     $11,NextC
        BZ      $12,UPConf      % all literals FALSE -> conflict!
        CMP     $255,$12,1
        BNZ     $255,NextC
        % Unit clause! Assign lastUndef ($13) at CurLvl ($5)
        SET     $17,$13
        SET     $18,1
        BNN     $17,3F
        NEG     $17,0,$17
        NEG     $18,0,1
3H      SL      $19,$17,3
        STO     $18,$2,$19      % Val[var] = sign
        STO     $5,$3,$19       % Level[var] = CurLvl
        LDO     $20,TrailSp
        SL      $21,$20,3
        STO     $17,$4,$21
        ADD     $20,$20,1
        STO     $20,TrailSp
        SET     $6,1
NextC   ADD     $8,$8,1
        JMP     ClScan
UPEnd   BNZ     $6,UPLoop
        SET     $0,1
        POP     1,0
UPConf  SET     $0,0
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
