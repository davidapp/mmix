% TAOCP Vol. 1 Fasc. 1, Section 1.3.1' Exercise 15 [15]
% Compute x^13 in minimal multiplications (5 MULs via addition chain 1,2,3,6,12,13).
% Verifies 3^13 = 1594323 and 5^13 = 1220703125.

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.1'-15 [15] x^13 in 5 MULs: 3^13=",0
Mid     BYTE    ", 5^13=",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $1,3
        PUSHJ   $0,Pow13
        SET     $1,$0
        PUSHJ   $0,PrintUInt

        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        SET     $1,5
        PUSHJ   $0,Pow13
        SET     $1,$0
        PUSHJ   $0,PrintUInt

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% Pow13($0 = x) -> $0 = x^13 using exactly 5 MUL instructions
Pow13   MUL     $1,$0,$0        % $1 = x^2
        MUL     $1,$1,$0        % $1 = x^3
        MUL     $1,$1,$1        % $1 = x^6
        MUL     $1,$1,$1        % $1 = x^12
        MUL     $0,$1,$0        % $0 = x^13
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
