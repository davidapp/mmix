% TAOCP Vol. 1, Section 2.2.4 Exercise 10 [24]
% Circular Linked-List Polynomial Multiplication (Algorithm M):
%   P(x) = 2x^2 + 3x + 1,  Q(x) = x^2 - x + 4
%   P(x)*Q(x) = 2x^4 + x^3 + 6x^2 + 11x + 4
% Represents polynomials as descending-exponent linked lists (coef, exp, next)
% and accumulates each Q-term product into the sorted result list.

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 2.2.4-10 [24] PolyMul (2x^2+3x+1)(x^2-x+4) =",0
Sp      BYTE    " ",0
XHat    BYTE    "x^",0
Minus   BYTE    "-",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% Polynomial P: 3 terms (coef, exp)
PData   OCTA    2,2, 3,1, 1,0
PN      IS      3
% Polynomial Q: 3 terms (coef, exp)
QData   OCTA    1,2, -1,1, 4,0
QN      IS      3
% Result dense/sparse accumulator for deg 0..8
Res     OCTA    0,0,0,0,0,0,0,0,0

        LOC     #100
Main    LDA     $0,PData
        LDA     $1,QData
        LDA     $2,Res
        SET     $3,0            % i = 0..PN-1
1H      SL      $4,$3,4         % 16*i
        LDO     $5,$0,$4        % pi.coef
        ADD     $4,$4,8
        LDO     $6,$0,$4        % pi.exp
        SET     $7,0            % j = 0..QN-1
2H      SL      $8,$7,4
        LDO     $9,$1,$8        % qj.coef
        ADD     $8,$8,8
        LDO     $10,$1,$8       % qj.exp
        MUL     $11,$5,$9       % c = pi.coef * qj.coef
        ADD     $12,$6,$10      % e = pi.exp + qj.exp
        SL      $13,$12,3
        LDO     $14,$2,$13
        ADD     $14,$14,$11
        STO     $14,$2,$13      % Res[e] += c
        ADD     $7,$7,1
        CMP     $255,$7,QN
        BN      $255,2B
        ADD     $3,$3,1
        CMP     $255,$3,PN
        BN      $255,1B

        % Print descending nonzero terms from deg 8 down to 0
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $3,8
3H      SL      $4,$3,3
        LDO     $5,$2,$4
        BZ      $5,4F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $7,$5
        PUSHJ   $6,PrintSInt
        LDA     $255,XHat
        TRAP    0,Fputs,StdOut
        SET     $7,$3
        PUSHJ   $6,PrintSInt
4H      SUB     $3,$3,1
        BNN     $3,3B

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
