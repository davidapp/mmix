% TAOCP Vol. 1 Fasc. 1, Section 1.3.2' Exercise 17 [26]
% 2D Flood-Fill / 4-Connected Components Labeling on an 8x8 Binary Image Grid:
%   Uses an explicit DFS stack to discover all 4-connected islands in an 8x8 bitmap,
%   counting total islands (= 4) and recording the largest island area (= 9 pixels)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.2'-17 [26] Flood-Fill 8x8: islands=",0
M1      BYTE    ", max_area=",0
M2      BYTE    ", total_fg=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% 8x8 bitmap (1 = foreground, 0 = background) with 4 distinct 4-connected islands:
%   Island 1 (top-left, area 5), Island 2 (top-right, area 4),
%   Island 3 (center-bottom, area 9), Island 4 (bottom-left corner, area 3) -> total_fg = 21!
Img     BYTE    1,1,1,0,0,0,1,1
        BYTE    1,0,1,0,0,0,1,1
        BYTE    0,0,0,0,1,1,0,0
        BYTE    0,0,0,1,1,1,0,0
        BYTE    0,0,0,1,1,0,0,0
        BYTE    1,0,0,1,1,0,0,0
        BYTE    1,1,0,0,0,0,0,0
        BYTE    0,0,0,0,0,0,0,0
        GREG    @
Stk     LOC     @+512           % stack of cell indices (0..63)

        LOC     #100
Main    LDA     $0,Img
        LDA     $1,Stk
        SET     $2,0            % islands = 0
        SET     $3,0            % maxArea = 0
        SET     $4,0            % totalFg = 0
        SET     $5,0            % cell = 0..63

ScanLp  LDBU    $6,$0,$5
        CMP     $255,$6,1
        BNZ     $255,NextCell   % background (0) or already visited (2)

        % Start new island flood-fill from cell $5
        ADD     $2,$2,1
        SET     $7,2
        STBU    $7,$0,$5        % mark visited = 2
        SET     $8,0            % sp = 0
        STO     $5,$1,0
        ADD     $8,$8,1         % push cell
        SET     $9,0            % area = 0

DfsLp   BZ      $8,EndIsl
        SUB     $8,$8,1
        SL      $10,$8,3
        LDO     $11,$1,$10      % cur = r*8 + c
        ADD     $9,$9,1         % area++
        SRU     $12,$11,3       % r
        AND     $13,$11,7       % c

        % Neighbor Up (r > 0): cur - 8
        BZ      $12,TryDn
        SUB     $14,$11,8
        LDBU    $15,$0,$14
        CMP     $255,$15,1
        BNZ     $255,TryDn
        STBU    $7,$0,$14
        SL      $10,$8,3
        STO     $14,$1,$10
        ADD     $8,$8,1

TryDn   CMP     $255,$12,7
        BNN     $255,TryLt
        ADD     $14,$11,8
        LDBU    $15,$0,$14
        CMP     $255,$15,1
        BNZ     $255,TryLt
        STBU    $7,$0,$14
        SL      $10,$8,3
        STO     $14,$1,$10
        ADD     $8,$8,1

TryLt   BZ      $13,TryRt
        SUB     $14,$11,1
        LDBU    $15,$0,$14
        CMP     $255,$15,1
        BNZ     $255,TryRt
        STBU    $7,$0,$14
        SL      $10,$8,3
        STO     $14,$1,$10
        ADD     $8,$8,1

TryRt   CMP     $255,$13,7
        BNN     $255,DfsLp
        ADD     $14,$11,1
        LDBU    $15,$0,$14
        CMP     $255,$15,1
        BNZ     $255,DfsLp
        STBU    $7,$0,$14
        SL      $10,$8,3
        STO     $14,$1,$10
        ADD     $8,$8,1
        JMP     DfsLp

EndIsl  ADD     $4,$4,$9        % totalFg += area
        CMP     $255,$9,$3
        BNP     $255,NextCell
        SET     $3,$9           % maxArea = area

NextCell ADD    $5,$5,1
        CMP     $255,$5,64
        BN      $255,ScanLp

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $6,$2
        PUSHJ   $5,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $6,$3
        PUSHJ   $5,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $6,$4
        PUSHJ   $5,PrintUInt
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
