% TAOCP Vol. 4A, Section 7.1.3 Exercise 10 [20]
% SWAR Parallel Zero-Byte Detection & Fast strlen via MMIX BDIF:
%   Loads 8 bytes at a time into an octa w; computes z = BDIF(#0101010101010101, w).
%   Byte i of z is #01 iff byte i of w is #00, else #00!
%   Verifies exact lengths of 4 strings of lengths 0, 5, 13, 27!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.1.3-10 [20] SWAR BDIF strlen (0,5,13,27):",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Ones    OCTA    #0101010101010101
S0      BYTE    0,0,0,0,0,0,0,0
S1      BYTE    "MMIX!",0,0,0
S2      BYTE    "Donald Knuth!",0,0,0
S3      BYTE    "The Art of Computer Program",0,0,0,0,0

        LOC     #100
Main    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut

        LDA     $1,S0
        PUSHJ   $0,SwarStrlen
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $1,$0
        PUSHJ   $0,PrintUInt

        LDA     $1,S1
        PUSHJ   $0,SwarStrlen
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $1,$0
        PUSHJ   $0,PrintUInt

        LDA     $1,S2
        PUSHJ   $0,SwarStrlen
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $1,$0
        PUSHJ   $0,PrintUInt

        LDA     $1,S3
        PUSHJ   $0,SwarStrlen
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $1,$0
        PUSHJ   $0,PrintUInt

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% SwarStrlen($0 = aligned ptr) -> $0 = string length using 8-byte BDIF chunks
SwarStrlen LDOU $1,Ones
        SET     $2,$0           % p = start
1H      LDOU    $3,$2,0         % load 8 bytes big-endian
        BDIF    $4,$1,$3        % byte is #01 iff original byte == 0
        BNZ     $4,2F           % found NUL in this octa!
        ADDU    $2,$2,8
        JMP     1B
2H      % Locate first #01 byte from MSB (byte 0) to LSB (byte 7)
        SET     $5,56
3H      SRU     $6,$4,$5
        AND     $6,$6,#FF
        BNZ     $6,4F
        ADDU    $2,$2,1
        SUB     $5,$5,8
        JMP     3B
4H      SUBU    $0,$2,$0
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
