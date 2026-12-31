% TAOCP Vol. 1 Fasc. 1, Section 1.3.2' Exercise 21 [24]
% 64-Bit Bitboard Chess Piece Attack Generator (Knuth's Bitboard Paradigm):
%   Square index sq = rank*8 + file (0=a1 .. 63=h8); bit (1<<sq) represents square sq.
%   1) Knight attacks from d4 (sq=27) & a1 (sq=0) via file-masking shifts (no wrap-around!)
%   2) King attacks from e4 (sq=28) via 8-neighbor bitmask shifts
%   3) Sliding Rook + Bishop = Queen attacks from d4 (sq=27) against blocker occupancy Occ
%   Uses MMIX native SADD popcount to report exact legal attack square counts!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.2'-21 [24] Chess Bitboards: N(d4)=",0
M1      BYTE    ", N(a1)=",0
M2      BYTE    ", K(e4)=",0
M3      BYTE    ", R(d4|occ)=",0
M4      BYTE    ", B(d4|occ)=",0
M5      BYTE    ", Q=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NotA    OCTA    #FEFEFEFEFEFEFEFE
NotAB   OCTA    #FCFCFCFCFCFCFCFC
NotH    OCTA    #7F7F7F7F7F7F7F7F
NotGH   OCTA    #3F3F3F3F3F3F3F3F
% Blocker bitboard: pieces on d6 (43), f4 (29), b2 (9), f6 (45)
Occ     OCTA    (1<<43)|(1<<29)|(1<<9)|(1<<45)
% 4 Rook ray (dr, df) and 4 Bishop ray (dr, df)
RDir    OCTA    1,0, -1,0, 0,1, 0,-1
BDir    OCTA    1,1, 1,-1, -1,1, -1,-1

        LOC     #100
Main    % 1) Knight from d4 (sq=27) -> 8 squares
        SET     $1,1
        SLU     $1,$1,27
        PUSHJ   $0,KnightAtk
        SADD    $2,$0,0         % $2 = 8

        % 2) Knight from a1 (sq=0) -> 2 squares
        SET     $4,1
        PUSHJ   $3,KnightAtk
        SADD    $4,$3,0         % $4 = 2

        % 3) King from e4 (sq=28) -> 8 squares
        SET     $6,1
        SLU     $6,$6,28
        PUSHJ   $5,KingAtk
        SADD    $6,$5,0         % $6 = 8

        % 4) Sliding Rook from d4 (r=3, f=3) with Occ -> N:2(d5,d6), S:3(d3,d2,d1), E:2(e4,f4), W:3(c4,b4,a4) = 10
        SET     $8,3
        SET     $9,3
        LDO     $10,Occ
        LDA     $11,RDir
        PUSHJ   $7,SlideAtk     % $7 = rook mask
        SADD    $8,$7,0         % $8 = 10

        % 5) Sliding Bishop from d4 (r=3, f=3) with Occ -> NE:2(e5,f6), NW:3(c5,b6,a7), SE:3(e3,f2,g1), SW:2(c3,b2) = 10
        SET     $10,3
        SET     $11,3
        LDO     $12,Occ
        LDA     $13,BDir
        PUSHJ   $9,SlideAtk     % $9 = bishop mask
        SADD    $10,$9,0        % $10 = 10

        OR      $11,$7,$9       % Queen = Rook | Bishop
        SADD    $12,$11,0       % $12 = 20

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $14,$2
        PUSHJ   $13,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $14,$4
        PUSHJ   $13,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $14,$6
        PUSHJ   $13,PrintUInt
        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        SET     $14,$8
        PUSHJ   $13,PrintUInt
        LDA     $255,M4
        TRAP    0,Fputs,StdOut
        SET     $14,$10
        PUSHJ   $13,PrintUInt
        LDA     $255,M5
        TRAP    0,Fputs,StdOut
        SET     $14,$12
        PUSHJ   $13,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% KnightAtk($0 = single-bit bitboard) -> $0 = attack bitboard
KnightAtk LDO   $1,NotA
        LDO     $2,NotAB
        LDO     $3,NotH
        LDO     $4,NotGH
        SET     $5,0
        AND     $6,$0,$3        % not H -> +17 (NNE), -15 (SSE)
        SLU     $7,$6,17
        OR      $5,$5,$7
        SRU     $7,$6,15
        OR      $5,$5,$7
        AND     $6,$0,$4        % not GH -> +10 (ENE), -6 (ESE)
        SLU     $7,$6,10
        OR      $5,$5,$7
        SRU     $7,$6,6
        OR      $5,$5,$7
        AND     $6,$0,$1        % not A -> +15 (NNW), -17 (SSW)
        SLU     $7,$6,15
        OR      $5,$5,$7
        SRU     $7,$6,17
        OR      $5,$5,$7
        AND     $6,$0,$2        % not AB -> +6 (WNW), -10 (WSW)
        SLU     $7,$6,6
        OR      $5,$5,$7
        SRU     $7,$6,10
        OR      $5,$5,$7
        SET     $0,$5
        POP     1,0

% KingAtk($0 = single-bit bitboard) -> $0 = 8-neighbor attack bitboard
KingAtk LDO     $1,NotA
        LDO     $2,NotH
        AND     $3,$0,$2        % East
        SLU     $3,$3,1
        AND     $4,$0,$1        % West
        SRU     $4,$4,1
        OR      $5,$3,$4        % E|W
        OR      $6,$5,$0        % E|W|Center
        SLU     $7,$6,8         % North row
        SRU     $8,$6,8         % South row
        OR      $0,$5,$7
        OR      $0,$0,$8
        POP     1,0

% SlideAtk($0=r0, $1=f0, $2=occ, $3=dirTablePtr[4*(dr,df)]) -> $0 = attack mask
SlideAtk SET    $4,0            % mask
        SET     $5,0            % d = 0..3
1H      SL      $6,$5,4         % d * 16
        LDO     $7,$3,$6        % dr
        ADD     $8,$6,8
        LDO     $8,$3,$8        % df
        SET     $9,$0           % r
        SET     $10,$1          % f
2H      ADD     $9,$9,$7
        ADD     $10,$10,$8
        BN      $9,3F
        CMP     $255,$9,8
        BNN     $255,3F
        BN      $10,3F
        CMP     $255,$10,8
        BNN     $255,3F
        SL      $11,$9,3
        ADD     $11,$11,$10     % sq = r*8 + f
        SET     $12,1
        SLU     $12,$12,$11
        OR      $4,$4,$12       % include square (capture or empty)
        AND     $13,$2,$12
        BNZ     $13,3F          % blocked!
        JMP     2B
3H      ADD     $5,$5,1
        CMP     $255,$5,4
        BN      $255,1B
        SET     $0,$4
        POP     1,0

PrintUInt LDA   $1,NumBuf
        ADD     $2,$1,31
        SET     $3,0
        STB     $3,$2,0
1H      DIVU    $0,$0,10
        GET     $4,rR
        ADD     $4,$4,'0'
        SUB     $2,$2,1
        STB     $4,$2,0
        BNZ     $0,1B
        SET     $255,$2
        TRAP    0,Fputs,StdOut
        POP     0,0
