% TAOCP Vol. 1 Fasc. 1, Section 1.3.1' Exercise 14 [18]
% Exact 128-Bit Unsigned Multiply-Accumulate (a*b + c*d) via MULU, rH, and CMPU Carry:
%   a = #FEDCBA9876543210, b = #1000000000000001
%   c = #8000000000000000, d = #0000000000000003
%   Verifies exact 128-bit sum HI:LO in hexadecimal with carry detection!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.1'-14 [18] 128-bit MULU+Carry: #",0
Colon   BYTE    ":",0
NL      BYTE    10,0
HexDig  BYTE    "0123456789ABCDEF"
HexBuf  LOC     @+24
        LOC     (@+7)&-8
ValA    OCTA    #FEDCBA9876543210
ValB    OCTA    #1000000000000001
ValC    OCTA    #8000000000000000
ValD    OCTA    #0000000000000003

        LOC     #100
Main    LDOU    $0,ValA
        LDOU    $1,ValB
        MULU    $2,$0,$1        % lo1 = $2
        GET     $3,rH           % hi1 = $3

        LDOU    $4,ValC
        LDOU    $5,ValD
        MULU    $6,$4,$5        % lo2 = $6
        GET     $7,rH           % hi2 = $7

        % 128-bit addition: (hi1:lo1) + (hi2:lo2)
        ADDU    $8,$2,$6        % loSum = lo1 + lo2
        CMPU    $9,$8,$2        % -1 iff loSum < lo1 (unsigned carry out!)
        ZSN     $9,$9,1         % carry in {0, 1}
        ADDU    $10,$3,$7       % hi1 + hi2
        ADDU    $10,$10,$9      % hiSum = hi1 + hi2 + carry

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $12,$10
        SET     $13,16
        PUSHJ   $11,PrintHex
        LDA     $255,Colon
        TRAP    0,Fputs,StdOut
        SET     $12,$8
        SET     $13,16
        PUSHJ   $11,PrintHex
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
