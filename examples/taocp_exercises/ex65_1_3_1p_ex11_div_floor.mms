% TAOCP Vol. 1 Fasc. 1, Section 1.3.1' Exercise 11 [15]
% Signed Floor Division (DIV) vs 128-Bit Unsigned Division (DIVU with rD):
%   In MMIX, signed DIV rounds toward -infinity (floor):
%     (-17) DIV 5 = -4, rR = +3   (check: (-4)*5 + 3 = -17)
%     17 DIV (-5) = -4, rR = -3   (check: (-4)*(-5) + (-3) = 17)
%   Unsigned DIVU computes (rD * 2^64 + y) / z:
%     with rD = 1, y = 0, z = 10 -> q = 2^64 / 10 = 1844674407370955161, r = 6!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.1'-11 [15] DIV floor: (-17)/5=",0
RemS    BYTE    " r=",0
Mid1    BYTE    ", 17/(-5)=",0
Mid2    BYTE    " | DIVU(2^64/10)=",0
Minus   BYTE    "-",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    NEG     $0,0,17
        DIV     $1,$0,5         % q1 = -4
        GET     $2,rR           % r1 = +3

        SET     $3,17
        NEG     $4,0,5
        DIV     $5,$3,$4        % q2 = -4
        GET     $6,rR           % r2 = -3

        PUT     rD,1            % dividend = 1 * 2^64 + 0
        SET     $7,0
        DIVU    $8,$7,10        % q3 = 1844674407370955161
        GET     $9,rR           % r3 = 6

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $11,$1
        PUSHJ   $10,PrintSInt
        LDA     $255,RemS
        TRAP    0,Fputs,StdOut
        SET     $11,$2
        PUSHJ   $10,PrintSInt

        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        SET     $11,$5
        PUSHJ   $10,PrintSInt
        LDA     $255,RemS
        TRAP    0,Fputs,StdOut
        SET     $11,$6
        PUSHJ   $10,PrintSInt

        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        SET     $11,$8
        PUSHJ   $10,PrintUInt
        LDA     $255,RemS
        TRAP    0,Fputs,StdOut
        SET     $11,$9
        PUSHJ   $10,PrintUInt

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

PrintSInt BNN   $0,1F
        NEG     $0,0,$0
        LDA     $255,Minus
        TRAP    0,Fputs,StdOut
1H      JMP     PrintUInt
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
