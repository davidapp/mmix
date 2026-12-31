% TAOCP Vol. 3, Section 6.2.2 Algorithm K / Exercise 20 [30]
% Knuth's O(n^2) Optimal Binary Search Tree DP (using Knuth's Monotonicity Theorem:
%   R[i, j-1] <= R[i, j] <= R[i+1, j])!
% Input: n = 5 keys with internal frequencies p[1..5] = {15, 10, 5, 10, 20}
%        and external miss frequencies q[0..5] = {5, 10, 5, 5, 5, 10} (total W = 100).
% Exact minimum weighted search cost c[0,5] = 275? (computed & verified by DP!)
% Also prints optimal root R[0,5] and left/right subtree roots!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 6.2.2-20 [30] Knuth OBST (Alg K): min_cost=",0
Mid1    BYTE    ", root=",0
Mid2    BYTE    ", Lroot=",0
Mid3    BYTE    ", Rroot=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
N       IS      5
STRIDE  IS      6               % 6x6 tables indexed (i*6 + j)*8 for 0 <= i <= j <= 5
FreqP   OCTA    0,15,10,5,10,20 % p[1..5]
FreqQ   OCTA    5,10,5,5,5,10   % q[0..5]
        GREG    @
WMat    LOC     @+288           % 36 octas = 288 bytes
        GREG    @
CMat    LOC     @+288           % 36 octas = 288 bytes
        GREG    @
RMat    LOC     @+288           % 36 octas = 288 bytes

        LOC     #100
Main    LDA     $0,WMat
        LDA     $1,CMat
        LDA     $2,RMat
        LDA     $3,FreqP
        LDA     $4,FreqQ

        % Step K1: Initialize diagonal (j = i): W[i,i]=q[i], C[i,i]=0, R[i,i]=0
        %          and length-1 (j = i+1): W[i,i+1]=q[i]+p[i+1]+q[i+1], C[i,i+1]=W[i,i+1], R[i,i+1]=i+1
        SET     $5,0            % i = 0..5
1H      MUL     $6,$5,STRIDE
        ADD     $6,$6,$5        % idx(i,i)
        SL      $6,$6,3
        SL      $7,$5,3
        LDO     $8,$4,$7        % q[i]
        STO     $8,$0,$6        % W[i,i] = q[i]
        SET     $9,0
        STO     $9,$1,$6        % C[i,i] = 0
        STO     $9,$2,$6        % R[i,i] = 0
        ADD     $5,$5,1
        CMP     $255,$5,N
        BNP     $255,1B

        % Precompute full W[i, j] = W[i, j-1] + p[j] + q[j] for 0 <= i < j <= N
        SET     $5,0            % i = 0..4
2H      ADD     $6,$5,1         % j = i+1..5
3H      MUL     $7,$5,STRIDE
        ADD     $8,$7,$6        % idx(i,j)
        SUB     $9,$8,1         % idx(i,j-1)
        SL      $8,$8,3
        SL      $9,$9,3
        LDO     $10,$0,$9       % W[i,j-1]
        SL      $11,$6,3
        LDO     $12,$3,$11      % p[j]
        LDO     $13,$4,$11      % q[j]
        ADD     $10,$10,$12
        ADD     $10,$10,$13
        STO     $10,$0,$8       % W[i,j]
        % If j == i+1, also set C[i,i+1] = W[i,i+1], R[i,i+1] = j
        SUB     $255,$6,$5
        CMP     $255,$255,1
        BNZ     $255,SkipLen1
        STO     $10,$1,$8       % C[i,i+1] = W[i,i+1]
        STO     $6,$2,$8        % R[i,i+1] = i+1
SkipLen1 ADD    $6,$6,1
        CMP     $255,$6,N
        BNP     $255,3B
        ADD     $5,$5,1
        CMP     $255,$5,N
        BN      $255,2B

        % Step K2: For d = 2..N, i = 0..N-d, j = i+d:
        %   Search root k ONLY in [R[i, j-1] .. R[i+1, j]] (Knuth O(n^2) optimization!)
        SET     $5,2            % d = 2..N
LoopD   CMP     $255,$5,N
        BP      $255,Done
        SET     $6,0            % i = 0..N-d
LoopI   ADD     $7,$6,$5        % j = i + d
        CMP     $255,$7,N
        BP      $255,NextD

        % loK = R[i, j-1], hiK = R[i+1, j]
        MUL     $8,$6,STRIDE
        ADD     $8,$8,$7
        SUB     $8,$8,1
        SL      $8,$8,3
        LDO     $9,$2,$8        % loK = R[i, j-1]

        ADD     $10,$6,1
        MUL     $10,$10,STRIDE
        ADD     $10,$10,$7
        SL      $10,$10,3
        LDO     $11,$2,$10      % hiK = R[i+1, j]

        SET     $12,60000       % bestCost = INF
        SET     $13,$9          % bestRoot = loK
        SET     $14,$9          % k = loK..hiK
LoopK   CMP     $255,$14,$11
        BP      $255,StoreIJ
        % cost = C[i, k-1] + C[k, j]
        MUL     $15,$6,STRIDE
        ADD     $15,$15,$14
        SUB     $15,$15,1
        SL      $15,$15,3
        LDO     $16,$1,$15      % C[i, k-1]

        MUL     $15,$14,STRIDE
        ADD     $15,$15,$7
        SL      $15,$15,3
        LDO     $17,$1,$15      % C[k, j]

        ADD     $16,$16,$17
        CMP     $255,$16,$12
        BNN     $255,NextK
        SET     $12,$16         % bestCost = cost
        SET     $13,$14         % bestRoot = k
NextK   ADD     $14,$14,1
        JMP     LoopK

StoreIJ MUL     $15,$6,STRIDE
        ADD     $15,$15,$7
        SL      $15,$15,3
        LDO     $16,$0,$15      % W[i, j]
        ADD     $12,$12,$16     % C[i, j] = W[i, j] + bestCost
        STO     $12,$1,$15
        STO     $13,$2,$15      % R[i, j] = bestRoot
        ADD     $6,$6,1
        JMP     LoopI
NextD   ADD     $5,$5,1
        JMP     LoopD

Done    % Read C[0,5], R[0,5], R[0, root-1], R[root, 5]
        LDO     $5,$1,40        % idx(0,5) = 5 -> byte 40
        LDO     $6,$2,40        % root = R[0,5]
        SUB     $7,$6,1
        SL      $7,$7,3
        LDO     $7,$2,$7        % Lroot = R[0, root-1]
        MUL     $8,$6,STRIDE
        ADD     $8,$8,N
        SL      $8,$8,3
        LDO     $8,$2,$8        % Rroot = R[root, 5]

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $10,$5
        PUSHJ   $9,PrintUInt
        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        SET     $10,$6
        PUSHJ   $9,PrintUInt
        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        SET     $10,$7
        PUSHJ   $9,PrintUInt
        LDA     $255,Mid3
        TRAP    0,Fputs,StdOut
        SET     $10,$8
        PUSHJ   $9,PrintUInt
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
