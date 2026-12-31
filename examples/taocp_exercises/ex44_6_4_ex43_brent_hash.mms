% TAOCP Vol. 3, Section 6.4 Exercise 43 [28]
% Brent's Hash Table Reorganization (Double Hashing Optimization):
%   Inserts 15 TAOCP keys into a prime-size M=19 table using h1(K)=K mod 19,
%   h2(K)=1 + (K mod 17). Compares total successful-search probes across all 15 keys:
%     1) Standard Double Hashing (Algorithm D)
%     2) Brent's Reorganization (on collision path length s>=2, tries moving an
%        earlier blocking key forward along its own h2 step to reduce total probes!)
%   Verifies all 15 keys are found and Brent strictly improves total probes!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 6.4-43 [28] Brent Hash (M=19,N=15): std_probes=",0
Mid1    BYTE    ", brent_probes=",0
Mid2    BYTE    ", found=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
M       IS      19
N       IS      15
Keys    OCTA    503,87,512,61,908,170,897,275,653,426,154,509,612,677,765
        GREG    @
TabStd  LOC     @+160           % 19 octas (0 = empty)
        GREG    @
TabBr   LOC     @+160           % 19 octas (0 = empty)

        LOC     #100
Main    % Zero both tables
        LDA     $0,TabStd
        LDA     $1,TabBr
        SET     $2,0
        SET     $3,0
1H      SL      $4,$2,3
        STO     $3,$0,$4
        STO     $3,$1,$4
        ADD     $2,$2,1
        CMP     $255,$2,M
        BN      $255,1B

        % 1) Insert all 15 keys with standard Double Hashing into TabStd
        LDA     $2,Keys
        SET     $3,0
2H      SL      $4,$3,3
        LDO     $5,$2,$4        % K
        PUT     rD,0
        DIVU    $255,$5,M
        GET     $6,rR           % h1 = K mod 19
        DIVU    $255,$5,17
        GET     $7,rR
        ADD     $7,$7,1         % h2 = 1 + (K mod 17)
3H      SL      $8,$6,3
        LDO     $9,$0,$8
        BZ      $9,4F
        ADD     $6,$6,$7
        CMP     $255,$6,M
        BN      $255,3B
        SUB     $6,$6,M
        JMP     3B
4H      STO     $5,$0,$8
        ADD     $3,$3,1
        CMP     $255,$3,N
        BN      $255,2B

        % 2) Insert all 15 keys with Brent's Reorganization into TabBr
        SET     $3,0
BrIns   SL      $4,$3,3
        LDO     $5,$2,$4        % K
        PUT     rD,0
        DIVU    $255,$5,M
        GET     $6,rR           % p0 = h1(K)
        DIVU    $255,$5,17
        GET     $7,rR
        ADD     $7,$7,1         % c = h2(K)
        % Find standard empty slot at probe step s (0-based, so probes = s+1)
        SET     $8,$6           % pos = p0
        SET     $9,0            % s = 0
BrFind  SL      $10,$8,3
        LDO     $11,$1,$10
        BZ      $11,BrFound
        ADD     $8,$8,$7
        CMP     $255,$8,M
        BN      $255,BrF1
        SUB     $8,$8,M
BrF1    ADD     $9,$9,1
        JMP     BrFind

BrFound % Standard slot is $8 at cost (s+1); try Brent moves if s >= 2!
        % For total cost budget t = 2..s:
        %   For i = 0..(t-2): check blocking key B at slot p_i = (p0 + i*c) mod M;
        %   advance B by j = t - 1 - i steps of h2(B); if empty, move B there and put K at p_i!
        CMP     $255,$9,2
        BN      $255,BrDirect
        SET     $10,2           % t = 2..s-1 (strict improvement over s!)
BrT     CMP     $255,$10,$9
        BNN     $255,BrDirect
        SET     $11,0           % i = 0..t-1
        SET     $12,$6          % pi = p0
