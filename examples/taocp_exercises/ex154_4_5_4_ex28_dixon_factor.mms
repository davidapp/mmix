% TAOCP Vol. 2, Section 4.5.4 Algorithm C / Exercise 28 [30]
% Quadratic Congruence & Smooth-Square (Dixon / Quadratic Sieve Foundation!) Factorization:
%   Finds x^2 == y^2 (mod n) with x != +/- y (mod n) by collecting B-smooth squares x_i^2 mod n
%   over factor base FB = {2, 3, 5, 7, 11, 13} (6 primes -> 6-bit GF(2) exponent parity vectors!),
%   finding a subset whose GF(2) parity vectors XOR to 0 (even exponents -> perfect square y^2!),
%   and extracting non-trivial factor gcd(|x - y|, n)!
%   Factors n1 = 8051 (83 * 97) and n2 = 15347 (103 * 149) purely via smooth-square congruence!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 4.5.4-28 [30] Dixon Smooth-Square Factor: 8051=",0
MulS    BYTE    "*",0
M1      BYTE    " | 15347=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
FB      OCTA    2,3,5,7,11,13
NFB     IS      6
        GREG    @
% Collected smooth relations (up to 16): RelX[i], RelR[i] = x_i^2 mod n, RelMask[i] (6-bit parity)
RelX    LOC     @+128
RelR    LOC     @+128
        GREG    @
RelM    LOC     @+128

        LOC     #100
Main    % 1) Factor n1 = 8051 = 83 * 97
        SET     $1,8051
        PUSHJ   $0,DixonFactor  % $0 = smaller prime factor (83)
        SET     $1,8051
        DIVU    $2,$1,$0        % 97

        % 2) Factor n2 = 15347 = 103 * 149
        SET     $4,15347
        PUSHJ   $3,DixonFactor  % $3 = 103
        SET     $4,15347
        DIVU    $5,$4,$3        % 149

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $7,$0
        PUSHJ   $6,PrintUInt
        LDA     $255,MulS
        TRAP    0,Fputs,StdOut
        SET     $7,$2
        PUSHJ   $6,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $7,$3
        PUSHJ   $6,PrintUInt
        LDA     $255,MulS
        TRAP    0,Fputs,StdOut
        SET     $7,$5
        PUSHJ   $6,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% GCD($0=a, $1=b) -> $0
GCD     BZ      $1,1F
        DIVU    $2,$0,$1
        GET     $2,rR
        SET     $0,$1
        SET     $1,$2
        JMP     GCD
1H      POP     1,0

% ISqrt($0=n) -> $0 = ceil(sqrt(n))
CeilSqrt SET    $1,1
1H      MUL     $2,$1,$1
        CMP     $255,$2,$0
        BNN     $255,2F
        ADD     $1,$1,1
        JMP     1B
2H      SET     $0,$1
        POP     1,0

% DixonFactor($0 = n) -> $0 = smaller non-trivial factor of n
DixonFactor GET $1,rJ
        SET     $3,$0
        PUSHJ   $2,CeilSqrt     % $2 = start x = ceil(sqrt(n))

        LDA     $3,FB
        LDA     $4,RelX
        LDA     $5,RelR
        LDA     $6,RelM
        SET     $7,0            % relCnt = 0

        % 1) Scan x = ceil(sqrt(n)), +1, ... collecting up to 12 FB-smooth relations
ScanX   CMP     $255,$7,12
        BNN     $255,FindDep
        MUL     $8,$2,$2
        DIVU    $9,$8,$0
        GET     $9,rR           % r = x^2 mod n
        BZ      $9,NextX
        % Trial-divide r over FB = {2,3,5,7,11,13} tracking 6-bit parity mask
        SET     $10,$9          % rem
        SET     $11,0           % mask
        SET     $12,0           % pIdx = 0..5
1H      SL      $13,$12,3
        LDO     $14,$3,$13      % prime p
2H      DIVU    $15,$10,$14
        GET     $16,rR
        BNZ     $16,3F
        SET     $10,$15
        SET     $17,1
        SLU     $17,$17,$12
        XOR     $11,$11,$17     % toggle parity bit!
        JMP     2B
