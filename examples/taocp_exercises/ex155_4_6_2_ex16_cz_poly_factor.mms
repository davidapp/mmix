% TAOCP Vol. 2, Section 4.6.2 Algorithm D & Cantor-Zassenhaus / Exercise 16 [34]
% Equal-Degree Polynomial Factorization over Finite Field F_17[x] (Cantor-Zassenhaus!):
%   Given square-free product of linear factors over F_17:
%     f(x) = (x - 1)(x - 3)(x - 5)(x - 9) = x^4 - 18x^3 + 104x^2 - 222x + 135
%          == x^4 + 16x^3 + 2x^2 + 16x + 16  (mod 17)!
%   Uses Cantor-Zassenhaus probabilistic splitting:
%     Pick random linear shift t(x) = x + a; compute g(x) = gcd(f(x), t(x)^((p-1)/2) - 1 mod f(x))!
%     Since (17-1)/2 = 8, Euler's criterion splits roots cleanly into quadratic residues vs non-residues!
%   Recursively splits f(x) down to all 4 monic linear factors -> recovers exact sorted roots [1 3 5 9]!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 4.6.2-16 [34] Cantor-Zassenhaus F_17[x]: roots=[",0
M1      BYTE    "] (splits=",0
M2      BYTE    ", prod_ok=",0
End     BYTE    ")",10,0
Sp      BYTE    " ",0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
PMod    IS      17
HalfP   IS      8               % (17 - 1) / 2 = 8
% Polynomial representation: Poly[0] = degree d, Poly[1..d+1] = coeffs c_0 .. c_d in F_17 (64 bytes each = 8 octas)
% f(x) = (x-1)(x-3)(x-5)(x-9) mod 17:
%   (x-1)(x-3) = x^2 - 4x + 3 == x^2 + 13x + 3
%   (x-5)(x-9) = x^2 - 14x + 45 == x^2 + 3x + 11
%   Product: c0=33=16, c1=9+143=152=16, c2=11+39+3=53=2, c3=3+13=16, c4=1!
InitF   OCTA    4, 16, 16, 2, 16, 1, 0, 0
        GREG    @
% Queue of polynomials to factor (up to 8 slots * 64B = 512B)
WorkQ   LOC     @+512
        GREG    @
QHead   OCTA    0
QTail   OCTA    0
Roots   LOC     @+64            % extracted roots
RootCnt OCTA    0
Splits  OCTA    0
ShiftA  OCTA    0
        GREG    @
% Scratch polynomials (64B each = 8 octas: {deg, c0..c6})
TmpBase LOC     @+64
TmpPow  LOC     @+64
TmpMul  LOC     @+64
TmpRem  LOC     @+64
        GREG    @
TmpGcd  LOC     @+64
TmpG1   LOC     @+64
TmpG2   LOC     @+64
TmpQuo  LOC     @+64

        LOC     #100
Main    % Push InitF onto WorkQ[0]
        LDA     $0,WorkQ
        LDA     $1,InitF
        SET     $2,0
1H      SL      $3,$2,3
        LDO     $4,$1,$3
        STO     $4,$0,$3
        ADD     $2,$2,1
        CMP     $255,$2,8
        BN      $255,1B

        SET     $2,0
        STO     $2,QHead
        SET     $2,1
        STO     $2,QTail
        SET     $2,0
        STO     $2,RootCnt
        STO     $2,Splits
        STO     $2,ShiftA

        % Main Cantor-Zassenhaus splitting loop!
CZLoop  LDO     $2,QHead
        LDO     $3,QTail
        CMP     $255,$2,$3
        BNN     $255,CZDone
        SL      $4,$2,6         % 64 * QHead
        ADD     $5,$0,$4        % ptr to current poly F
        ADD     $2,$2,1
        STO     $2,QHead

        LDO     $6,$5,0         % deg(F)
        CMP     $255,$6,1
        BP      $255,NeedSplit
        % Degree 1 monic (x + c0) -> root is (-c0) mod 17!
        LDO     $7,$5,8         % c0
        SET     $8,PMod
        SUB     $8,$8,$7
        DIVU    $8,$8,PMod
        GET     $8,rR           % root = (17 - c0) % 17
        LDA     $9,Roots
        LDO     $10,RootCnt
        SL      $11,$10,3
        STO     $8,$9,$11
        ADD     $10,$10,1
        STO     $10,RootCnt
        JMP     CZLoop

NeedSplit % Try shifts a = 0, 1, 2, ... until 0 < deg(gcd(F, (x+a)^8 - 1 mod F)) < deg(F)!
TryA    LDO     $7,ShiftA
        ADD     $8,$7,1
        STO     $8,ShiftA
        DIVU    $7,$7,PMod
        GET     $7,rR           % a in 0..16

        % TmpBase = x + a (deg=1, c0=a, c1=1)
        LDA     $9,TmpBase
        SET     $10,1
        STO     $10,$9,0
        STO     $7,$9,8
        STO     $10,$9,16

        % Compute TmpPow = (x + a)^8 mod F (3 squarings mod F!)
        LDA     $11,TmpPow
        SET     $13,$9          % src = TmpBase
        SET     $14,$11         % dst = TmpPow
        PUSHJ   $12,CopyPoly
        SET     $10,0           % 3 squarings -> exponent 2^3 = 8!
SqLp    SET     $13,$11
        SET     $14,$11
        SET     $15,$5          % mod F
        PUSHJ   $12,PolyMulMod  % TmpPow = (TmpPow * TmpPow) mod F (written into TmpPow!)
        ADD     $10,$10,1
        CMP     $255,$10,3
        BN      $255,SqLp

        % Subtract 1 from constant term of TmpPow: c0 = (c0 + 16) % 17
        LDO     $10,$11,8
        ADD     $10,$10,16
        DIVU    $10,$10,PMod
        GET     $10,rR
        STO     $10,$11,8
        SET     $13,$11
        PUSHJ   $12,NormPoly

        % g = PolyGCD(F, TmpPow) -> TmpGcd (keep TmpGcd ptr in $12 BELOW PUSHJ $13!)
        LDA     $12,TmpGcd
        SET     $14,$12         % outG
        SET     $15,$5          % F
        SET     $16,$11         % TmpPow
        PUSHJ   $13,PolyGCD

        LDO     $14,$12,0       % deg(g)
        CMP     $255,$14,0
        BNP     $255,TryA       % trivial gcd == 1
        CMP     $255,$14,$6
        BNN     $255,TryA       % trivial gcd == F

        % Non-trivial split found! Q = F / g (exact!), push BOTH g and Q onto WorkQ!
        LDO     $15,Splits
        ADD     $15,$15,1
        STO     $15,Splits

        LDA     $16,TmpQuo
        LDA     $17,TmpRem
        SET     $19,$5          % F
        SET     $20,$12         % g
        SET     $21,$16         % out Q
        SET     $22,$17         % out R (0)
        PUSHJ   $18,PolyDivMod

        % Enqueue g
        LDO     $18,QTail
        SL      $19,$18,6
        ADD     $20,$0,$19
        SET     $22,$12
        SET     $23,$20
        PUSHJ   $21,CopyPoly
        ADD     $18,$18,1
        % Enqueue Q
        SL      $19,$18,6
        ADD     $20,$0,$19
        SET     $22,$16
        SET     $23,$20
        PUSHJ   $21,CopyPoly
        ADD     $18,$18,1
        STO     $18,QTail
        JMP     CZLoop

CZDone  % Sort extracted 4 roots ascending (insertion sort)
        LDA     $1,Roots
        LDO     $2,RootCnt
        SET     $3,1
SrtLp   CMP     $255,$3,$2
        BNN     $255,ChkProd
        SL      $4,$3,3
        LDO     $5,$1,$4        % key
        SUB     $6,$3,1
SrtIn   BN      $6,SrtPl
        SL      $7,$6,3
        LDO     $8,$1,$7
        CMP     $255,$8,$5
        BNP     $255,SrtPl
        ADD     $9,$7,8
        STO     $8,$1,$9
        SUB     $6,$6,1
        JMP     SrtIn
SrtPl   ADD     $6,$6,1
        SL      $7,$6,3
        STO     $5,$1,$7
        ADD     $3,$3,1
        JMP     SrtLp

ChkProd % Verify InitF(r) == 0 (mod 17) for all 4 roots!
        LDA     $3,InitF
        SET     $4,1            % prod_ok = 1
        SET     $5,0
VerLp   CMP     $255,$5,$2
        BNN     $255,PrintRes
        SL      $6,$5,3
        LDO     $7,$1,$6        % root r
        % Horner eval InitF(r) mod 17
        LDO     $8,$3,40        % c4 = 1
        SET     $9,3
HorLp   BN      $9,HorEnd
        MUL     $8,$8,$7
        ADD     $10,$9,1
        SL      $10,$10,3
        LDO     $11,$3,$10
        ADD     $8,$8,$11
        DIVU    $8,$8,PMod
        GET     $8,rR
        SUB     $9,$9,1
        JMP     HorLp
HorEnd  BZ      $8,2F
        SET     $4,0
2H      ADD     $5,$5,1
        JMP     VerLp

PrintRes LDA    $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $5,0
3H      BZ      $5,4F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
4H      SL      $6,$5,3
        LDO     $8,$1,$6
        PUSHJ   $7,PrintUInt
        ADD     $5,$5,1
        CMP     $255,$5,$2
        BN      $255,3B
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        LDO     $8,Splits
        PUSHJ   $7,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $8,$4
        PUSHJ   $7,PrintUInt
        LDA     $255,End
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% InvMod17($0 = a in 1..16) -> $0 = a^(-1) mod 17 = a^15 mod 17
InvMod17 SET    $1,1
        SET     $2,15
1H      BZ      $2,2F
        AND     $3,$2,1
        BZ      $3,3F
        MULU    $1,$1,$0
        DIVU    $1,$1,PMod
        GET     $1,rR
3H      MULU    $0,$0,$0
        DIVU    $0,$0,PMod
        GET     $0,rR
        SRU     $2,$2,1
        JMP     1B
2H      SET     $0,$1
        POP     1,0

% CopyPoly($0 = src, $1 = dst)
CopyPoly SET    $2,0
1H      SL      $3,$2,3
        LDO     $4,$0,$3
        STO     $4,$1,$3
        ADD     $2,$2,1
        CMP     $255,$2,8
        BN      $255,1B
        POP     0,0

% NormPoly($0 = poly): trims leading zero coeffs (deg = -1 if zero poly!)
NormPoly LDO    $1,$0,0
1H      BN      $1,2F
        ADD     $2,$1,1
        SL      $2,$2,3
        LDO     $3,$0,$2
        BNZ     $3,2F
        SUB     $1,$1,1
        JMP     1B
2H      STO     $1,$0,0
        POP     0,0

% PolyDivMod($0=A, $1=B, $2=outQ, $3=outR) over F_17[x]
PolyDivMod GET  $4,rJ
        % Init Q = 0 (deg=-1), R = copy(A)
        NEG     $5,0,1
        STO     $5,$2,0
        SET     $6,0
        SET     $7,1
1H      SL      $8,$7,3
        STO     $6,$2,$8
        ADD     $7,$7,1
        CMP     $255,$7,8
        BN      $255,1B
        SET     $7,$0
        SET     $8,$3
        PUSHJ   $6,CopyPoly

        LDO     $5,$1,0         % degB
        ADD     $6,$5,1
        SL      $6,$6,3
        LDO     $8,$1,$6        % leadB
        PUSHJ   $7,InvMod17     % $7 = inv(leadB) mod 17

DivLp   LDO     $8,$3,0         % degR
        CMP     $255,$8,$5
        BN      $255,DivEnd
        SUB     $9,$8,$5        % shift = degR - degB
        ADD     $10,$8,1
        SL      $10,$10,3
        LDO     $11,$3,$10      % leadR
        MULU    $12,$11,$7
        DIVU    $12,$12,PMod
        GET     $12,rR          % qCoeff = leadR * inv(leadB) mod 17
        % Store Q[shift] = qCoeff, update degQ if needed
        ADD     $13,$9,1
        SL      $13,$13,3
        STO     $12,$2,$13
        LDO     $14,$2,0
        CMP     $255,$9,$14
        BNP     $255,2F
        STO     $9,$2,0
2H      % R[k + shift] = (R[k + shift] - qCoeff * B[k]) mod 17 for k=0..degB
        SET     $14,0
3H      CMP     $255,$14,$5
        BP      $255,4F
        ADD     $15,$14,1
        SL      $15,$15,3
        LDO     $16,$1,$15      % B[k]
        MULU    $16,$16,$12
        DIVU    $16,$16,PMod
        GET     $16,rR
        ADD     $17,$14,$9
        ADD     $17,$17,1
        SL      $17,$17,3
        LDO     $18,$3,$17
        ADD     $18,$18,PMod
        SUB     $18,$18,$16
        DIVU    $18,$18,PMod
        GET     $18,rR
        STO     $18,$3,$17
        ADD     $14,$14,1
        JMP     3B
4H      SET     $15,$3
        PUSHJ   $14,NormPoly
        JMP     DivLp
DivEnd  PUT     rJ,$4
        POP     0,0

% PolyMulMod($0=A, $1=B, $2=M): computes (A * B) mod M and stores result back into $0!
PolyMulMod GET  $3,rJ
        LDA     $4,TmpMul
        SET     $5,0
        SET     $6,0
1H      SL      $7,$6,3
        STO     $5,$4,$7
        ADD     $6,$6,1
        CMP     $255,$6,8
        BN      $255,1B

        LDO     $5,$0,0         % degA
        LDO     $6,$1,0         % degB
        ADD     $7,$5,$6
        STO     $7,$4,0         % deg(A*B) <= 6 (since degA,degB <= 3)
        SET     $8,0
2H      CMP     $255,$8,$5
        BP      $255,4F
        ADD     $9,$8,1
        SL      $9,$9,3
        LDO     $10,$0,$9       % A[i]
        SET     $11,0
3H      CMP     $255,$11,$6
        BP      $255,5F
        ADD     $12,$11,1
        SL      $12,$12,3
        LDO     $13,$1,$12      % B[j]
        MULU    $14,$10,$13
        ADD     $15,$8,$11
        ADD     $15,$15,1
        SL      $15,$15,3
        LDO     $16,$4,$15
        ADD     $16,$16,$14
        DIVU    $16,$16,PMod
        GET     $16,rR
        STO     $16,$4,$15
        ADD     $11,$11,1
        JMP     3B
5H      ADD     $8,$8,1
        JMP     2B
4H      SET     $9,$4
        PUSHJ   $8,NormPoly
        % Reduce TmpMul mod M -> TmpRem -> copy to $0
        LDA     $8,TmpQuo
        LDA     $9,TmpRem
        SET     $11,$4
        SET     $12,$2
        SET     $13,$8
        SET     $14,$9
        PUSHJ   $10,PolyDivMod
        SET     $11,$9
        SET     $12,$0
        PUSHJ   $10,CopyPoly
        PUT     rJ,$3
        POP     0,0

% PolyGCD($0=outG, $1=A, $2=B): monic GCD(A, B) over F_17[x]
PolyGCD GET     $3,rJ
        LDA     $4,TmpG1
        LDA     $5,TmpG2
        SET     $7,$1
        SET     $8,$4
        PUSHJ   $6,CopyPoly
        SET     $7,$2
        SET     $8,$5
        PUSHJ   $6,CopyPoly

GcdLp   LDO     $6,$5,0         % deg(G2)
        BN      $6,GcdFin       % G2 == 0 -> G1 is GCD!
        LDA     $7,TmpQuo
        LDA     $8,TmpRem
        SET     $10,$4
        SET     $11,$5
        SET     $12,$7
        SET     $13,$8
        PUSHJ   $9,PolyDivMod
        SET     $10,$5
        SET     $11,$4
        PUSHJ   $9,CopyPoly
        SET     $10,$8
        SET     $11,$5
        PUSHJ   $9,CopyPoly
        JMP     GcdLp

GcdFin  % Make G1 monic and copy to $0!
        LDO     $6,$4,0
        BN      $6,CopyOut
        ADD     $7,$6,1
        SL      $7,$7,3
        LDO     $9,$4,$7        % lead(G1)
        PUSHJ   $8,InvMod17     % $8 = inv
        SET     $9,0
1H      CMP     $255,$9,$6
        BP      $255,CopyOut
        ADD     $10,$9,1
        SL      $10,$10,3
        LDO     $11,$4,$10
        MULU    $11,$11,$8
        DIVU    $11,$11,PMod
        GET     $11,rR
        STO     $11,$4,$10
        ADD     $9,$9,1
        JMP     1B
CopyOut SET     $10,$4
        SET     $11,$0
        PUSHJ   $9,CopyPoly
        PUT     rJ,$3
        POP     0,0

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
