% TAOCP Vol. 2, Section 4.6.1 Exercise 5 / Algorithm E [24]
% Polynomial Division & Monic GCD over Finite Field F_17[x]!
%   A(x) = (x^2 + 3x + 5)(x + 2)  = x^3 + 5x^2 + 11x + 10  (mod 17)
%   B(x) = (x^2 + 3x + 5)(2x + 7) = 2x^3 + 13x^2 + 14x + 1 (mod 17)  [31=14, 35=1 mod 17]
%   Exact Monic GCD(A, B) in F_17[x] = x^2 + 3x + 5!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 4.6.1-5 [24] PolyGCD over F_17: deg=",0
Mid     BYTE    ", monic_coeffs(c0..cd)=",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Prime   IS      17
% Coefficients stored c[0]..c[7] (index = exponent)
PolyA   OCTA    10,11,5,1,0,0,0,0       % x^3 + 5x^2 + 11x + 10
PolyB   OCTA    1,14,13,2,0,0,0,0       % 2x^3 + 13x^2 + 14x + 1

        LOC     #100
Main    LDA     $0,PolyA        % ptr A
        LDA     $1,PolyB        % ptr B

EucLp   % degB = PolyDeg(B); if degB < 0, A is the GCD!
        SET     $3,$1
        PUSHJ   $2,PolyDeg
        BN      $2,Done         % B == 0 -> done!
        % Compute A <- A mod B in F_17[x]
        SET     $4,$0
        SET     $5,$1
        PUSHJ   $3,PolyRem
        % Swap pointers A <-> B
        SET     $3,$0
        SET     $0,$1
        SET     $1,$3
        JMP     EucLp

Done    % Make A monic by multiplying all coeffs by inv(lead(A)) mod 17
        SET     $3,$0
        PUSHJ   $2,PolyDeg      % $2 = degA
        SL      $3,$2,3
        LDO     $4,$0,$3        % lead coeff
        SET     $6,$4
        PUSHJ   $5,ModInv17     % $5 = inv(lead) mod 17
        SET     $6,0
1H      CMP     $255,$6,$2
        BP      $255,2F
        SL      $7,$6,3
        LDO     $8,$0,$7
        MUL     $8,$8,$5
        DIV     $255,$8,Prime
        GET     $8,rR
        STO     $8,$0,$7
        ADD     $6,$6,1
        JMP     1B

2H      LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $4,$2
        PUSHJ   $3,PrintUInt
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        SET     $3,0
3H      CMP     $255,$3,$2
        BP      $255,4F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SL      $4,$3,3
        LDO     $6,$0,$4
        PUSHJ   $5,PrintUInt
        ADD     $3,$3,1
        JMP     3B

4H      LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% PolyDeg($0 = ptr) -> $0 = highest index with nonzero coeff, or -1 if zero
PolyDeg SET     $1,7
1H      SL      $2,$1,3
        LDO     $3,$0,$2
        BNZ     $3,2F
        SUB     $1,$1,1
        BNN     $1,1B
2H      SET     $0,$1
        POP     1,0

% ModInv17($0 = a in 1..16) -> $0 = a^-1 mod 17 (Fermat: a^15 mod 17)
ModInv17 SET    $1,1
        SET     $2,15
1H      BZ      $2,2F
        AND     $255,$2,1
        BZ      $255,3F
        MUL     $1,$1,$0
        DIV     $255,$1,Prime
        GET     $1,rR
3H      MUL     $0,$0,$0
        DIV     $255,$0,Prime
        GET     $0,rR
        SRU     $2,$2,1
        JMP     1B
2H      SET     $0,$1
        POP     1,0

% PolyRem($0 = ptrA, $1 = ptrB): replaces A with A mod B over F_17
PolyRem GET     $2,rJ
        SET     $4,$1
        PUSHJ   $3,PolyDeg      % $3 = degB
        SL      $4,$3,3
        LDO     $5,$1,$4        % leadB
        SET     $7,$5
        PUSHJ   $6,ModInv17     % $6 = inv(leadB)
1H      SET     $8,$0
        PUSHJ   $7,PolyDeg      % $7 = degA
        CMP     $255,$7,$3
        BN      $255,PRDone     % degA < degB -> done
        SL      $8,$7,3
        LDO     $9,$0,$8        % leadA
        MUL     $9,$9,$6        % factor = leadA * inv(leadB) mod 17
        DIV     $255,$9,Prime
        GET     $9,rR
        SUB     $10,$7,$3       % shift = degA - degB
        % For i = 0..degB: A[i + shift] = (A[i + shift] - factor * B[i]) mod 17
        SET     $11,0
2H      CMP     $255,$11,$3
        BP      $255,1B
        SL      $12,$11,3
        LDO     $13,$1,$12      % B[i]
        MUL     $13,$13,$9      % factor * B[i]
        ADD     $14,$11,$10     % i + shift
        SL      $14,$14,3
        LDO     $15,$0,$14      % A[i + shift]
        SUB     $15,$15,$13
        DIV     $255,$15,Prime
        GET     $15,rR
        BNN     $15,3F
        ADD     $15,$15,Prime
3H      STO     $15,$0,$14
        ADD     $11,$11,1
        JMP     2B
PRDone  PUT     rJ,$2
        POP     0,0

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
