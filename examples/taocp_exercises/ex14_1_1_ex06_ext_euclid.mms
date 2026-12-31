% TAOCP Vol. 1, Section 1.2.1 Algorithm E / Ex 1.1-6 [21]
% Extended Euclidean Algorithm computing signed Bezout coefficients (a, b, d)
% such that a*m + b*n = d = gcd(m, n), plus exact arithmetic verification:
%   1769 * 5 + 551 * (-16) = 29, and 240 * (-9) + 46 * 47 = 2.

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.1-6 [21] ExtEuclid: 1769*(",0
Mul1    BYTE    ") + 551*(",0
Eq1     BYTE    ") = ",0
Mid     BYTE    "; 240*(",0
Mul2    BYTE    ") + 46*(",0
Minus   BYTE    "-",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
OutA    OCTA    0
OutB    OCTA    0
OutD    OCTA    0
Vals    OCTA    1769,551, 240,46

        LOC     #100
Main    LDA     $0,Vals
        LDO     $2,$0,0
        LDO     $3,$0,8
        PUSHJ   $1,ExtGcd
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $2,OutA
        PUSHJ   $1,PrintSInt
        LDA     $255,Mul1
        TRAP    0,Fputs,StdOut
        LDO     $2,OutB
        PUSHJ   $1,PrintSInt
        LDA     $255,Eq1
        TRAP    0,Fputs,StdOut
        LDO     $2,OutD
        PUSHJ   $1,PrintSInt

        LDO     $2,$0,16
        LDO     $3,$0,24
        PUSHJ   $1,ExtGcd
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        LDO     $2,OutA
        PUSHJ   $1,PrintSInt
        LDA     $255,Mul2
        TRAP    0,Fputs,StdOut
        LDO     $2,OutB
        PUSHJ   $1,PrintSInt
        LDA     $255,Eq1
        TRAP    0,Fputs,StdOut
        LDO     $2,OutD
        PUSHJ   $1,PrintSInt

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% ExtGcd($0 = m, $1 = n) -> stores (a, b, d) in OutA, OutB, OutD (TAOCP 1.2.1E invariant)
ExtGcd  SET     $2,1            % a' = 1
        SET     $3,0            % a  = 0
        SET     $4,0            % b' = 0
        SET     $5,1            % b  = 1
        SET     $6,$0           % c  = m (a'*m + b'*n = m)
        SET     $7,$1           % d  = n (a*m  + b*n  = n)
1H      DIV     $8,$6,$7        % q = c / d
        GET     $9,rR           % r = c mod d
        BZ      $9,2F
        SET     $6,$7           % c = d
        SET     $7,$9           % d = r
        SET     $10,$2          % t = a'
        SET     $2,$3           % a' = a
        MUL     $11,$8,$3
        SUB     $3,$10,$11      % a = t - q*a
        SET     $10,$4          % t = b'
        SET     $4,$5           % b' = b
        MUL     $11,$8,$5
        SUB     $5,$10,$11      % b = t - q*b
        JMP     1B
2H      STO     $3,OutA
        STO     $5,OutB
        STO     $7,OutD
        POP     0,0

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
