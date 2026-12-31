% TAOCP Vol. 1 Fasc. 1, Section 1.3.2' Exercise 19 / Vol. 4A §7.1.3 [28]
% Conway's Game of Life — 64-Bit SWAR Bit-Parallel Toroidal 8x8 Evolution!
% Evolves all 64 cells simultaneously using full-adder bit-slicing (no cell loop!):
%   1) Blinker (period 2): gen0=#00001C0000000000 -> gen1=#0008080800000000 -> gen2==gen0
%   2) Glider (4 gens = shift down-right by (1,1)): gen0 -> gen4 exact translation!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.2'-19 [28] Life 8x8 SWAR: blinker_p2=",0
Mid1    BYTE    ", glider_g0=#",0
Mid2    BYTE    ", g4=#",0
Mid3    BYTE    ", shift_ok=",0
NL      BYTE    10,0
HexDig  BYTE    "0123456789ABCDEF"
HexBuf  LOC     @+24
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Blinker OCTA    #0000001C00000000   % 3 horizontal cells at row 3, cols 3..5
Glider  OCTA    #0020107000000000   % glider at rows 1..3
GlidExp OCTA    #0000100838000000   % expected glider after 4 steps (+1 row, +1 col right)
NotCol0 OCTA    #7F7F7F7F7F7F7F7F   % mask off bit 7 of each byte (wrap left)
NotCol7 OCTA    #FEFEFEFEFEFEFEFE   % mask off bit 0 of each byte (wrap right)
Col0    OCTA    #8080808080808080
Col7    OCTA    #0101010101010101

        LOC     #100
Main    % Test 1: Blinker period 2
        LDOU    $0,Blinker
        SET     $2,$0
        PUSHJ   $1,LifeStep     % gen 1
        SET     $3,$1
        PUSHJ   $2,LifeStep     % gen 2
        CMPU    $3,$2,$0
        ZSZ     $3,$3,1         % $3 = 1 iff gen2 == gen0

        % Test 2: Glider 4 steps
        LDOU    $4,Glider
        SET     $5,$4
        SET     $6,4
1H      SET     $8,$5
        PUSHJ   $7,LifeStep
        SET     $5,$7
        SUB     $6,$6,1
        PBNZ    $6,1B
        LDOU    $6,GlidExp
        CMPU    $6,$5,$6
        ZSZ     $6,$6,1         % $6 = 1 iff gen4 == GlidExp

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $8,$3
        PUSHJ   $7,PrintUInt
        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        SET     $8,$4
        SET     $9,16
        PUSHJ   $7,PrintHex
        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        SET     $8,$5
        SET     $9,16
        PUSHJ   $7,PrintHex
        LDA     $255,Mid3
        TRAP    0,Fputs,StdOut
        SET     $8,$6
        PUSHJ   $7,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% LifeStep($0 = 8x8 toroidal bitboard) -> $0 = next generation
% Horizontal shift right (within each byte, toroidal): ((x & #FE) >> 1) | ((x & #01) << 7)
% Horizontal shift left  (within each byte, toroidal): ((x & #7F) << 1) | ((x & #80) >> 7)
% Vertical shift down/up (toroidal across 8 bytes):    rot8(x)
LifeStep LDOU   $10,NotCol7
        LDOU    $11,Col7
        LDOU    $12,NotCol0
        LDOU    $13,Col0

        % E ($1) = shift right within row (east neighbor is west-shifted into current)
        AND     $1,$0,$10
        SRU     $1,$1,1
        AND     $14,$0,$11
        SLU     $14,$14,7
        OR      $1,$1,$14       % W neighbor shifted right

        % W ($2) = shift left within row
        AND     $2,$0,$12
        SLU     $2,$2,1
        AND     $14,$0,$13
        SRU     $14,$14,7
        OR      $2,$2,$14       % E neighbor shifted left

        % N ($3) = shift down 1 row (toroidal): (x >> 8) | (x << 56)
        SRU     $3,$0,8
        SLU     $14,$0,56
        OR      $3,$3,$14

        % S ($4) = shift up 1 row (toroidal): (x << 8) | (x >> 56)
        SLU     $4,$0,8
        SRU     $14,$0,56
        OR      $4,$4,$14

        % Diagonals NW($5), NE($6), SW($7), SE($8)
        SRU     $5,$1,8
        SLU     $14,$1,56
        OR      $5,$5,$14

        SRU     $6,$2,8
        SLU     $14,$2,56
        OR      $6,$6,$14

        SLU     $7,$1,8
        SRU     $14,$1,56
        OR      $7,$7,$14

        SLU     $8,$2,8
        SRU     $14,$2,56
        OR      $8,$8,$14

        % Bit-parallel 8-neighbor population counter (3-bit sum: s0, s1, s2, s3)
        % FA1(W, E, N) -> (a0, a1)
        XOR     $15,$1,$2
        XOR     $16,$15,$3      % a0
        AND     $17,$1,$2
        AND     $15,$15,$3
        OR      $17,$17,$15     % a1

        % FA2(S, NW, NE) -> (b0, b1)
        XOR     $15,$4,$5
        XOR     $18,$15,$6      % b0
        AND     $19,$4,$5
        AND     $15,$15,$6
        OR      $19,$19,$15     % b1

        % HA1(SW, SE) -> (c0, c1)
        XOR     $20,$7,$8       % c0
        AND     $21,$7,$8       % c1

        % Bit 0: FA3(a0, b0, c0) -> (s0=$22, k1=$23)
        XOR     $15,$16,$18
        XOR     $22,$15,$20     % s0 (weight 1)
        AND     $23,$16,$18
        AND     $15,$15,$20
        OR      $23,$23,$15     % k1 (weight 2)

        % Weight-2 inputs: a1($17), b1($19), c1($21), k1($23)
        % FA4(a1, b1, c1) -> (d0=$24, d1=$25)
        XOR     $15,$17,$19
        XOR     $24,$15,$21     % d0
        AND     $25,$17,$19
        AND     $15,$15,$21
        OR      $25,$25,$15     % d1 (weight 4)

        % HA2(d0, k1) -> (s1=$26, k2=$27)
        XOR     $26,$24,$23     % s1 (weight 2)
        AND     $27,$24,$23     % k2 (weight 4)

        % Weight-4+ overflow: over4 = d1 | k2 (count >= 4)
        OR      $28,$25,$27

        % Life rule: next = (~over4) & s1 & (s0 | x)
        %   count==3 => over4=0, s1=1, s0=1 -> alive
        %   count==2 => over4=0, s1=1, s0=0 -> alive iff x==1
        OR      $14,$22,$0      % s0 | x
        AND     $14,$14,$26     % s1 & (s0 | x)
        ANDN    $0,$14,$28      % & ~over4
        POP     1,0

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
