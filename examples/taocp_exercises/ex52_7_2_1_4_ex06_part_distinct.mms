% TAOCP Vol. 4A, Section 7.2.1.4 Exercise 6 [24]
% Euler's Pentagonal Number Recurrence for Integer Partitions p(n) & Distinct-Part Count q(n):
%   p(n) = sum_{k>=1} (-1)^{k-1} [ p(n - k(3k-1)/2) + p(n - k(3k+1)/2) ]
%   Computes p(10) = 42, p(20) = 627, p(30) = 5604, and distinct-part count q(10) = 10!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.1.4-6 [24] Euler Pentagonal: p(10)=",0
Mid1    BYTE    ", p(20)=",0
Mid2    BYTE    ", p(30)=",0
Mid3    BYTE    ", q_distinct(10)=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
        GREG    @
P       LOC     @+256           % P[0..30]
        GREG    @
Q       LOC     @+128           % Q[0..10] distinct-part DP

        LOC     #100
Main    % 1) Euler's Pentagonal Number Theorem recurrence for p(0..30)
        LDA     $0,P
        SET     $1,1
        STO     $1,$0,0         % P[0] = 1
        SET     $1,1            % n = 1..30
LoopN   SET     $2,0            % sum = 0
        SET     $3,1            % k = 1, 2, ...
LoopK   % g1 = k*(3k - 1)/2, g2 = k*(3k + 1)/2
        MUL     $4,$3,3
        SUB     $5,$4,1
        MUL     $5,$5,$3
        SR      $5,$5,1         % g1
        CMP     $255,$5,$1
        BP      $255,StoreP     % g1 > n -> break!
        SUB     $6,$1,$5        % n - g1
        SL      $6,$6,3
        LDO     $7,$0,$6        % P[n - g1]
        ADD     $8,$4,1
        MUL     $8,$8,$3
        SR      $8,$8,1         % g2
        CMP     $255,$8,$1
        BP      $255,NoG2
        SUB     $6,$1,$8        % n - g2
        SL      $6,$6,3
        LDO     $9,$0,$6        % P[n - g2]
        ADD     $7,$7,$9
NoG2    % Sign is +1 if k odd, -1 if k even
        AND     $255,$3,1
        BZ      $255,SubTerm
        ADD     $2,$2,$7
        JMP     NextK
SubTerm SUB     $2,$2,$7
NextK   ADD     $3,$3,1
        JMP     LoopK
StoreP  SL      $4,$1,3
        STO     $2,$0,$4        % P[n] = sum
        ADD     $1,$1,1
        CMP     $255,$1,30
        BNP     $255,LoopN

        % 2) Distinct-part partition count q(n) via 0-1 knapsack DP for part = 1..10
        LDA     $1,Q
        SET     $2,0
        SET     $3,0
1H      SL      $4,$2,3
        STO     $3,$1,$4
        ADD     $2,$2,1
        CMP     $255,$2,10
        BNP     $255,1B
        SET     $3,1
        STO     $3,$1,0         % Q[0] = 1
        SET     $2,1            % part = 1..10
2H      SET     $3,10           % s = 10 down to part
3H      CMP     $255,$3,$2
        BN      $255,4F
        SL      $4,$3,3
        LDO     $5,$1,$4
        SUB     $6,$3,$2
        SL      $6,$6,3
        LDO     $7,$1,$6
        ADD     $5,$5,$7
        STO     $5,$1,$4
        SUB     $3,$3,1
        JMP     3B
4H      ADD     $2,$2,1
        CMP     $255,$2,10
        BNP     $255,2B

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $3,$0,80        % P[10]
        PUSHJ   $2,PrintUInt
        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        LDO     $3,$0,160       % P[20]
        PUSHJ   $2,PrintUInt
        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        LDO     $3,$0,240       % P[30]
        PUSHJ   $2,PrintUInt
        LDA     $255,Mid3
        TRAP    0,Fputs,StdOut
        LDO     $3,$1,80        % Q[10]
        PUSHJ   $2,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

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
