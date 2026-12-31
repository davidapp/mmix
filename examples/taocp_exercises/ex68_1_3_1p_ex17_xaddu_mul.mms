% TAOCP Vol. 1 Fasc. 1, Section 1.3.1' Exercise 17 [19]
% Zero-MUL Constant Multiplication using MMIX 2ADDU/4ADDU/8ADDU/16ADDU:
%   Computes 10*x, 25*x, 100*x, 1000*x for x = 12345 using ONLY scaled-add & shift (1v each vs 10v MUL!):
%     5x = 4ADDU x,x; 10x = 2ADDU 5x,0; 25x = 4ADDU 5x,5x; 100x = 4ADDU 25x,0;
%     125x = 4ADDU 25x,25x; 1000x = 8ADDU 125x,0!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.1'-17 [19] Zero-MUL x=12345: 10x=",0
M1      BYTE    ", 25x=",0
M2      BYTE    ", 100x=",0
M3      BYTE    ", 1000x=",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    SET     $0,12345
        4ADDU   $1,$0,$0        % 5x
        2ADDU   $2,$1,0         % 10x = 123450
        4ADDU   $3,$1,$1        % 25x = 308625
        4ADDU   $4,$3,0         % 100x = 1234500
        4ADDU   $5,$3,$3        % 125x
        8ADDU   $6,$5,0         % 1000x = 12345000

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $8,$2
        PUSHJ   $7,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $8,$3
        PUSHJ   $7,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $8,$4
        PUSHJ   $7,PrintUInt
        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        SET     $8,$6
        PUSHJ   $7,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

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
