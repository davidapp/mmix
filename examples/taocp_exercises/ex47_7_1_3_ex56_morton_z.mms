% TAOCP Vol. 4A, Section 7.1.3 Exercise 56 [22]
% Morton Z-Order Curve Bit Interleaving (Encode) & De-interleaving (Decode):
%   Spreads bits of x into even bit positions and y into odd bit positions using
%   parallel bit-dilation masks (#00FF, #0F0F, #3333, #5555) and inverse compaction!
%   Verifies (5,9)->147->(5,9), (15,0)->85->(15,0), (12,10)->216->(12,10).

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.1.3-56 [22] Morton Z-Order:",0
Sp      BYTE    " ",0
LP      BYTE    "(",0
Com     BYTE    ",",0
RP      BYTE    ")->",0
Arr     BYTE    "->(",0
RP2     BYTE    ")",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Pairs   OCTA    5,9, 15,0, 12,10
NP      IS      3
M8      OCTA    #00FF00FF
M4      OCTA    #0F0F0F0F
M2      OCTA    #33333333
M1      OCTA    #55555555

        LOC     #100
Main    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDA     $0,Pairs
        SET     $1,0
1H      SL      $2,$1,4
        LDO     $3,$0,$2        % x
        ADD     $2,$2,8
        LDO     $4,$0,$2        % y

        % Encode z = Interleave(x, y)
        SET     $6,$3
        PUSHJ   $5,Spread       % sx
        SET     $7,$4
        PUSHJ   $6,Spread       % sy
        SLU     $6,$6,1
        OR      $5,$5,$6        % z = sx | (sy << 1)

        % Decode back (dx, dy) from z
        SET     $7,$5
        PUSHJ   $6,Compact      % dx
        SRU     $8,$5,1
        PUSHJ   $7,Compact      % dy

        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        LDA     $255,LP
        TRAP    0,Fputs,StdOut
        SET     $9,$3
        PUSHJ   $8,PrintUInt
        LDA     $255,Com
        TRAP    0,Fputs,StdOut
        SET     $9,$4
        PUSHJ   $8,PrintUInt
        LDA     $255,RP
        TRAP    0,Fputs,StdOut
        SET     $9,$5
        PUSHJ   $8,PrintUInt
        LDA     $255,Arr
        TRAP    0,Fputs,StdOut
        SET     $9,$6
        PUSHJ   $8,PrintUInt
        LDA     $255,Com
        TRAP    0,Fputs,StdOut
        SET     $9,$7
        PUSHJ   $8,PrintUInt
        LDA     $255,RP2
        TRAP    0,Fputs,StdOut

        ADD     $1,$1,1
        CMP     $255,$1,NP
        BN      $255,1B

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% Spread($0 = 16-bit val) -> $0 = bits spread to even positions (0,2,4,...)
Spread  LDOU    $1,M8
        SLU     $2,$0,8
        OR      $0,$0,$2
        AND     $0,$0,$1
        LDOU    $1,M4
        SLU     $2,$0,4
        OR      $0,$0,$2
        AND     $0,$0,$1
        LDOU    $1,M2
        SLU     $2,$0,2
        OR      $0,$0,$2
        AND     $0,$0,$1
        LDOU    $1,M1
        SLU     $2,$0,1
        OR      $0,$0,$2
        AND     $0,$0,$1
        POP     1,0

% Compact($0 = 32-bit val) -> $0 = even bits compacted to bits 0..15
Compact LDOU    $1,M1
        AND     $0,$0,$1
        LDOU    $1,M2
        SRU     $2,$0,1
        OR      $0,$0,$2
        AND     $0,$0,$1
        LDOU    $1,M4
        SRU     $2,$0,2
        OR      $0,$0,$2
        AND     $0,$0,$1
        LDOU    $1,M8
        SRU     $2,$0,4
        OR      $0,$0,$2
        AND     $0,$0,$1
        SRU     $2,$0,8
        OR      $0,$0,$2
        SETL    $1,#FFFF
        AND     $0,$0,$1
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
