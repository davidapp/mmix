% TAOCP Vol. 2, Section 4.5.2 Exercise 15 / Algorithm Y [25]
% Extended Binary GCD (Zero DIV/MUL Instructions in Main Loop!):
%   Computes (u, v, d) such that u*A + v*B = d = gcd(A, B) using only shifts & adds.
%   Tests A=40902, B=24140 (Knuth's §4.5.2 example: gcd = 34) and checks u*A + v*B == d!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 4.5.2-15 [25] ExtBinaryGCD(40902,24140): gcd=",0
Mid1    BYTE    ", u=",0
Mid2    BYTE    ", v=",0
Mid3    BYTE    ", check=",0
Minus   BYTE    "-",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
InA     OCTA    40902
InB     OCTA    24140
ResU    OCTA    0
ResV    OCTA    0
ResD    OCTA    0

        LOC     #100
Main    LDO     $0,InA          % A = 40902
        LDO     $1,InB          % B = 24140
        % Remove common factors of 2: k = trailing zeros of (A | B)
        SET     $2,0            % k = 0
1H      OR      $255,$0,$1
        AND     $255,$255,1
        BNZ     $255,2F
        SR      $0,$0,1         % x = A >> k
        SR      $1,$1,1         % y = B >> k
        ADD     $2,$2,1
        JMP     1B

2H      % Now gcd(x, y) is odd; maintain invariants:
        %   a*x + b*y = u,   c*x + d*y = v
        SET     $3,$0           % u = x
        SET     $4,$1           % v = y
        SET     $5,1            % a = 1
        SET     $6,0            % b = 0
        SET     $7,0            % c = 0
        SET     $8,1            % d = 1

Loop    BZ      $3,Done
        % While u is even: halve u; if a,b odd, adjust a += y, b -= x first
3H      AND     $255,$3,1
        BNZ     $255,4F
        SR      $3,$3,1
        OR      $255,$5,$6
        AND     $255,$255,1
        BZ      $255,L31
        ADD     $5,$5,$1        % a += y
        SUB     $6,$6,$0        % b -= x
L31     SR      $5,$5,1
        SR      $6,$6,1
        JMP     3B

4H      % While v is even: halve v; if c,d odd, adjust c += y, d -= x first
        AND     $255,$4,1
        BNZ     $255,5F
        SR      $4,$4,1
        OR      $255,$7,$8
        AND     $255,$255,1
        BZ      $255,L41
        ADD     $7,$7,$1
        SUB     $8,$8,$0
L41     SR      $7,$7,1
        SR      $8,$8,1
        JMP     4B

5H      % Both u, v odd: subtract smaller from larger
        CMP     $255,$3,$4
        BN      $255,6F
        SUB     $3,$3,$4        % u >= v: u -= v, a -= c, b -= d
        SUB     $5,$5,$7
        SUB     $6,$6,$8
        JMP     Loop
6H      SUB     $4,$4,$3        % v > u: v -= u, c -= a, d -= b
        SUB     $7,$7,$5
        SUB     $8,$8,$6
        JMP     Loop

Done    % gcd = v << k, Bezout coeffs are (c, d) -> c*InA + d*InB == gcd
        SL      $4,$4,$2
        STO     $7,ResU
        STO     $8,ResV
        STO     $4,ResD

        % Verify c*InA + d*InB == gcd
        LDO     $9,InA
        LDO     $10,InB
        MUL     $9,$9,$7
        MUL     $10,$10,$8
        ADD     $9,$9,$10
        CMP     $9,$9,$4
        ZSZ     $9,$9,1         % check = 1

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $11,$4
        PUSHJ   $10,PrintSInt
        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        SET     $11,$7
        PUSHJ   $10,PrintSInt
        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        SET     $11,$8
        PUSHJ   $10,PrintSInt
        LDA     $255,Mid3
        TRAP    0,Fputs,StdOut
        SET     $11,$9
        PUSHJ   $10,PrintSInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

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
