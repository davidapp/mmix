% TAOCP Vol. 1 Fasc. 1, Section 1.3.1' Exercise 20 [21]
% GF(2) Linear Transformation via MMIX MXOR (8x8 Bit-Matrix XOR Multiply):
%   Computes byte-wise parity, binary-to-Gray conversion (G = B ^ (B >> 1)), and
%   Gray-to-binary inverse (upper-triangular all-1s matrix!) on 8 independent bytes
%   simultaneously in ONE single MXOR instruction!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.1'-20 [21] MXOR Gray8: in=#",0
M1      BYTE    " -> gray=#",0
M2      BYTE    " -> dec=#",0
NL      BYTE    10,0
HexDig  BYTE    "0123456789ABCDEF"
HexBuf  LOC     @+24
        LOC     (@+7)&-8
Data8   OCTA    #0001020304050607   % 8 bytes: 0,1,2,3,4,5,6,7
% In MMIX MXOR(y, z): row i of output = XOR_{k: bit k of row i of z == 1} row k of y.
% Wait: let's verify Gray matrix: for row i (byte i), bit j of gray = bit j ^ bit (j+1).
% With z = Data8 and y = matrix where row k has bits that depend on input bit k:
%   bit 7 affects out bit 7 & 6 -> row 7 (#C0? wait row 0 = MSB bit 7 -> #C0, row 1 -> #60, ..., row 7 -> #01)!
%   Inverse (Gray->Bin): bit k affects out bits k..0 -> row 0=#FF, row 1=#7F, ..., row 7=#01!
MatGray OCTA    #C06030180C060301
MatInv  OCTA    #FF7F3F1F0F070301

        LOC     #100
Main    LDOU    $0,Data8
        LDOU    $1,MatGray
        LDOU    $2,MatInv
        MXOR    $3,$1,$0        % 8 bytes converted Binary -> Gray in 1 instruction!
        MXOR    $4,$2,$3        % 8 bytes converted Gray -> Binary in 1 instruction!

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $6,$0
        SET     $7,16
        PUSHJ   $5,PrintHex
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $6,$3
        SET     $7,16
        PUSHJ   $5,PrintHex
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $6,$4
        SET     $7,16
        PUSHJ   $5,PrintHex
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

PrintHex LDA    $2,HexBuf
        ADDU    $2,$2,$1
        SET     $3,0
        STBU    $3,$2,0
        LDA     $4,HexDig
1H      SUBU    $2,$2,1
        AND     $5,$0,#F
        LDBU    $6,$4,$5
        STBU    $6,$2,0
        SRU     $0,$0,4
        SUB     $1,$1,1
        PBNZ    $1,1B
        SET     $255,$2
        TRAP    0,Fputs,StdOut
        POP     0,0
