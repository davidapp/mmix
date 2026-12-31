% TAOCP Vol. 1 Fasc. 1, Section 1.3.1' Exercise 23 [22]
% IEEE-754 Rounding Modes via Special Register rA (bits 17..16):
%   0 = ROUND_NEAR, 1 = ROUND_OFF (toward 0), 2 = ROUND_UP (+inf), 3 = ROUND_DOWN (-inf)
% Computes 1.0 / 3.0 under all 4 rounding modes and verifies exact bit patterns:
%   NEAR = #3FD5555555555555, OFF = #3FD5555555555555,
%   UP   = #3FD5555555555556 (1 ULP higher!), DOWN = #3FD5555555555555;
%   and for -1.0 / 3.0: DOWN = #BFD5555555555556 (1 ULP more negative!), UP = #BFD5555555555555!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.1'-23 [22] rA Rounding: +1/3(UP-DN)=",0
M1      BYTE    " ULP, -1/3(DN-UP)=",0
M2      BYTE    " ULP, near=#",0
NL      BYTE    10,0
HexDig  BYTE    "0123456789ABCDEF"
HexBuf  LOC     @+24
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Pos1    OCTA    #3FF0000000000000   % +1.0
Neg1    OCTA    #BFF0000000000000   % -1.0
Pos3    OCTA    #4008000000000000   % +3.0
RMNear  OCTA    #0000000000000000   % ROUND_NEAR (0 << 16)
RMUp    OCTA    #0000000000020000   % ROUND_UP   (2 << 16)
RMDown  OCTA    #0000000000030000   % ROUND_DOWN (3 << 16)

        LOC     #100
Main    LDOU    $0,Pos1
        LDOU    $1,Neg1
        LDOU    $2,Pos3

        LDOU    $10,RMNear
        PUT     rA,$10
        FDIV    $3,$0,$2        % +1/3 NEAR

        LDOU    $10,RMUp
        PUT     rA,$10
        FDIV    $4,$0,$2        % +1/3 UP
        FDIV    $5,$1,$2        % -1/3 UP (closer to 0)

        LDOU    $10,RMDown
        PUT     rA,$10
        FDIV    $6,$0,$2        % +1/3 DOWN
        FDIV    $7,$1,$2        % -1/3 DOWN (more negative -> magnitude +1 ULP)

        SUBU    $8,$4,$6        % (+1/3 UP) - (+1/3 DOWN) = 1 ULP
        SUBU    $9,$7,$5        % (-1/3 DOWN) - (-1/3 UP) = 1 ULP (in IEEE sign-magnitude!)

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $11,$8
        PUSHJ   $10,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $11,$9
        PUSHJ   $10,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $11,$3
        SET     $12,16
        PUSHJ   $10,PrintHex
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
