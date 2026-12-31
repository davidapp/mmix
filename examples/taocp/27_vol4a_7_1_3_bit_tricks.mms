% TAOCP Vol. 4A, Section 7.1.3 - Bitwise Tricks & MMIX Bit-Matrix Ops
% Showcases Knuth's signature Vol. 4A MMIX bitwise instructions:
%   MOR  - 8x8 boolean matrix multiply (here reverses bits in every byte!)
%   MXOR - 8x8 GF(2) matrix multiply
%   SADD - sideways add (popcount of $Y & ~$Z)
%   BDIF - 8-lane unsigned saturating byte subtraction
%   x & -x / x & (x-1) - TAOCP Vol. 4A lowest-set-bit isolation

        LOC     Data_Segment
        GREG    @
MatA    OCTA    #0123456789abcdef
RevMat  OCTA    #0102040810204080 % anti-diagonal bit-reversal 8x8 matrix
IdMat   OCTA    #8040201008040201 % 8x8 identity bit matrix
VecY    OCTA    #1020304050607080
VecZ    OCTA    #0525104060208010
L1      BYTE    "MatA          = #",0
L2      BYTE    "MOR(Rev,MatA) = #",0
L3      BYTE    "MXOR(Id,MatA) = #",0
L4      BYTE    "BDIF(Y,Z)     = #",0
L5      BYTE    "SADD(MatA,0)  = #",0
L6      BYTE    "LSB(VecZ)     = #",0
        GREG    @
HexDig  BYTE    "0123456789abcdef"
NL      BYTE    10,0
HexBuf  LOC     @+24

        LOC     #100
Main    LDO     $0,MatA
        LDO     $1,RevMat
        LDO     $2,IdMat
        MOR     $3,$1,$0        % reverse all 8 bits inside each byte of MatA!
        MXOR    $4,$2,$0        % identity GF(2) product == MatA
        LDO     $5,VecY
        LDO     $6,VecZ
        BDIF    $7,$5,$6        % #0b00200000400070
        SADD    $8,$0,0         % popcount(0x0123456789abcdef) = 32 (#20)
        NEG     $9,0,$6         % -VecZ
        AND     $9,$6,$9        % VecZ & -VecZ = #0000000000000010 (lowest set bit!)

        LDA     $255,L1; TRAP 0,Fputs,StdOut
        SET     $11,$0; PUSHJ $10,PrintHex64

        LDA     $255,L2; TRAP 0,Fputs,StdOut
        SET     $11,$3; PUSHJ $10,PrintHex64

        LDA     $255,L3; TRAP 0,Fputs,StdOut
        SET     $11,$4; PUSHJ $10,PrintHex64

        LDA     $255,L4; TRAP 0,Fputs,StdOut
        SET     $11,$7; PUSHJ $10,PrintHex64

        LDA     $255,L5; TRAP 0,Fputs,StdOut
        SET     $11,$8; PUSHJ $10,PrintHex64

        LDA     $255,L6; TRAP 0,Fputs,StdOut
        SET     $11,$9; PUSHJ $10,PrintHex64

        SET     $255,0
        TRAP    0,Halt,0

PrintHex64 LDA  $1,HexBuf
        LDA     $2,HexDig
        SET     $3,15
1H      AND     $4,$0,#f
        LDBU    $5,$2,$4
        STBU    $5,$1,$3
        SRU     $0,$0,4
        SUB     $3,$3,1
        PBNN    $3,1B
        SET     $4,10; STBU $4,$1,16
        SET     $4,0; STBU $4,$1,17
        SET     $255,$1
        TRAP    0,Fputs,StdOut
        POP     0,0
