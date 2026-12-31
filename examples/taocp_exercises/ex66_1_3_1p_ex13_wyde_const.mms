% TAOCP Vol. 1 Fasc. 1, Section 1.3.1' Exercise 13 [16]
% Minimal-Instruction 64-Bit Immediate Constant Synthesis (SETH/ORMH/ORML/ORL & NEG/ANDNL):
%   Builds arbitrary 64-bit constant #0123456789ABCDEF in 4 wyde ops without memory loads,
%   and #FFFFFFFFFFFFFF00 in just 2 instructions (NEG 1 + ANDNL #00FF)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.1'-13 [16] Wyde Consts: A=#",0
Mid     BYTE    ", B=#",0
NL      BYTE    10,0
HexDig  BYTE    "0123456789ABCDEF"
HexBuf  LOC     @+24

        LOC     #100
Main    % Build A = #0123456789ABCDEF in 4 instructions
        SETH    $0,#0123
        ORMH    $0,#4567
        ORML    $0,#89AB
        ORL     $0,#CDEF

        % Build B = #FFFFFFFFFFFFFF00 in 2 instructions
        NEG     $1,0,1          % #FFFFFFFFFFFFFFFF
        ANDNL   $1,#00FF        % #FFFFFFFFFFFFFF00

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $3,$0
        SET     $4,16
        PUSHJ   $2,PrintHex
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        SET     $3,$1
        SET     $4,16
        PUSHJ   $2,PrintHex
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
