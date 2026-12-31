% TAOCP Vol. 1 Fasc. 1, Section 1.3.1' Exercise 18 [20]
% Bitwise Multiplexer (MUX with rM): x = (y & rM) | (z & ~rM).
%   1) Channel blend: merge high/low nibbles of A=#F0F0F0F0F0F0F0F0 and B=#123456789ABCDEF0
%      with mask #0F0F0F0F0F0F0F0F -> #1030507090B0D0F0!
%   2) Byte-field splice: inject 16-bit tag #CAFE into bits [31..16] of #1122334455667788!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.1'-18 [20] MUX(rM): blend=#",0
Mid     BYTE    ", splice=#",0
NL      BYTE    10,0
HexDig  BYTE    "0123456789ABCDEF"
HexBuf  LOC     @+24
        LOC     (@+7)&-8
WordA   OCTA    #F0F0F0F0F0F0F0F0
WordB   OCTA    #123456789ABCDEF0
MaskNib OCTA    #0F0F0F0F0F0F0F0F
BaseW   OCTA    #1122334455667788
TagW    OCTA    #00000000CAFE0000
MaskTag OCTA    #00000000FFFF0000

        LOC     #100
Main    LDOU    $0,MaskNib
        PUT     rM,$0
        LDOU    $1,WordA
        LDOU    $2,WordB
        MUX     $3,$1,$2        % (A & #0F..) | (B & #F0..) = #1030507090B0D0F0

        LDOU    $0,MaskTag
        PUT     rM,$0
        LDOU    $1,TagW
        LDOU    $2,BaseW
        MUX     $4,$1,$2        % #11223344CAFE7788

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $6,$3
        SET     $7,16
        PUSHJ   $5,PrintHex
        LDA     $255,Mid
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
