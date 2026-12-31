% TAOCP Vol. 1 Fasc. 1, Section 1.3.1' Exercise 21 [17]
% Sideways Addition (Popcount) and Hamming Distance via MMIX SADD instruction,
% cross-checked against parallel SWAR bit-folding.

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.1'-21 [17] SADD popcnt=",0
Mid1    BYTE    " (SWAR=",0
Mid2    BYTE    "), HammingDist=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
WordA   OCTA    #0123456789ABCDEF
WordB   OCTA    #FEDCBA9876543210
Mask1   OCTA    #5555555555555555
Mask2   OCTA    #3333333333333333
Mask4   OCTA    #0F0F0F0F0F0F0F0F
Mult1   OCTA    #0101010101010101

        LOC     #100
Main    LDOU    $0,WordA
        LDOU    $1,WordB
        SADD    $2,$0,0         % popcount(WordA) = 32
        XOR     $3,$0,$1        % diff bits (all 64 bits differ for A vs ~A = #FFFF...)
        SADD    $4,$3,0         % HammingDist(WordA, WordB) = 64

        % Cross-check popcount(WordA) with SWAR
        SET     $6,$0
        PUSHJ   $5,SwarPop
        SET     $3,$5           % $3 = SWAR popcount = 32

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $6,$2
        PUSHJ   $5,PrintUInt
        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        SET     $6,$3
        PUSHJ   $5,PrintUInt
        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        SET     $6,$4
        PUSHJ   $5,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% SwarPop($0 = x) -> $0 = popcount(x)
SwarPop LDOU    $1,Mask1
        SRU     $2,$0,1
        AND     $2,$2,$1
        SUBU    $0,$0,$2
        LDOU    $1,Mask2
        SRU     $2,$0,2
        AND     $0,$0,$1
        AND     $2,$2,$1
        ADDU    $0,$0,$2
        LDOU    $1,Mask4
        SRU     $2,$0,4
        ADDU    $0,$0,$2
        AND     $0,$0,$1
        LDOU    $1,Mult1
        MULU    $0,$0,$1
        SRU     $0,$0,56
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
