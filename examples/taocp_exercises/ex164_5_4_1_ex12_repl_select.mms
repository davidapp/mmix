% TAOCP Vol. 3, Section 5.4.1 Algorithm R / Exercise 12 [26]
% Replacement Selection (Snowplow External Run Generation with P=4 Memory Slots!):
%   Processes Knuth's 16-key Vol. 3 benchmark through a P=4 internal buffer (snowplow!).
%   Each key in the buffer carries (runTag, key). At each step:
%     - Picks the minimum (runTag, key) tuple from the P=4 buffer and writes it to run #runTag!
%     - Replaces that slot with the next input key x:
%         if x >= lastOutput -> same runTag; else -> frozen for next run (runTag + 1)!
%   Produces sorted runs averaging ~2*P = 8 elements (vs P = 4 for simple internal sort-and-dump!)!
%   Verifies every generated run is sorted ascending and total output count == 16!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 5.4.1-12 [26] Replacement Selection (P=4): runs=",0
M1      BYTE    ", lens=[",0
M2      BYTE    "], sorted_ok=",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
N       IS      16
P       IS      4
Keys    OCTA    503, 87, 512, 61, 908, 170, 897, 275
        OCTA    653, 426, 154, 509, 612, 677, 765, 703
        GREG    @
BufK    LOC     @+32            % 4-slot snowplow buffer keys
BufR    LOC     @+32            % 4-slot run tag (1, 2, ...; 999 = drained/empty)
RunLen  OCTA    0,0,0,0,0,0,0,0 % RunLen[1..7]
LastOut OCTA    0,0,0,0,0,0,0,0 % LastOut[run] for monotonicity audit

        LOC     #100
Main    LDA     $0,Keys
        LDA     $1,BufK
        LDA     $2,BufR
        LDA     $3,RunLen
        LDA     $4,LastOut

        % Fill initial P=4 buffer slots with Keys[0..3], all in run 1
        SET     $5,0
1H      SL      $6,$5,3
        LDO     $7,$0,$6
        STO     $7,$1,$6
        SET     $8,1
        STO     $8,$2,$6        % runTag = 1
        ADD     $5,$5,1
        CMP     $255,$5,P
        BN      $255,1B

        SET     $5,P            % nextIn = 4
        SET     $6,0            % emitted = 0
        SET     $7,1            % maxRun = 1
        SET     $8,1            % sortedOk = 1

StepLp  CMP     $255,$6,N
        BNN     $255,DoneRS

        % Find slot bestIdx in 0..3 minimizing lexicographic (BufR[i], BufK[i])!
        SET     $9,0            % bestIdx
        SET     $10,9999        % bestRun
        SET     $11,9999        % bestKey
        SET     $12,0           % i = 0..3
2H      SL      $13,$12,3
        LDO     $14,$2,$13      % r
        LDO     $15,$1,$13      % k
        CMP     $255,$14,$10
        BP      $255,3F
        BN      $255,TakeB
        CMP     $255,$15,$11
        BNN     $255,3F
TakeB   SET     $10,$14
        SET     $11,$15
        SET     $9,$12
3H      ADD     $12,$12,1
        CMP     $255,$12,P
        BN      $255,2B

        % Emit bestKey ($11) to run bestRun ($10)!
        ADD     $6,$6,1
        CMP     $255,$10,$7
        BNP     $255,4F
        SET     $7,$10          % update maxRun
4H      SL      $12,$10,3
        LDO     $13,$3,$12      % RunLen[bestRun]
        BZ      $13,5F
        LDO     $14,$4,$12      % LastOut[bestRun]
        CMP     $255,$11,$14
        BNN     $255,5F
        SET     $8,0            % violation!
5H      STO     $11,$4,$12      % LastOut[bestRun] = bestKey
        ADD     $13,$13,1
        STO     $13,$3,$12      % RunLen[bestRun]++

        % Replace slot $9 with next input key (if any), else mark drained (run=999)!
        SL      $14,$9,3
        CMP     $255,$5,N
        BNN     $255,MarkEmp
        SL      $15,$5,3
        LDO     $16,$0,$15      % newKey
        ADD     $5,$5,1
        STO     $16,$1,$14
        SET     $17,$10         % newRun = bestRun
        CMP     $255,$16,$11
        BNN     $255,6F
        ADD     $17,$17,1       % frozen -> next run!
6H      STO     $17,$2,$14
        JMP     StepLp

MarkEmp SET     $17,999
        STO     $17,$2,$14
        JMP     StepLp

DoneRS  LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $10,$7
        PUSHJ   $9,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $9,1
7H      CMP     $255,$9,1
        BZ      $255,8F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
8H      SL      $10,$9,3
        LDO     $12,$3,$10
        PUSHJ   $11,PrintUInt
        ADD     $9,$9,1
        CMP     $255,$9,$7
        BNP     $255,7B
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $12,$8
        PUSHJ   $11,PrintUInt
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
