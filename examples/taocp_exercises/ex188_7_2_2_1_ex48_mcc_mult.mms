% TAOCP Vol. 4B, Section 7.2.2.1 Algorithm M (MCC — Exact Cover with Multiplicities!) / Exercise 48 [34]
% Knuth's Multiplicity-Bounded Exact Cover Solver (Algorithm M — TAOCP Vol. 4B §7.2.2.1!):
%   Each primary item i in {0..3} has a required multiplicity interval [U[i], V[i]]:
%     Item 0 (a): [2, 2]  (must be covered EXACTLY twice!)
%     Item 1 (b): [1, 2]  (covered 1 or 2 times -> slack = 1!)
%     Item 2 (c): [2, 3]  (covered 2 or 3 times -> slack = 1!)
%     Item 3 (d): [1, 1]  (must be covered EXACTLY once!)
%   Over 7 distinct subset options (each usable at most once):
%     Opt 0:{a,b}(#3), Opt 1:{a,c}(#5), Opt 2:{b,c}(#6), Opt 3:{c,d}(#C),
%     Opt 4:{a,d}(#9), Opt 5:{b,c,d}(#E), Opt 6:{a,b,c}(#7).
%   Uses multiplicity-aware pruning:
%     - Prunes immediately if any item's count > V[i] (upper bound violated) OR count + remAvail[i] < U[i]!
%   Enumerates ALL valid multi-covers, independently audits EVERY item count in [U[i], V[i]]!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2.1-48 [34] Knuth MCC (Multiplicities Alg M): sols=",0
M1      BYTE    ", audited=",0
M2      BYTE    ", pruned=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NItem   IS      4
NOpt    IS      7
LowU    OCTA    2, 1, 2, 1      % U[0..3]: min covers required
HighV   OCTA    2, 2, 3, 1      % V[0..3]: max covers allowed
Opts    OCTA    #3, #5, #6, #C, #9, #E, #7
        GREG    @
Cnt     OCTA    0, 0, 0, 0      % current cover counts per item
SolCnt  OCTA    0
AudCnt  OCTA    0
Pruned  OCTA    0
PickMsk OCTA    0               % bitmask of currently chosen options

        LOC     #100
Main    SET     $0,0
        STO     $0,SolCnt
        STO     $0,AudCnt
        STO     $0,Pruned
        STO     $0,PickMsk

        % MccSearch(optIdx=0, chosenMask=0)
        SET     $1,0
        SET     $2,0
        PUSHJ   $0,MccSearch

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $2,SolCnt
        PUSHJ   $1,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        LDO     $2,AudCnt
        PUSHJ   $1,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        LDO     $2,Pruned
        PUSHJ   $1,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% MccSearch($0 = optIdx in 0..NOpt, $1 = chosenMask)
MccSearch GET   $2,rJ
        LDA     $3,Cnt
        LDA     $4,LowU
        LDA     $5,HighV
        LDA     $6,Opts

        % Feasibility & Upper/Lower Bound Pruning across all 4 items:
        % For each item i:
        %   1) Cnt[i] <= HighV[i]
        %   2) Cnt[i] + (remaining options covering i) >= LowU[i]
        SET     $7,0            % i = 0..3
PruneLp SL      $8,$7,3
        LDO     $9,$3,$8        % cur = Cnt[i]
        LDO     $10,$5,$8       % hi = HighV[i]
        CMP     $255,$9,$10
        BP      $255,DoPrune
        LDO     $11,$4,$8       % lo = LowU[i]
        % Count remaining options k in optIdx..NOpt-1 that contain bit i
        SET     $12,0           % avail = 0
        SET     $13,$0
1H      CMP     $255,$13,NOpt
        BNN     $255,2F
        SL      $14,$13,3
        LDO     $15,$6,$14
        SRU     $15,$15,$7
        AND     $15,$15,1
        ADD     $12,$12,$15
        ADD     $13,$13,1
        JMP     1B
2H      ADD     $14,$9,$12      % max possible covers of item i
        CMP     $255,$14,$11
        BN      $255,DoPrune    % cannot reach LowU[i] -> PRUNE!
        ADD     $7,$7,1
        CMP     $255,$7,NItem
        BN      $255,PruneLp

        % Base case: optIdx == NOpt -> all bounds satisfied! Independently audit solution from chosenMask!
        CMP     $255,$0,NOpt
        BN      $255,BranchM
        LDO     $7,SolCnt
        ADD     $7,$7,1
        STO     $7,SolCnt
        % Audit: recompute counts from $1 (chosenMask) and check LowU[i] <= c[i] <= HighV[i]
        SET     $8,1            % ok = 1
        SET     $9,0            % i = 0..3
AudI    SET     $10,0           % c = 0
        SET     $11,0           % o = 0..6
AudO    SRU     $12,$1,$11
        AND     $12,$12,1
        BZ      $12,3F
        SL      $13,$11,3
        LDO     $14,$6,$13
        SRU     $14,$14,$9
        AND     $14,$14,1
        ADD     $10,$10,$14
3H      ADD     $11,$11,1
        CMP     $255,$11,NOpt
        BN      $255,AudO
        SL      $13,$9,3
        LDO     $14,$4,$13      % lo
        LDO     $15,$5,$13      % hi
        CMP     $255,$10,$14
        BN      $255,AudBad
        CMP     $255,$10,$15
        BNP     $255,4F
AudBad  SET     $8,0
4H      ADD     $9,$9,1
        CMP     $255,$9,NItem
        BN      $255,AudI
        LDO     $9,AudCnt
        ADD     $9,$9,$8
        STO     $9,AudCnt
        PUT     rJ,$2
        POP     0,0

DoPrune LDO     $7,Pruned
        ADD     $7,$7,1
        STO     $7,Pruned
        PUT     rJ,$2
        POP     0,0

BranchM % Branch 1: INCLUDE option $0 (increment Cnt[i] for each item in Opts[$0])
        SL      $7,$0,3
        LDO     $8,$6,$7        % mask = Opts[optIdx]
        SET     $9,0
5H      SRU     $10,$8,$9
        AND     $10,$10,1
        BZ      $10,6F
        SL      $11,$9,3
        LDO     $12,$3,$11
        ADD     $12,$12,1
        STO     $12,$3,$11
6H      ADD     $9,$9,1
        CMP     $255,$9,NItem
        BN      $255,5B

        SET     $9,1
        SLU     $9,$9,$0
        ADD     $11,$0,1
        OR      $12,$1,$9
        PUSHJ   $10,MccSearch

        % Undo Cnt[i]
        SET     $9,0
7H      SRU     $10,$8,$9
        AND     $10,$10,1
        BZ      $10,8F
        SL      $11,$9,3
        LDO     $12,$3,$11
        SUB     $12,$12,1
        STO     $12,$3,$11
8H      ADD     $9,$9,1
        CMP     $255,$9,NItem
        BN      $255,7B

        % Branch 2: EXCLUDE (tweak/skip!) option $0
        ADD     $11,$0,1
        SET     $12,$1
        PUSHJ   $10,MccSearch

        PUT     rJ,$2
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
