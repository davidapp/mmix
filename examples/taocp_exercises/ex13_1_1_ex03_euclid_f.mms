% TAOCP Vol. 1, Section 1.1 Exercise 3 [20]
% Algorithm F (Euclid's GCD without redundant swap/move steps):
%   F1: m <- m mod n; if m == 0 return n
%   F2: n <- n mod m; if n == 0 return m; goto F1
% Verifies gcd(1769,551)=29, gcd(2166,6099)=57, gcd(1071,462)=21.

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.1-3 [20] Euclid Alg F: gcd(1769,551)=",0
Mid1    BYTE    ", gcd(2166,6099)=",0
Mid2    BYTE    ", gcd(1071,462)=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Pairs   OCTA    1769,551, 2166,6099, 1071,462

        LOC     #100
Main    LDA     $0,Pairs
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $2,$0,0
        LDO     $3,$0,8
        PUSHJ   $1,EuclidF
        SET     $2,$1
        PUSHJ   $1,PrintUInt

        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        LDO     $2,$0,16
        LDO     $3,$0,24
        PUSHJ   $1,EuclidF
        SET     $2,$1
        PUSHJ   $1,PrintUInt

        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        LDO     $2,$0,32
        LDO     $3,$0,40
        PUSHJ   $1,EuclidF
        SET     $2,$1
        PUSHJ   $1,PrintUInt

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% EuclidF($0 = m, $1 = n) -> $0 = gcd(m, n) without swapping registers
EuclidF PUT     rD,0
F1      DIVU    $2,$0,$1
        GET     $0,rR           % m <- m mod n
        BNZ     $0,F2
        SET     $0,$1           % return n
        POP     1,0
F2      DIVU    $2,$1,$0
        GET     $1,rR           % n <- n mod m
        PBNZ    $1,F1
        POP     1,0             % return m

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
