% TAOCP Vol. 3, Section 5.1.1 / Vol. 1 §1.3.3 Exercise 14 [22]
% Foata's Fundamental Bijection (Canonical Cycle Form <-> One-Line Permutation):
%   Given permutation pi of {1..9} = [3, 5, 1, 9, 2, 4, 8, 7, 6]:
%     1) Decompose into disjoint cycles, rotate each cycle so its LARGEST element is FIRST,
%        sort cycles in ASCENDING order of their largest elements, then drop parentheses -> w!
%        Cycles of pi: (3 1), (5 2), (8 7), (9 6 4) -> canonical word w = [3 1 5 2 8 7 9 6 4]!
%     2) Invert Foata's bijection purely from w: scan left-to-right; every left-to-right MAXIMUM
%        starts a new cycle! Reconstruct pi' and verify pi'[i] == pi[i] for all i=1..9!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 5.1.1-14 [22] Foata Bijection: cycles=",0
M1      BYTE    ", canon=[",0
M2      BYTE    "] -> inv_ok=",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
N       IS      9
% 1-indexed permutation pi[1..9] = [3, 5, 1, 9, 2, 4, 8, 7, 6]
Pi      OCTA    0, 3,5,1,9,2,4,8,7,6
Vis     OCTA    0, 0,0,0,0,0,0,0,0,0
        GREG    @
% Store up to 9 cycles: CycMax[c], CycOff[c], CycLen[c], flat CycDat[0..15]
CycMax  LOC     @+80
CycOff  LOC     @+80
CycLen  LOC     @+80
        GREG    @
CycDat  LOC     @+128
WordW   LOC     @+80            % Foata canonical word w[0..8]
Recon   LOC     @+80            % reconstructed pi'[1..9]
        GREG    @
TmpC    LOC     @+80

        LOC     #100
Main    LDA     $0,Pi
        LDA     $1,Vis
        LDA     $2,CycMax
        LDA     $3,CycOff
        LDA     $4,CycLen
        LDA     $5,CycDat
        SET     $6,0            % nCyc = 0
        SET     $7,0            % flatPos = 0

        % 1) Extract disjoint cycles, rotate each so max element is first!
        SET     $8,1            % start i = 1..9
ExLp    SL      $9,$8,3
        LDO     $10,$1,$9
        BNZ     $10,ExNxt
        % Walk cycle starting at $8 into TmpC
        LDA     $11,TmpC
        SET     $12,0           % len
        SET     $13,$8          % cur
        SET     $14,0           % maxVal
        SET     $15,0           % maxPos
WkLp    SL      $16,$13,3
        SET     $17,1
        STO     $17,$1,$16      % Vis[cur] = 1
        SL      $17,$12,3
        STO     $13,$11,$17     % TmpC[len] = cur
        CMP     $255,$13,$14
        BNP     $255,1F
        SET     $14,$13
        SET     $15,$12
1H      ADD     $12,$12,1
        LDO     $13,$0,$16      % cur = Pi[cur]
        CMP     $255,$13,$8
        BNZ     $255,WkLp

        % Record cycle rotated so maxPos is first!
        SL      $16,$6,3
        STO     $14,$2,$16      % CycMax[nCyc] = maxVal
        STO     $7,$3,$16       % CycOff[nCyc] = flatPos
        STO     $12,$4,$16      % CycLen[nCyc] = len
        SET     $17,0           % k = 0..len-1
2H      ADD     $18,$15,$17
        DIVU    $18,$18,$12
        GET     $18,rR          % (maxPos + k) % len
        SL      $18,$18,3
        LDO     $19,$11,$18
        SL      $20,$7,3
        STO     $19,$5,$20      % CycDat[flatPos++] = elem
        ADD     $7,$7,1
        ADD     $17,$17,1
        CMP     $255,$17,$12
        BN      $255,2B
        ADD     $6,$6,1
ExNxt   ADD     $8,$8,1
        CMP     $255,$8,N
        BNP     $255,ExLp

        % 2) Emit cycles sorted ascending by CycMax into WordW[0..8]!
        LDA     $8,WordW
        SET     $9,0            % wPos = 0
        SET     $10,0           % emitted count
EmitLp  CMP     $255,$10,$6
        BNN     $255,InvFoata
        % Find unemitted cycle with smallest CycMax (mark emitted with CycMax = 999)
        SET     $11,999         % bestMax
        SET     $12,0           % bestC
        SET     $13,0
3H      SL      $14,$13,3
        LDO     $15,$2,$14
        CMP     $255,$15,$11
        BNN     $255,4F
        SET     $11,$15
        SET     $12,$13
4H      ADD     $13,$13,1
        CMP     $255,$13,$6
        BN      $255,3B

        SL      $14,$12,3
        SET     $15,999
        STO     $15,$2,$14
        LDO     $16,$3,$14      % off
        LDO     $17,$4,$14      % len
        SET     $18,0
5H      ADD     $19,$16,$18
        SL      $19,$19,3
        LDO     $20,$5,$19
        SL      $21,$9,3
        STO     $20,$8,$21      % WordW[wPos++]
        ADD     $9,$9,1
        ADD     $18,$18,1
        CMP     $255,$18,$17
        BN      $255,5B
        ADD     $10,$10,1
        JMP     EmitLp

InvFoata % 3) Inverse Foata: scan WordW left-to-right; left-to-right maxima start cycles!
        LDA     $10,Recon
        SET     $11,0           % curMax = 0
        SET     $12,0           % cycFirst
        SET     $13,0           % prevElem
        SET     $14,0           % i = 0..8
InvLp   SL      $15,$14,3
        LDO     $16,$8,$15      % x = WordW[i]
        CMP     $255,$16,$11
        BNP     $255,ContCyc
        % New cycle starts at x! Close previous cycle if i > 0: Recon[prev] = cycFirst
        BZ      $14,StartC
        SL      $17,$13,3
        STO     $12,$10,$17
StartC  SET     $11,$16         % curMax = x
        SET     $12,$16         % cycFirst = x
        SET     $13,$16         % prev = x
        JMP     InvNxt
ContCyc % Recon[prev] = x; prev = x
        SL      $17,$13,3
        STO     $16,$10,$17
        SET     $13,$16
InvNxt  ADD     $14,$14,1
        CMP     $255,$14,N
        BN      $255,InvLp
        % Close final cycle: Recon[prev] = cycFirst
        SL      $17,$13,3
        STO     $12,$10,$17

        % Verify Recon[1..9] == Pi[1..9]
        SET     $11,1           % ok = 1
        SET     $12,1
6H      SL      $13,$12,3
        LDO     $14,$0,$13
        LDO     $15,$10,$13
        CMP     $255,$14,$15
        BZ      $255,7F
        SET     $11,0
7H      ADD     $12,$12,1
        CMP     $255,$12,N
        BNP     $255,6B

        % Print results
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $13,$6
        PUSHJ   $12,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $12,0
8H      BZ      $12,9F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
9H      SL      $13,$12,3
        LDO     $15,$8,$13
        PUSHJ   $14,PrintUInt
        ADD     $12,$12,1
        CMP     $255,$12,N
        BN      $255,8B
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $15,$11
        PUSHJ   $14,PrintUInt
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
