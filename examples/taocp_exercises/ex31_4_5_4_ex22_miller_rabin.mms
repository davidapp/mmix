% TAOCP Vol. 2, Section 4.5.4 Algorithm P / Exercise 22 [26]
% Miller-Rabin Strong Probable Prime Test (deterministic bases {2, 3, 5, 7, 11}).
% Correctly identifies Carmichael pseudoprimes 561, 1105, 1729 as COMPOSITE (0),
% and true primes 1000003, 9999991, 2147483647 (M_31) as PRIME (1)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 4.5.4-22 [26] Miller-Rabin (561,1105,1729,1000003,9999991,M31):",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Tests   OCTA    561,1105,1729,1000003,9999991,2147483647
NTests  IS      6
Bases   OCTA    2,3,5,7,11
NBases  IS      5

        LOC     #100
Main    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDA     $0,Tests
        SET     $1,0
1H      SL      $2,$1,3
        LDO     $4,$0,$2        % n
        PUSHJ   $3,IsPrimeMR    % $3 = 1 if prime else 0
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $5,$3
        PUSHJ   $4,PrintUInt
        ADD     $1,$1,1
        CMP     $255,$1,NTests
        BN      $255,1B

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% IsPrimeMR($0 = n >= 3 odd) -> $0 = 1 if strong probable prime to bases {2,3,5,7,11}
IsPrimeMR GET   $1,rJ
        % Factor n - 1 = d * 2^s
        SUB     $2,$0,1         % d = n - 1
        SET     $3,0            % s = 0
1H      AND     $255,$2,1
        BNZ     $255,2F
        SRU     $2,$2,1
        ADD     $3,$3,1
        JMP     1B

2H      LDA     $4,Bases
        SET     $5,0            % bi = 0..NBases-1
BaseLp  SL      $6,$5,3
        LDO     $7,$4,$6        % a = Bases[bi]
        CMP     $255,$7,$0
        BNN     $255,NextBase   % skip if a >= n
        % x = a^d mod n
        SET     $9,$7
        SET     $10,$2
        SET     $11,$0
        PUSHJ   $8,ModPow       % $8 = x
        CMP     $255,$8,1
        BZ      $255,NextBase
        SUB     $9,$0,1         % n - 1
        CMP     $255,$8,$9
        BZ      $255,NextBase

        % Repeat s - 1 times: x = x^2 mod n
        SET     $10,1           % r = 1..s-1
SqLp    CMP     $255,$10,$3
        BNN     $255,Comp       % composite!
        SET     $12,$8
        SET     $13,$8
        SET     $14,$0
        PUSHJ   $11,ModMul
        SET     $8,$11
        CMP     $255,$8,$9      % x == n - 1?
        BZ      $255,NextBase
        ADD     $10,$10,1
        JMP     SqLp

NextBase ADD    $5,$5,1
        CMP     $255,$5,NBases
        BN      $255,BaseLp
        SET     $0,1
        PUT     rJ,$1
        POP     1,0
Comp    SET     $0,0
        PUT     rJ,$1
        POP     1,0

% ModMul($0 = a, $1 = b, $2 = m) -> $0 = (a * b) mod m using 128-bit MULU + DIVU!
ModMul  MULU    $3,$0,$1        % rH:low = a * b (exact 128-bit unsigned!)
        GET     $4,rH
        PUT     rD,$4           % 128-bit dividend rD:$3
        DIVU    $5,$3,$2
        GET     $0,rR
        POP     1,0

% ModPow($0 = base, $1 = exp, $2 = mod) -> $0 = base^exp mod mod
ModPow  GET     $3,rJ
        SET     $4,1            % res = 1
        PUT     rD,0
        DIVU    $5,$0,$2
        GET     $0,rR           % base %= mod
1H      BZ      $1,2F
        AND     $255,$1,1
        BZ      $255,3F
        SET     $6,$4
        SET     $7,$0
        SET     $8,$2
        PUSHJ   $5,ModMul
        SET     $4,$5
3H      SRU     $1,$1,1
        BZ      $1,2F
        SET     $6,$0
        SET     $7,$0
        SET     $8,$2
        PUSHJ   $5,ModMul
        SET     $0,$5
        JMP     1B
2H      SET     $0,$4
        PUT     rJ,$3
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
