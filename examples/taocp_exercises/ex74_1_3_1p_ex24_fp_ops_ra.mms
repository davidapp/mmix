% TAOCP Vol. 1 Fasc. 1, Section 1.3.1' Exercise 24 [24]
% IEEE-754 Special Instructions (FSQRT, FREM, FINT, FLOT, FIX) & rA Exception Flags!
%   1) FLOT 144 -> FSQRT -> FIX = 12
%   2) FREM(17.5, 5.0) = -2.5 (IEEE round-to-nearest quotient 4 -> 17.5 - 4*5 = -2.5; FIX(2*r) = -5!)
%   3) FINT ROUND_UP(2.25) -> FIX = 3
%   4) Trigger Z (div-by-zero 1.0/0.0) & I (invalid 0.0/0.0) flags in rA without trap enable!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.1'-24 [24] FP Ops: sqrt(144)=",0
M1      BYTE    ", 2*FREM(17.5,5)=",0
M2      BYTE    ", ceil(2.25)=",0
M3      BYTE    ", rA_flags=#",0
Minus   BYTE    "-",0
NL      BYTE    10,0
HexDig  BYTE    "0123456789ABCDEF"
HexBuf  LOC     @+24
NumBuf  LOC     @+32
        LOC     (@+7)&-8
F17_5   OCTA    #4031800000000000   % 17.5
F5_0    OCTA    #4014000000000000   % 5.0
F2_0    OCTA    #4000000000000000   % 2.0
F2_25   OCTA    #4002000000000000   % 2.25
F1_0    OCTA    #3FF0000000000000   % 1.0
F0_0    OCTA    #0000000000000000   % 0.0

        LOC     #100
Main    PUT     rA,0
        % 1) sqrt(144) = 12
        FLOT    $0,144
        FSQRT   $0,$0
        FIX     $1,$0           % $1 = 12

        % 2) FREM(17.5, 5.0) = -2.5 -> * 2.0 -> FIX = -5
        LDOU    $2,F17_5
        LDOU    $3,F5_0
        FREM    $4,$2,$3        % -2.5
        LDOU    $5,F2_0
        FMUL    $4,$4,$5        % -5.0
        FIX     $2,$4           % $2 = -5

        % 3) FINT with explicit ROUND_UP (Y = 2) on 2.25 -> 3.0 -> FIX = 3
        LDOU    $3,F2_25
        FINT    $3,2,$3         % ROUND_UP(2.25) = 3.0
        FIX     $3,$3           % $3 = 3

        % 4) Clear rA, trigger Z (bit 1 = #02) and I (bit 4 = #10) -> rA & #FF == #12
        PUT     rA,0
        LDOU    $4,F1_0
        LDOU    $5,F0_0
        FDIV    $6,$4,$5        % 1.0 / 0.0 -> sets Z (#02)
        FDIV    $7,$5,$5        % 0.0 / 0.0 -> sets I (#10)
        GET     $4,rA
        AND     $4,$4,#FF       % #12

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $6,$1
        PUSHJ   $5,PrintSInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $6,$2
        PUSHJ   $5,PrintSInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $6,$3
        PUSHJ   $5,PrintSInt
        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        SET     $6,$4
        SET     $7,2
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

PrintSInt BNN   $0,1F
        NEG     $0,0,$0
        LDA     $255,Minus
        TRAP    0,Fputs,StdOut
1H      PUT     rD,0
        LDA     $1,NumBuf+30
        SET     $2,0
        STBU    $2,$1,1
2H      DIVU    $0,$0,10
        GET     $3,rR
        ADDU    $3,$3,'0'
        STBU    $3,$1,0
        SUBU    $1,$1,1
        PBNZ    $0,2B
        ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
