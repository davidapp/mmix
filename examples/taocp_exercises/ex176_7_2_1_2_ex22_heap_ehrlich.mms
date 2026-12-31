% TAOCP Vol. 4A, Section 7.2.1.2 Algorithm H & E / Exercise 22 [24]
% Heap's Single-Swap Permutation Algorithm & Ehrlich's Star-Transposition Algorithm (N=4)!
%   1) Heap's Iterative Algorithm (Knuth Vol. 4A §7.2.1.2): generates ALL 4! = 24 permutations
%      with EXACTLY ONE swap per permutation (23 swaps total), verifying all 24 permutations unique!
%   2) Ehrlich's Star-Transposition Algorithm (Algorithm E): EVERY swap ALWAYS involves index 0
%      (a[0] <-> a[k])! Generates all 24 distinct permutations in exactly 23 star-transpositions!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.1.2-22 [24] Heap(N=4): unique=",0
M1      BYTE    ", swaps=",0
M2      BYTE    " | Ehrlich Star-Swap: unique=",0
M3      BYTE    ", star_swaps=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
N       IS      4
A       OCTA    1,2,3,4
C       OCTA    0,0,0,0
        GREG    @
% Seen bitset for Lehmer-ranked permutations 0..23 (single 64-bit register mask!)
B       OCTA    0,1,2,3         % Ehrlich auxiliary array b[0..3]
E       OCTA    0,0,0,0         % Ehrlich counter c[0..3]

        LOC     #100
Main    % 1) Heap's Iterative Algorithm for N=4
        LDA     $0,A
        LDA     $1,C
        SET     $2,0            % seenMask (24 bits)
        SET     $3,0            % swapCnt = 0

        % Record initial permutation [1,2,3,4]
        PUSHJ   $4,RankPerm4
        SET     $5,1
        SLU     $5,$5,$4
        OR      $2,$2,$5

        SET     $4,0            % i = 0
HeapLp  CMP     $255,$4,N
        BNN     $255,HeapEnd
        SL      $5,$4,3
        LDO     $6,$1,$5        % c[i]
        CMP     $255,$6,$4
        BNN     $255,HeapZero
        % Swap A[0] if i is even, else A[c[i]], with A[i]!
        AND     $7,$4,1
        SET     $8,0            % swapIdx = 0
        BZ      $7,DoHSwp
        SET     $8,$6           % swapIdx = c[i]
DoHSwp  SL      $9,$8,3
        LDO     $10,$0,$9
        LDO     $11,$0,$5
        STO     $11,$0,$9
        STO     $10,$0,$5
        ADD     $3,$3,1

        % Mark permutation seen
        PUSHJ   $12,RankPerm4
        SET     $13,1
        SLU     $13,$13,$12
        OR      $2,$2,$13

        ADD     $6,$6,1
        STO     $6,$1,$5        % c[i]++
        SET     $4,0            % i = 0
        JMP     HeapLp

HeapZero SET    $6,0
        STO     $6,$1,$5        % c[i] = 0
        ADD     $4,$4,1
        JMP     HeapLp

HeapEnd SADD    $4,$2,0         % $4 = Heap unique count (24!)

        % 2) Knuth Vol. 4A §7.2.1.2 Algorithm E (Ehrlich's Star-Transposition Generator, N=4)!
        % Reset A = [1,2,3,4], B = [0,1,2,3], E = [0,0,0,0]
        SET     $5,1
        STO     $5,$0,0
        SET     $5,2
        STO     $5,$0,8
        SET     $5,3
        STO     $5,$0,16
        SET     $5,4
        STO     $5,$0,24
        LDA     $5,B
        LDA     $6,E
        SET     $7,0
1H      SL      $8,$7,3
        STO     $7,$5,$8        % B[i] = i
        SET     $9,0
        STO     $9,$6,$8        % E[i] = 0
        ADD     $7,$7,1
        CMP     $255,$7,N
        BN      $255,1B

        SET     $7,0            % seenMaskE
        SET     $8,0            % starSwaps
EhrLp   % Visit current permutation A[0..3]
        PUSHJ   $9,RankPerm4
        SET     $10,1
        SLU     $10,$10,$9
        OR      $7,$7,$10

        % E3: Find smallest k >= 1 with E[k] < k (resetting E[k]=0 along the way)
        SET     $9,1
2H      CMP     $255,$9,N
        BNN     $255,EhrEnd
        SL      $10,$9,3
        LDO     $11,$6,$10      % E[k]
        CMP     $255,$11,$9
        BN      $255,E4
        SET     $11,0
        STO     $11,$6,$10
        ADD     $9,$9,1
        JMP     2B

E4      ADD     $11,$11,1
        STO     $11,$6,$10      % E[k]++
        % Star-swap: ALWAYS swap A[0] <-> A[B[k]]!
        LDO     $12,$5,$10      % j = B[k]
        SL      $13,$12,3
        LDO     $14,$0,0
        LDO     $15,$0,$13
        STO     $15,$0,0
        STO     $14,$0,$13
        ADD     $8,$8,1
        % E5: Reverse B[1..k-1]!
        SET     $14,1           % lo = 1
        SUB     $15,$9,1        % hi = k - 1
3H      CMP     $255,$14,$15
        BNN     $255,EhrLp
        SL      $16,$14,3
        SL      $17,$15,3
        LDO     $18,$5,$16
        LDO     $19,$5,$17
        STO     $19,$5,$16
        STO     $18,$5,$17
        ADD     $14,$14,1
        SUB     $15,$15,1
        JMP     3B

EhrEnd  SADD    $9,$7,0         % $9 = Ehrlich unique count (24!)

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $11,$4
        PUSHJ   $10,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $11,$3
        PUSHJ   $10,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $11,$9
        PUSHJ   $10,PrintUInt
        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        SET     $11,$8
        PUSHJ   $10,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% RankPerm4() -> $0 = exact Lehmer rank in 0..23 of A[0..3]
RankPerm4 LDA   $1,A
        SET     $0,0
        SET     $2,0            % i = 0..3
1H      SL      $3,$2,3
        LDO     $4,$1,$3        % A[i]
        SET     $5,0            % smaller to the right
        ADD     $6,$2,1
2H      CMP     $255,$6,4
        BNN     $255,3F
        SL      $7,$6,3
        LDO     $8,$1,$7
        CMP     $255,$8,$4
        BNN     $255,4F
        ADD     $5,$5,1
4H      ADD     $6,$6,1
        JMP     2B
3H      SET     $7,4
        SUB     $7,$7,$2        % radix = 4 - i
        MUL     $0,$0,$7
        ADD     $0,$0,$5
        ADD     $2,$2,1
        CMP     $255,$2,4
        BN      $255,1B
        POP     1,0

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
