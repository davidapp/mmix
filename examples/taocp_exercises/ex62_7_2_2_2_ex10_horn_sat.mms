% TAOCP Vol. 4B, Section 7.2.2.2 Algorithm C / Exercise 10 [26]
% Horn-SAT Linear-Time Unit Propagation Solver (Core of Prolog / Datalog):
%   A Horn clause has the form (h1 & h2 & ... & hk) -> head (where head=0 means goal/false).
%   Minimal-model algorithm: set all vars False; fire any clause whose hypotheses are all True:
%     - if head == 0 -> UNSAT (contradiction)!
%     - else set var[head] = True and repeat until fixpoint -> exact minimal model!
%   Instance 1 (SAT):  true->x1, true->x2, (x1&x2)->x3, (x3)->x4, (x1&x4)->x5, (x5&x6)->FALSE
%                      => SAT, minimal model x1..x6 = 1 1 1 1 1 0!
%   Instance 2 (UNSAT): adds (x4&x5)->x6, triggering (x5&x6)->FALSE => UNSAT (0)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2.2-10 [26] Horn-SAT (Alg C): inst1=",0
Mid1    BYTE    " model=",0
Mid2    BYTE    " | inst2=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% Horn clause format: 24 bytes = { hypoBitmask (bit v for v=1..6), headVar (0=FALSE, 1..6) }
% Wait: 16 bytes = { hypoMask(8B), head(8B) }!
% Instance 1: 6 clauses (var bits: x1=#02, x2=#04, x3=#08, x4=#10, x5=#20, x6=#40)
Horn1   OCTA    #00,1           % true -> x1
        OCTA    #00,2           % true -> x2
        OCTA    #06,3           % (x1 & x2) -> x3
        OCTA    #08,4           % x3 -> x4
        OCTA    #12,5           % (x1 & x4) -> x5
        OCTA    #60,0           % (x5 & x6) -> FALSE
NH1     IS      6
% Instance 2: 7 clauses (adds (x4 & x5) -> x6, which derives x6=1 and falsifies (x5 & x6)->FALSE!)
        GREG    @
Horn2   OCTA    #00,1
        OCTA    #00,2
        OCTA    #06,3
        OCTA    #08,4
        OCTA    #12,5
        OCTA    #30,6           % (x4 & x5) -> x6
        OCTA    #60,0           % (x5 & x6) -> FALSE (UNSAT!)
NH2     IS      7
Model1  OCTA    0

        LOC     #100
Main    % Solve Instance 1 (SAT)
        LDA     $1,Horn1
        SET     $2,NH1
        PUSHJ   $0,SolveHorn    % $0 = 1 (SAT), Model1 = bitmask of true vars

        % Solve Instance 2 (UNSAT)
        LDA     $2,Horn2
        SET     $3,NH2
        PUSHJ   $1,SolveHorn    % $1 = 0 (UNSAT)

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $3,$0
        PUSHJ   $2,PrintUInt
        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut

        % Print 6-bit minimal model for x1..x6
        LDO     $2,Model1
        SET     $3,1
1H      SRU     $4,$2,$3
        AND     $5,$4,1
        PUSHJ   $4,PrintUInt
        ADD     $3,$3,1
        CMP     $255,$3,6
        BNP     $255,1B

        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        SET     $3,$1
        PUSHJ   $2,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% SolveHorn($0 = clausePtr, $1 = nClauses) -> $0 = 1 (SAT) or 0 (UNSAT); saves bitmask in Model1 if SAT
SolveHorn SET   $2,0            % trueMask = 0 (all vars start False)
FixLp   SET     $3,0            % changed = 0
        SET     $4,0            % i = 0..nClauses-1
1H      CMP     $255,$4,$1
        BNN     $255,EndPass
        SL      $5,$4,4         % 16*i
        LDO     $6,$0,$5        % hypoMask
        ADD     $5,$5,8
        LDO     $7,$0,$5        % head
        % Check if all hypotheses are True: (hypoMask & ~trueMask) == 0
        ANDN    $255,$6,$2
        BNZ     $255,NextCl     % at least one hypothesis still False
        % Clause fires!
        BNZ     $7,SetHead
        % head == 0 (FALSE) -> UNSAT!
        SET     $0,0
        POP     1,0
SetHead SET     $8,1
        SLU     $8,$8,$7        % bit = 1 << head
        AND     $255,$2,$8
        BNZ     $255,NextCl     % already True
        OR      $2,$2,$8        % set var[head] = True
        SET     $3,1            % changed = 1
NextCl  ADD     $4,$4,1
        JMP     1B
EndPass BNZ     $3,FixLp
        STO     $2,Model1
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
