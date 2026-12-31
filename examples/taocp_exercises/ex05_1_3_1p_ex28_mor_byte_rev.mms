% TAOCP Vol. 1 Fasc. 1, Section 1.3.1' Exercise 28 [22]
% Byte-Swap (Endian Reversal) and Bit-Reversal in O(1) using MMIX MOR!
% In MMIX, MOR x,y,z computes the Boolean matrix product (z^T * y^T)^T = y * z?
% Specifically, row i of MOR(y,z) is OR_{k: bit k of row i of z is 1} (row k of y).
% Thus anti-diagonal z = #0102040810204080 reverses the 8 bytes of y in ONE instruction,
% and anti-diagonal on the left reverses the 8 bits inside every byte in ONE instruction!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.1'-28 [22] MOR bswap=#",0
Mid     BYTE    ", bitrev(#B4)=#",0
NL      BYTE    10,0
HexDig  BYTE    "0123456789ABCDEF"
HexBuf  LOC     @+24
        LOC     (@+7)&-8
Sample  OCTA    #0123456789ABCDEF
AntiD   OCTA    #0102040810204080   % 8x8 anti-diagonal permutation matrix

        LOC     #100
Main    LDOU    $0,Sample
        LDOU    $1,AntiD
        MOR     $2,$0,$1        % single-instruction 64-bit byte swap!
        SET     $3,#B4          % 1011_0100 -> bit-reverse = 0010_1101 = #2D
        MOR     $4,$1,$3        % bit-reverse inside byte 0 (row 7 of AntiD is #80 -> wait: test!)

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $6,$2
        SET     $7,16
        PUSHJ   $5,PrintHex

        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        % Bit-reverse byte #B4: place #B4 in all 8 bytes or in row 7 (byte 0 = LSB):
        % For MOR(AntiD, z): row i of output picks bit j of row i of z -> selects row j of AntiD.
        % For z = #B4 (only byte 7 = LSB row 7 is #B4): output row 7 gets reversed bits of #B4!
        AND     $6,$4,#FF
        SET     $7,2
        PUSHJ   $5,PrintHex

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% PrintHex($0 = value, $1 = digits)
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
