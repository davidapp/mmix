% TAOCP Vol. 2, Section 4.5.4 / §4.6.2 Exercise 16 [26]
% Tonelli-Shanks Modular Square Root Solver (x^2 == a mod p for prime p = 1009, p-1 = 16*63):
%   Note p = 1009 == 1 (mod 16), so simple p == 3 (mod 4) shortcut DOES NOT apply —
%   requires full Tonelli-Shanks non-residue search & discrete-log exponent loop!
%   Solves x^2 == 2 (mod 1009) -> canonical smaller root x = 439 (check: 439^2 = 192721 = 191*1009 + 2!),
%   and checks non-residue a = 11 -> Legendre(11/1009) = -1 (no root = -1)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 4.5.4-16 [26] Tonelli-Shanks (mod 1009): sqrt(2)=",0
M1      BYTE    " (x^2%p=",0
M2      BYTE    "), sqrt(11)=",0
Minus   BYTE    "-",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
PrimeP  OCTA    1009

        LOC     #100
Main    LDO     $0,PrimeP       % p = 1009
        SET     $2,2
        SET     $3,$0
        PUSHJ   $1,ModSqrt      % $1 = smaller root of x^2 = 2 (mod 1009)
        MUL     $2,$1,$1
        PUT     rD,0
        DIVU    $255,$2,$0
        GET     $2,rR           % check: x^2 mod 1009 == 2

        SET     $4,11
        SET     $5,$0
        PUSHJ   $3,ModSqrt      % $3 = -1 (11 is quadratic non-residue mod 1009!)

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $5,$1
        PUSHJ   $4,PrintSInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $5,$2
        PUSHJ   $4,PrintSInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $5,$3
        PUSHJ   $4,PrintSInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% ModSqrt($0 = a, $1 = p odd prime) -> $0 = smaller sqrt in [0..p/2], or -1 if non-residue
ModSqrt GET     $2,rJ
        % Euler criterion: a^((p-1)/2) mod p must be 1
        SUB     $3,$1,1
        SRU     $4,$3,1         % (p-1)/2
        SET     $6,$0
        SET     $7,$4
        SET     $8,$1
        PUSHJ   $5,ModPow
        CMP     $255,$5,1
        BZ      $255,IsQR
        NEG     $0,0,1          % non-residue -> -1
        PUT     rJ,$2
        POP     1,0

IsQR    % Factor p - 1 = Q * 2^S
        SET     $4,$3           % Q = p - 1
        SET     $5,0            % S = 0
1H      AND     $255,$4,1
        BNZ     $255,2F
        SRU     $4,$4,1
        ADD     $5,$5,1
        JMP     1B

2H      % Find quadratic non-residue z (z^((p-1)/2) == p-1 mod p)
        SET     $6,2            % z = 2, 3, ...
FindZ   SUB     $7,$1,1
        SRU     $7,$7,1
        SET     $9,$6
        SET     $10,$7
        SET     $11,$1
        PUSHJ   $8,ModPow
        CMP     $255,$8,1
        BNZ     $255,GotZ
        ADD     $6,$6,1
        JMP     FindZ

GotZ    % M = S ($5), c = z^Q mod p, t = a^Q mod p, R = a^((Q+1)/2) mod p
        SET     $8,$6
        SET     $9,$4
        SET     $10,$1
        PUSHJ   $7,ModPow       % $7 = c
        SET     $9,$0
        SET     $10,$4
        SET     $11,$1
        PUSHJ   $8,ModPow       % $8 = t
        ADD     $9,$4,1
        SRU     $9,$9,1         % (Q+1)/2
        SET     $11,$0
        SET     $12,$9
        SET     $13,$1
        PUSHJ   $10,ModPow      % $10 = R

TSLp    CMP     $255,$8,1
        BZ      $255,TSDone
        % Find least i in 1..M-1 with t^(2^i) == 1 mod p
        SET     $11,1           % i = 1
        MUL     $12,$8,$8
        PUT     rD,0
        DIVU    $255,$12,$1
        GET     $12,rR          % tmp = t^2 mod p
3H      CMP     $255,$12,1
        BZ      $255,GotI
        MUL     $12,$12,$12
        PUT     rD,0
        DIVU    $255,$12,$1
        GET     $12,rR
        ADD     $11,$11,1
        JMP     3B

GotI    % b = c^(2^(M - i - 1)) mod p
        SUB     $13,$5,$11
        SUB     $13,$13,1       % exp2 = M - i - 1
        SET     $14,$7          % b = c
4H      BZ      $13,5F
        MUL     $14,$14,$14
        PUT     rD,0
        DIVU    $255,$14,$1
        GET     $14,rR
        SUB     $13,$13,1
        JMP     4B

5H      % M = i, c = b^2 mod p, t = t*c mod p, R = R*b mod p
        SET     $5,$11          % M = i
        MUL     $7,$14,$14
        PUT     rD,0
        DIVU    $255,$7,$1
        GET     $7,rR           % c = b^2 mod p
        MUL     $8,$8,$7
        PUT     rD,0
        DIVU    $255,$8,$1
        GET     $8,rR           % t = t*c mod p
        MUL     $10,$10,$14
        PUT     rD,0
        DIVU    $255,$10,$1
        GET     $10,rR          % R = R*b mod p
        JMP     TSLp

TSDone  % Canonical smaller root min(R, p - R)
        SUB     $11,$1,$10
        CMP     $255,$11,$10
        BNN     $255,6F
        SET     $10,$11
6H      SET     $0,$10
        PUT     rJ,$2
        POP     1,0

% ModPow($0 = base, $1 = exp, $2 = mod) -> $0 = base^exp mod mod
ModPow  SET     $3,1
1H      BZ      $1,2F
        AND     $255,$1,1
        BZ      $255,3F
        MUL     $3,$3,$0
        PUT     rD,0
        DIVU    $255,$3,$2
        GET     $3,rR
3H      MUL     $0,$0,$0
        PUT     rD,0
        DIVU    $255,$0,$2
        GET     $0,rR
        SRU     $1,$1,1
        JMP     1B
2H      SET     $0,$3
        POP     1,0

PrintSInt BNN   $0,1F
        NEG     $0,0,$0
        LDA     $255,Minus
        TRAP    0,Fputs,StdOut
1H      PUT     rD,0
        LDA     $1,NumBuf+30
        SET     $2,0
        STBU    $2,$1,1
2H      DIVU    $0,$0,10
        GET     $3,rR
        ADDU    $3,$3,'0'
        STBU    $3,$1,0
        SUBU    $1,$1,1
        PBNZ    $0,2B
        ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
