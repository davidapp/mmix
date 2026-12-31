% TAOCP Vol. 3, Section 5.4.2 Algorithm D / Exercise 6 [30]
% Polyphase External Merge Sort on 3 Virtual Tapes (Fibonacci Distribution 13 = 8 + 5!):
%   Starts with 13 sorted singleton runs distributed across Tape 0 (8 runs) & Tape 1 (5 runs), Tape 2 empty:
%     Phase 1: merge 5 runs (T0+T1 -> T2) -> (3, 0, 5)
%     Phase 2: merge 3 runs (T0+T2 -> T1) -> (0, 3, 2)
%     Phase 3: merge 2 runs (T1+T2 -> T0) -> (2, 1, 0)
%     Phase 4: merge 1 run  (T0+T1 -> T2) -> (1, 0, 1)
%     Phase 5: merge 1 run  (T0+T2 -> T1) -> (0, 1, 0) -> ALL 13 KEYS FULLY SORTED ON TAPE 1!
%   Uses real 2-way merge of sorted runs on 3 simulated sequential tapes, zero dummy runs wasted!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 5.4.2-6 [30] Polyphase Merge (13=8+5, phases=",0
Mid     BYTE    "): ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
N       IS      13
% 13 distinct keys (13 = F_7 = F_6 + F_5 = 8 + 5!)
InitK   OCTA    503, 87, 512, 61, 908, 170, 897, 275, 653, 426, 154, 509, 612
        GREG    @
% 3 virtual tapes: each tape holds data elements (16 octas = 128B) + run lengths (16 octas = 128B)
T0Dat   LOC     @+128
T1Dat   LOC     @+128
        GREG    @
T2Dat   LOC     @+128
T0Len   LOC     @+128
        GREG    @
T1Len   LOC     @+128
T2Len   LOC     @+128
        GREG    @
% Pointers to tape data & run-length arrays, plus run counts & read cursors per tape
TapeDat OCTA    T0Dat, T1Dat, T2Dat
TapeLen OCTA    T0Len, T1Len, T2Len
RunCnt  OCTA    8, 5, 0         % Fibonacci (8, 5, 0) -> (3, 0, 5) -> (0, 3, 2) -> (2, 1, 0) -> (1, 0, 1) -> (0, 1, 0)
Phases  OCTA    0
TmpDat  LOC     @+128
TmpLen  LOC     @+128

        LOC     #100
Main    % Load 8 singleton runs onto Tape 0, 5 singleton runs onto Tape 1
        LDA     $0,InitK
        LDA     $1,T0Dat
        LDA     $2,T0Len
        SET     $3,0
        SET     $4,1
1H      SL      $5,$3,3
        LDO     $6,$0,$5
        STO     $6,$1,$5
        STO     $4,$2,$5        % run len = 1
        ADD     $3,$3,1
        CMP     $255,$3,8
        BN      $255,1B

        LDA     $1,T1Dat
        LDA     $2,T1Len
        SET     $3,0
2H      ADD     $5,$3,8
        SL      $5,$5,3
        LDO     $6,$0,$5
        SL      $7,$3,3
        STO     $6,$1,$7
        STO     $4,$2,$7        % run len = 1
        ADD     $3,$3,1
        CMP     $255,$3,5
        BN      $255,2B

        SET     $0,0
        STO     $0,Phases
        LDA     $1,RunCnt
        LDA     $2,TapeDat
        LDA     $3,TapeLen

PolyLp  % Stop when total runs across all 3 tapes == 1!
        LDO     $4,$1,0
        LDO     $5,$1,8
        LDO     $6,$1,16
        ADD     $7,$4,$5
        ADD     $7,$7,$6
        CMP     $255,$7,1
        BNP     $255,PolyEnd

        LDO     $7,Phases
        ADD     $7,$7,1
        STO     $7,Phases

        % Identify empty output tape dst (RunCnt == 0), and the two input tapes srcA (fewer runs) & srcB (more runs)!
        SET     $8,0            % dst
        BZ      $4,GotDst
        SET     $8,1
        BZ      $5,GotDst
        SET     $8,2
GotDst  % The other two tapes:
        SET     $9,0
        CMP     $255,$8,0
        BNZ     $255,3F
        SET     $9,1
        SET     $10,2
        JMP     OrdAB
3H      CMP     $255,$8,1
        BNZ     $255,4F
        SET     $9,0
        SET     $10,2
        JMP     OrdAB
4H      SET     $9,0
        SET     $10,1
OrdAB   % Ensure RunCnt[srcA=$9] <= RunCnt[srcB=$10]
        SL      $11,$9,3
        LDO     $12,$1,$11      % cA
        SL      $13,$10,3
        LDO     $14,$1,$13      % cB
        CMP     $255,$12,$14
        BNP     $255,DoPh
        SET     $15,$9
        SET     $9,$10
        SET     $10,$15
        SET     $15,$12
        SET     $12,$14
        SET     $14,$15

DoPh    % Merge cA ($12) pairs of runs from srcA ($9) + srcB ($10) -> dst ($8)!
        SL      $15,$9,3
        LDO     $16,$2,$15      % datA
        LDO     $17,$3,$15      % lenA
        SL      $15,$10,3
        LDO     $18,$2,$15      % datB
        LDO     $19,$3,$15      % lenB
        SL      $15,$8,3
        LDO     $20,$2,$15      % datD
        LDO     $21,$3,$15      % lenD

        SET     $22,0           % posA (element offset)
        SET     $23,0           % posB
        SET     $24,0           % posD
        SET     $25,0           % r = 0 .. cA - 1
MrgRun  CMP     $255,$25,$12
        BNN     $255,ShiftB
        SL      $26,$25,3
        LDO     $27,$17,$26     % la = lenA[r]
        LDO     $28,$19,$26     % lb = lenB[r]
        ADD     $29,$27,$28
        STO     $29,$21,$26     % lenD[r] = la + lb

        % Standard 2-way merge of datA[posA..posA+la) and datB[posB..posB+lb) into datD[posD..)!
        ADD     $30,$22,$27     % endA
        ADD     $31,$23,$28     % endB
TwoLp   CMP     $255,$22,$30
        BNN     $255,TailB
        CMP     $255,$23,$31
        BNN     $255,TailA
        SL      $32,$22,3
        LDO     $33,$16,$32
        SL      $34,$23,3
        LDO     $35,$18,$34
        CMP     $255,$33,$35
        BP      $255,PickB
        SL      $36,$24,3
        STO     $33,$20,$36
        ADD     $22,$22,1
        ADD     $24,$24,1
        JMP     TwoLp
PickB   SL      $36,$24,3
        STO     $35,$20,$36
        ADD     $23,$23,1
        ADD     $24,$24,1
        JMP     TwoLp
TailA   CMP     $255,$22,$30
        BNN     $255,NxtRun
        SL      $32,$22,3
        LDO     $33,$16,$32
        SL      $36,$24,3
        STO     $33,$20,$36
        ADD     $22,$22,1
        ADD     $24,$24,1
        JMP     TailA
TailB   CMP     $255,$23,$31
        BNN     $255,NxtRun
        SL      $34,$23,3
        LDO     $35,$18,$34
        SL      $36,$24,3
        STO     $35,$20,$36
        ADD     $23,$23,1
        ADD     $24,$24,1
        JMP     TailB
NxtRun  ADD     $25,$25,1
        JMP     MrgRun

ShiftB  % Compact remaining (cB - cA) unconsumed runs on Tape B to front of datB/lenB!
        SUB     $26,$14,$12     % remRuns = cB - cA
        SET     $27,0           % totalRemElems = 0
        SET     $28,0
5H      CMP     $255,$28,$26
        BNN     $255,ShiftBD
        ADD     $29,$12,$28     % old run idx
        SL      $29,$29,3
        LDO     $30,$19,$29     % old len
        SL      $31,$28,3
        STO     $30,$19,$31     % lenB[i] = old len
        ADD     $27,$27,$30
        ADD     $28,$28,1
        JMP     5B
ShiftBD SET     $28,0
6H      CMP     $255,$28,$27
        BNN     $255,UpdCnts
        ADD     $29,$23,$28
        SL      $29,$29,3
        LDO     $30,$18,$29
        SL      $31,$28,3
        STO     $30,$18,$31     % shift data left
        ADD     $28,$28,1
        JMP     6B

UpdCnts % Update RunCnt: srcA = 0, srcB = remRuns, dst = cA!
        SL      $28,$9,3
        SET     $29,0
        STO     $29,$1,$28
        SL      $28,$10,3
        STO     $26,$1,$28
        SL      $28,$8,3
        STO     $12,$1,$28
        JMP     PolyLp

PolyEnd % Find the single tape with RunCnt == 1 and print all 13 sorted keys!
        SET     $8,0
        LDO     $9,$1,0
        BNZ     $9,GotWin
        SET     $8,1
        LDO     $9,$1,8
        BNZ     $9,GotWin
        SET     $8,2
GotWin  SL      $9,$8,3
        LDO     $10,$2,$9       % winning tape data ptr

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $12,Phases
        PUSHJ   $11,PrintUInt
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut

        SET     $11,0
7H      BZ      $11,8F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
8H      SL      $12,$11,3
        LDO     $14,$10,$12
        PUSHJ   $13,PrintUInt
        ADD     $11,$11,1
        CMP     $255,$11,N
        BN      $255,7B

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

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
