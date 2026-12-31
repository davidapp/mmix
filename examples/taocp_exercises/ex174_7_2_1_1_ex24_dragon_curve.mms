% TAOCP Vol. 4A, Section 7.2.1.1 Exercise 24 [22]
% Heighway Dragon Curve / Regular Paperfolding Sequence via Knuth's O(1) Bitwise Formula!
%   Turn k (for k = 1..15, 0=L / 1=R):
%     turn(k) = (((k & -k) << 1) & k) != 0 ? 'L' : 'R'  (pure 3-instruction MMIX bit trick!)
%   1) Generates first 15 folds (order-4 Dragon Curve): "RRLRRLLRRRLLRLL"
%   2) Walks turtle graphics on integer grid (start (0,0), heading East=(1,0)) for order-8 Dragon Curve
%      (256 steps, 255 turns!) -> verifies exact theoretical endpoint of order-8 Dragon Curve:
%      (1+i)^8 = (2i)^4 = +16 + 0i  =>  (x, y) = (16, 0)!!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.1.1-24 [22] Dragon Curve (n=4): ",0
M1      BYTE    " | order8_end=(",0
Com     BYTE    ",",0
End     BYTE    ")",10,0
Minus   BYTE    "-",0
SeqBuf  LOC     @+24
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% 4 headings: 0=E(1,0), 1=N(0,1), 2=W(-1,0), 3=S(0,-1)
DX      OCTA    1, 0, -1, 0
DY      OCTA    0, 1, 0, -1

        LOC     #100
Main    % 1) Order-4 Dragon Curve turns k = 1..15 into SeqBuf
        LDA     $0,SeqBuf
        SET     $1,1
1H      NEG     $2,0,$1
        AND     $2,$1,$2        % k & -k (lowest set bit = 2^tz)
        SLU     $2,$2,1         % (k & -k) << 1
        AND     $2,$2,$1        % bit immediately above LSB!
        SET     $3,'R'
        BZ      $2,2F
        SET     $3,'L'
2H      SUB     $4,$1,1
        STB     $3,$0,$4
        ADD     $1,$1,1
        CMP     $255,$1,15
        BNP     $255,1B
        SET     $3,0
        STB     $3,$0,15

        % 2) Walk turtle for Order-8 Dragon Curve: 256 unit steps, turns k=1..255!
        %    Left turn (bit==1): dir = (dir + 1) & 3; Right turn (bit==0): dir = (dir + 3) & 3
        LDA     $1,DX
        LDA     $2,DY
        SET     $3,0            % x = 0
        SET     $4,0            % y = 0
        SET     $5,0            % dir = 0 (East)
        SET     $6,1            % step k = 1..256
WalkLp  SL      $7,$5,3
        LDO     $8,$1,$7
        LDO     $9,$2,$7
        ADD     $3,$3,$8        % x += DX[dir]
        ADD     $4,$4,$9        % y += DY[dir]
        SET     $10,256
        CMP     $255,$6,$10
        BNN     $255,WalkEnd
        % Turn k: if (((k & -k) << 1) & k) != 0 -> Left (+1), else Right (+3)
        NEG     $11,0,$6
        AND     $11,$6,$11
        SLU     $11,$11,1
        AND     $11,$11,$6
        BZ      $11,TurnR
        ADD     $5,$5,1
        JMP     MaskD
TurnR   ADD     $5,$5,3
MaskD   AND     $5,$5,3
        ADD     $6,$6,1
        JMP     WalkLp

WalkEnd LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDA     $255,SeqBuf
        TRAP    0,Fputs,StdOut
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $8,$3
        PUSHJ   $7,PrintSInt
        LDA     $255,Com
        TRAP    0,Fputs,StdOut
        SET     $8,$4
        PUSHJ   $7,PrintSInt
        LDA     $255,End
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

PrintSInt BNN   $0,1F
        GET     $1,rJ
        LDA     $255,Minus
        TRAP    0,Fputs,StdOut
        NEG     $0,0,$0
        PUT     rJ,$1
1H      LDA     $1,NumBuf
        ADD     $2,$1,31
        SET     $3,0
        STB     $3,$2,0
2H      DIVU    $0,$0,10
        GET     $4,rR
        ADD     $4,$4,'0'
        SUB     $2,$2,1
        STB     $4,$2,0
        BNZ     $0,2B
        SET     $255,$2
        TRAP    0,Fputs,StdOut
        POP     0,0