3H      ADD     $12,$12,1
        CMP     $255,$12,NFB
        BN      $255,1B

        CMP     $255,$10,1
        BNZ     $255,NextX      % not B-smooth!
        % Record smooth relation!
        SL      $13,$7,3
        STO     $2,$4,$13       % RelX[cnt] = x
        STO     $9,$5,$13       % RelR[cnt] = r
        STO     $11,$6,$13      % RelM[cnt] = mask
        ADD     $7,$7,1
NextX   ADD     $2,$2,1
        JMP     ScanX

FindDep % 2) Search non-empty subsets S (1 .. (1<<relCnt)-1) whose parity masks XOR to 0!
        SET     $8,1
        SLU     $9,$8,$7        % limit = 1 << relCnt
        SET     $10,1           % sub = 1 .. limit-1
SubLp   CMP     $255,$10,$9
        BNN     $255,FailD
        SET     $11,0           % xorMask = 0
        SET     $12,0
4H      CMP     $255,$12,$7
        BNN     $255,ChkZero
        SRU     $13,$10,$12
        AND     $13,$13,1
        BZ      $13,5F
        SL      $14,$12,3
        LDO     $15,$6,$14
        XOR     $11,$11,$15
5H      ADD     $12,$12,1
        JMP     4B

ChkZero BNZ     $11,NextSub
        % Subset S has ALL even prime exponents! Compute X = prod(RelX[i]) mod n,
        % and Y = prod(p^(sum_exp/2)) mod n!
        SET     $12,1           % X = 1
        % Accumulate exact prime exponents in $13 (not needed: multiply sqrt directly per prime!)
        % First compute X mod n:
        SET     $13,0
6H      CMP     $255,$13,$7
        BNN     $255,CompY
        SRU     $14,$10,$13
        AND     $14,$14,1
        BZ      $14,7F
        SL      $15,$13,3
        LDO     $16,$4,$15
        MULU    $12,$12,$16
        DIVU    $12,$12,$0
        GET     $12,rR
7H      ADD     $13,$13,1
        JMP     6B

CompY   % For each prime p in FB, count total exponent across subset S, divide by 2, multiply Y by p^(e/2) mod n!
        SET     $13,1           % Y = 1
        SET     $14,0           % pIdx = 0..5
8H      SL      $15,$14,3
        LDO     $16,$3,$15      % prime p
        SET     $17,0           % totalExp = 0
        SET     $18,0           % i = 0..relCnt-1
9H      CMP     $255,$18,$7
        BNN     $255,MulY
        SRU     $19,$10,$18
        AND     $19,$19,1
        BZ      $19,NextI
        SL      $20,$18,3
        LDO     $21,$5,$20      % r
DivP    DIVU    $22,$21,$16
        GET     $23,rR
        BNZ     $23,NextI
        SET     $21,$22
        ADD     $17,$17,1
        JMP     DivP
NextI   ADD     $18,$18,1
        JMP     9B

MulY    SRU     $17,$17,1       % halfExp = totalExp / 2
MulYLp  BZ      $17,NextP
        MULU    $13,$13,$16
        DIVU    $13,$13,$0
        GET     $13,rR
        SUB     $17,$17,1
        JMP     MulYLp
NextP   ADD     $14,$14,1
        CMP     $255,$14,NFB
        BN      $255,8B

        % Check gcd(|X - Y|, n)!
        CMP     $255,$12,$13
        BNN     $255,SubXY
        SUB     $14,$13,$12
        JMP     DoGcd
SubXY   SUB     $14,$12,$13
DoGcd   SET     $16,$14
        SET     $17,$0
        PUSHJ   $15,GCD         % $15 = g
        CMP     $255,$15,1
        BNP     $255,NextSub
        CMP     $255,$15,$0
        BZ      $255,NextSub
        % Non-trivial factor found! Return min(g, n/g)!
        DIVU    $16,$0,$15
        CMP     $255,$15,$16
        BNP     $255,RetG
        SET     $15,$16
RetG    SET     $0,$15
        PUT     rJ,$1
        POP     1,0

NextSub ADD     $10,$10,1
        JMP     SubLp

FailD   SET     $0,1
        PUT     rJ,$1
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
