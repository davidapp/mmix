% TAOCP Vol. 4A, Section 7.2.1.3 Algorithm C (Chase's Twiddle) / Exercise 18 [26]
% Chase's Near-Minimum-Change Combination Generator for C(6, 3) = 20!
%   Maintains binary array a[0..5] (s=3 zeros, t=3 ones) with auxiliary pointer w[0..6]
%   producing EVERY ONE of the C(6,3) = 20 combinations by swapping only two entries at distance <= 2
%   (Hamming distance EXACTLY 2 between EVERY consecutive pair AND distance <= 2 between swapped bits)!
%   Verifies all 20 unique 3-bit masks, 19/19 Hamming-2 steps, and max swap distance == 2!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.1.3-18 [26] Chase Twiddle C(6,3): count=",0
M1      BYTE    ", unique=",0
M2      BYTE    ", ham2_ok=",0
M3      BYTE    ", max_dist=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
S       IS      3               % zeros
T       IS      3               % ones (N = S + T = 6)
N       IS      6
% Knuth Vol. 4A §7.2.1.3 Algorithm C state: a[0..5] = {0,0,0, 1,1,1}, w[0..6] = {1,1,1,1,1,1,1}
ArrA    OCTA    0,0,0, 1,1,1
ArrW    OCTA    1,1,1,1,1,1,1
        GREG    @
Seen    LOC     @+512           % Seen[mask 0..63]

        LOC     #100
Main    % Clear Seen[0..63]
        LDA     $0,Seen
        SET     $1,0
        SET     $2,0
1H      SL      $3,$1,3
        STO     $2,$0,$3
        ADD     $1,$1,1
        CMP     $255,$1,64
        BN      $255,1B

        LDA     $1,ArrA
        LDA     $2,ArrW
        SET     $3,S            % r = s = 3 (if s==0? s=3>0!)
        SET     $4,0            % count = 0
        SET     $5,0            % unique = 0
        SET     $6,1            % ham2Ok = 1
        SET     $7,0            % maxDist = 0
        NEG     $8,0,1          % prevMask = -1

ChaseLp % C2: Visit a[0..5] -> pack into 6-bit mask
        SET     $9,0            % mask
        SET     $10,0
2H      SL      $11,$10,3
        LDO     $12,$1,$11
        SLU     $12,$12,$10
        OR      $9,$9,$12
        ADD     $10,$10,1
        CMP     $255,$10,N
        BN      $255,2B

        ADD     $4,$4,1
        SL      $11,$9,3
        LDO     $12,$0,$11
        BNZ     $12,3F
        ADD     $5,$5,1
        SET     $13,1
        STO     $13,$0,$11
3H      BN      $8,4F           % skip transition check on first visit
        XOR     $13,$9,$8       % changed bits
        SADD    $14,$13,0
        CMP     $255,$14,2
        BZ      $255,5F
        SET     $6,0            % not Hamming-2!
5H      % Measure distance between the 2 flipped bit positions (hi - lo)
        SET     $15,0           % lo
6H      SRU     $16,$13,$15
        AND     $16,$16,1
        BNZ     $16,7F
        ADD     $15,$15,1
        JMP     6B
7H      ADD     $16,$15,1       % hi
8H      SRU     $17,$13,$16
        AND     $17,$17,1
        BNZ     $17,9F
        ADD     $16,$16,1
        JMP     8B
9H      SUB     $17,$16,$15     % dist = hi - lo
        CMP     $255,$17,$7
        BNP     $255,4F
        SET     $7,$17
4H      SET     $8,$9           % prevMask = mask

        % C3: Find j = r; while w[j] == 0: w[j] = 1, j++
        SET     $10,$3          % j = r
C3Lp    SL      $11,$10,3
        LDO     $12,$2,$11      % w[j]
        BNZ     $12,C3End
        SET     $13,1
        STO     $13,$2,$11
        ADD     $10,$10,1
        JMP     C3Lp
C3End   CMP     $255,$10,N
        BZ      $255,ChaseEnd   % if j == s + t -> terminate!
        SET     $13,0
        STO     $13,$2,$11      % w[j] = 0

        % Exact Knuth Vol. 4A §7.2.1.3 Algorithm C (C4..C7):
        LDO     $14,$1,$11      % a[j]
        AND     $15,$10,1       % j & 1
        BNZ     $14,Ais1

        % a[j] == 0: C4 iff (j odd AND a[j-1] == 0), else C5!
        BZ      $15,DoC5        % j even -> C5
        SUB     $16,$10,1
        SL      $17,$16,3
        LDO     $18,$1,$17      % a[j-1]
        BNZ     $18,DoC5        % a[j-1] != 0 -> C5
        % C4: Move right two! a[j] = 1, a[j-2] = 0; if r == j-2: r = j; elif r == j-1: r = j-2
        SET     $19,1
        STO     $19,$1,$11
        SUB     $16,$10,2
        SL      $17,$16,3
        SET     $19,0
        STO     $19,$1,$17
        CMP     $255,$3,$16
        BNZ     $255,C4b
        SET     $3,$10          % r = j
        JMP     ChaseLp
C4b     SUB     $20,$10,1
        CMP     $255,$3,$20
        BNZ     $255,ChaseLp
        SET     $3,$16          % r = j - 2
        JMP     ChaseLp

Ais1    % a[j] == 1: C6 iff (j even AND a[j-2] == 0), else C7!
        BNZ     $15,C7          % j odd -> C7
        SUB     $16,$10,2
        SL      $17,$16,3
        LDO     $18,$1,$17      % a[j-2]
        BNZ     $18,C7          % a[j-2] != 0 -> C7
        % C6: Move left two! a[j] = 0, a[j-2] = 1; if r == j: r = max(j-2, 1); elif r == j-2: r = j-1
        SET     $19,0
        STO     $19,$1,$11
        SET     $19,1
        STO     $19,$1,$17
        CMP     $255,$3,$10
        BNZ     $255,C6b
        SET     $3,$16          % j - 2
        CMP     $255,$3,1
        BNN     $255,ChaseLp
        SET     $3,1            % max(j-2, 1)
        JMP     ChaseLp
C6b     CMP     $255,$3,$16
        BNZ     $255,ChaseLp
        SUB     $3,$10,1
        JMP     ChaseLp

DoC5    % C5: Move right one! a[j]=1, a[j-1]=0; if r==j>1: r=j-1; elif r==j-1: r=j
        SET     $19,1
        STO     $19,$1,$11
        SUB     $16,$10,1
        SL      $17,$16,3
        SET     $19,0
        STO     $19,$1,$17
        CMP     $255,$3,$10
        BNZ     $255,C5b
        CMP     $255,$10,1
        BNP     $255,C5b
        SUB     $3,$10,1
        JMP     ChaseLp
C5b     CMP     $255,$3,$16
        BNZ     $255,ChaseLp
        SET     $3,$10
        JMP     ChaseLp

C7      % C7: Move left one! a[j]=0, a[j-1]=1; if r==j>1: r=j-1; elif r==j-1: r=j
        SET     $19,0
        STO     $19,$1,$11
        SUB     $16,$10,1
        SL      $17,$16,3
        SET     $19,1
        STO     $19,$1,$17
        CMP     $255,$3,$10
        BNZ     $255,C7b
        CMP     $255,$10,1
        BNP     $255,C7b
        SUB     $3,$10,1
        JMP     ChaseLp
C7b     CMP     $255,$3,$16
        BNZ     $255,ChaseLp
        SET     $3,$10
        JMP     ChaseLp

ChaseEnd LDA    $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $10,$4
        PUSHJ   $9,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $10,$5
        PUSHJ   $9,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $10,$6
        PUSHJ   $9,PrintUInt
        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        SET     $10,$7
        PUSHJ   $9,PrintUInt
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
