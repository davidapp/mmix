% TAOCP Vol. 2, Section 4.6.4 - Horner's Rule & Simultaneous Derivative
% Evaluates P(x) = 2x^4 - 3x^3 + 5x^2 - 7x + 11 and P'(x) simultaneously in O(n)
% additions & multiplications using Knuth's double-Horner recurrence:
%   dp <- dp * x + p;  p <- p * x + a_k
% Verifies: P(5) = 976, P'(5) = 818;   P(-2) = 101, P'(-2) = -127.

        LOC     Data_Segment
        GREG    @
Deg     IS      4
Coefs   OCTA    2,-3,5,-7,11
S1      BYTE    "4.6.4 Horner P(5)=",0
S2      BYTE    ", P'(5)=",0
S3      BYTE    "; P(-2)=",0
S4      BYTE    ", P'(-2)=",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    % Evaluate at x = 5 -> (p=976, dp=818)
        LDA     $255,S1; TRAP 0,Fputs,StdOut
        LDA     $1,Coefs; SET $2,Deg; SET $3,5
        PUSHJ   $0,Horner2      % POP 2,0: $0 <- dp, $1 <- p
        SET     $3,$1; PUSHJ $2,PrintInt
        LDA     $255,S2; TRAP 0,Fputs,StdOut
        SET     $3,$0; PUSHJ $2,PrintInt

        % Evaluate at x = -2 -> (p=101, dp=-127)
        LDA     $255,S3; TRAP 0,Fputs,StdOut
        LDA     $1,Coefs; SET $2,Deg; NEG $3,0,2
        PUSHJ   $0,Horner2
        SET     $3,$1; PUSHJ $2,PrintInt
        LDA     $255,S4; TRAP 0,Fputs,StdOut
        SET     $3,$0; PUSHJ $2,PrintInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% Horner2($0=coefs, $1=deg, $2=x) -> returns ($0=P(x), $1=P'(x)) via POP 2,0
Horner2 SET     $3,0            % p  = 0
        SET     $4,0            % dp = 0
        SET     $5,0            % i  = 0..deg
HLp     CMP     $255,$5,$1
        BP      $255,HDone
        MUL     $4,$4,$2        % dp <- dp * x + p
        ADD     $4,$4,$3
        SLU     $6,$5,3
        LDO     $7,$0,$6        % a_i
        MUL     $3,$3,$2        % p <- p * x + a_i
        ADD     $3,$3,$7
        ADDU    $5,$5,1
        JMP     HLp
HDone   SET     $0,$3
        SET     $1,$4
        POP     2,0

PrintInt PUT    rD,0
        LDA     $1,NumBuf+30
        SET     $2,0; STBU $2,$1,1
        SET     $4,0
        PBNN    $0,1F
        SET     $4,1; NEG $0,0,$0
1H      DIVU    $0,$0,10
        GET     $3,rR; ADDU $3,$3,'0'
        STBU    $3,$1,0; SUBU $1,$1,1
        PBNZ    $0,1B
        BZ      $4,2F
        SET     $3,'-'; STBU $3,$1,0; SUBU $1,$1,1
2H      ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
