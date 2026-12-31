% TAOCP Vol. 1 Fasc. 1, Section 1.3.1' Exercise 19 [20]
% Multi-Lane Saturating Arithmetic (WDIF / TDIF / ODIF):
%   WDIF: 4 independent 16-bit unsigned lanes clamped at 0
%   TDIF: 2 independent 32-bit unsigned lanes clamped at 0
%   ODIF: 1 64-bit unsigned saturating difference max(0, y - z)
%   Demonstrates saturating wyde addition via WDIF(max, WDIF(max-a, b))!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.1'-19 [20] WDIF=#",0
M1      BYTE    ", TDIF=#",0
M2      BYTE    ", ODIF=",0
NL      BYTE    10,0
HexDig  BYTE    "0123456789ABCDEF"
HexBuf  LOC     @+24
NumBuf  LOC     @+32
        LOC     (@+7)&-8
WA      OCTA    #10000050FFFF0005
WB      OCTA    #0500009000FF0005   % WDIF = #0B00_0000_FF00_0000
TA      OCTA    #0000100000000020
TB      OCTA    #0000030000000050   % TDIF = #00000D00_00000000
OA      OCTA    100
OB      OCTA    250                 % ODIF(100,250)=0, ODIF(250,100)=150

        LOC     #100
Main    LDOU    $0,WA
        LDOU    $1,WB
        WDIF    $2,$0,$1

        LDOU    $0,TA
        LDOU    $1,TB
        TDIF    $3,$0,$1

        LDOU    $0,OA
        LDOU    $1,OB
        ODIF    $4,$0,$1        % 0
        ODIF    $5,$1,$0        % 150
        ADD     $4,$4,$5        % 150

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $7,$2
        SET     $8,16
        PUSHJ   $6,PrintHex
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $7,$3
        SET     $8,16
        PUSHJ   $6,PrintHex
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $7,$4
        PUSHJ   $6,PrintUInt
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