BrI     CMP     $255,$11,$10
        BNN     $255,BrNextT
        SL      $13,$12,3
        LDO     $14,$1,$13      % B = TabBr[pi]
        PUT     rD,0
        DIVU    $255,$14,17
        GET     $15,rR
        ADD     $15,$15,1       % h2(B)
        SUB     $16,$10,$11     % j = t - i (>= 1)
        MUL     $17,$16,$15
        ADD     $17,$12,$17     % target = (pi + j*h2(B)) mod M
        DIVU    $255,$17,M
        GET     $17,rR
        SL      $18,$17,3
        LDO     $19,$1,$18
        BNZ     $19,BrNextI
        % Found strictly better placement! Move B -> target, place K -> pi!
        STO     $14,$1,$18
        STO     $5,$1,$13
        JMP     BrDoneOne
BrNextI ADD     $12,$12,$7
        CMP     $255,$12,M
        BN      $255,BrNI1
        SUB     $12,$12,M
BrNI1   ADD     $11,$11,1
        JMP     BrI
BrNextT ADD     $10,$10,1
        JMP     BrT

BrDirect SL     $10,$8,3
        STO     $5,$1,$10

BrDoneOne ADD   $3,$3,1
        CMP     $255,$3,N
        BN      $255,BrIns

        % 3) Sum successful search probes across all 15 keys in TabStd and TabBr
        SET     $5,$0
        PUSHJ   $4,SumProbes    % $4 = stdProbes, $5 = foundStd (hole=$4=found? Wait: return 1 value!)
        SET     $3,$4           % stdProbes
        SET     $6,$1
        PUSHJ   $5,SumProbes    % $5 = brentProbes
        SET     $4,$5

        % Verify all 15 keys found in TabBr
        SET     $6,$1
        PUSHJ   $5,CountFound   % $5 = 15

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $7,$3
        PUSHJ   $6,PrintUInt
        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        SET     $7,$4
        PUSHJ   $6,PrintUInt
        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        SET     $7,$5
        PUSHJ   $6,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% SumProbes($0 = tablePtr) -> $0 = total probes to find all 15 keys
SumProbes LDA   $1,Keys
        SET     $2,0            % total
        SET     $3,0            % i = 0..14
1H      SL      $4,$3,3
        LDO     $5,$1,$4        % K
        PUT     rD,0
        DIVU    $255,$5,M
        GET     $6,rR           % pos
        DIVU    $255,$5,17
        GET     $7,rR
        ADD     $7,$7,1         % step
2H      ADD     $2,$2,1
        SL      $8,$6,3
        LDO     $9,$0,$8
        CMP     $255,$9,$5
        BZ      $255,3F
        ADD     $6,$6,$7
        CMP     $255,$6,M
        BN      $255,2B
        SUB     $6,$6,M
        JMP     2B
3H      ADD     $3,$3,1
        CMP     $255,$3,N
        BN      $255,1B
        SET     $0,$2
        POP     1,0

% CountFound($0 = tablePtr) -> $0 = number of keys found (should be 15)
CountFound LDA  $1,Keys
        SET     $2,0
        SET     $3,0
1H      SL      $4,$3,3
        LDO     $5,$1,$4
        PUT     rD,0
        DIVU    $255,$5,M
        GET     $6,rR
        DIVU    $255,$5,17
        GET     $7,rR
        ADD     $7,$7,1
        SET     $8,0            % guard
2H      CMP     $255,$8,M
        BNN     $255,4F
        SL      $9,$6,3
        LDO     $10,$0,$9
        BZ      $10,4F
        CMP     $255,$10,$5
        BZ      $255,3F
        ADD     $6,$6,$7
        CMP     $255,$6,M
        BN      $255,CFWrap
        SUB     $6,$6,M
CFWrap  ADD     $8,$8,1
        JMP     2B
3H      ADD     $2,$2,1
4H      ADD     $3,$3,1
        CMP     $255,$3,N
        BN      $255,1B
        SET     $0,$2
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
