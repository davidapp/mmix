% TAOCP Vol. 2, Section 4.5.2 - Algorithm B (Stein's Binary GCD)
% Computes greatest common divisor using ONLY shifts, parity tests, and subtraction
% (zero division instructions!). Runs Knuth's exact textbook example:
%   gcd(40902, 24140) = 34   and   gcd(27182818, 31415926) = 2.

        LOC     Data_Segment
        GREG    @
N1a     OCTA    40902
N1b     OCTA    24140
N2a     OCTA    27182818
N2b     OCTA    31415926
S1      BYTE    "TAOCP 4.5.2B binary_gcd(40902, 24140)       = ",0
S2      BYTE    "TAOCP 4.5.2B binary_gcd(27182818, 31415926) = ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $255,S1; TRAP 0,Fputs,StdOut
        LDO     $1,N1a
        LDO     $2,N1b
        PUSHJ   $0,BinGcd
        SET     $2,$0
        PUSHJ   $1,PrintUInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        LDA     $255,S2; TRAP 0,Fputs,StdOut
        LDO     $1,N2a
        LDO     $2,N2b
        PUSHJ   $0,BinGcd
        SET     $2,$0
        PUSHJ   $1,PrintUInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% --- TAOCP Algorithm 4.5.2B: BinGcd($0=u, $1=v) -> returns gcd in $0 ---
% k=$2, t=$3
BinGcd  SET     $2,0            % B1: find power of 2 dividing both u and v
B1      OR      $4,$0,$1
        BOD     $4,B2           % stop when either u or v is odd
        SRU     $0,$0,1
        SRU     $1,$1,1
        ADDU    $2,$2,1
        JMP     B1

B2      BOD     $0,B2Neg        % if u is odd, t <- -v
        SET     $3,$0           % else t <- u
        JMP     B4
B2Neg   NEG     $3,0,$1         % t <- -v

B3      SR      $3,$3,1         % B3: halve t (arithmetic right shift preserves sign!)
B4      BEV     $3,B3           % B4: if t is even, keep halving
        BN      $3,B5Neg        % B5: if t > 0 then u <- t else v <- -t
        SET     $0,$3
        JMP     B6
B5Neg   NEG     $1,0,$3
B6      SUB     $3,$0,$1        % B6: t <- u - v
        PBNZ    $3,B3           % repeat while t != 0
        SLU     $0,$0,$2        % result = u * 2^k
        POP     1,0

PrintUInt PUT   rD,0
        LDA     $1,NumBuf+30
        SET     $2,0; STBU $2,$1,1
1H      DIVU    $0,$0,10
        GET     $3,rR; ADDU $3,$3,'0'
        STBU    $3,$1,0; SUBU $1,$1,1
        PBNZ    $0,1B
        ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
