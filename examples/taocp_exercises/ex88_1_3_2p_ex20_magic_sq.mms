% TAOCP Vol. 1 Fasc. 1, Section 1.3.2' Exercise 20 / §1.3.2 Ex 20 [30]
% 5x5 Magic Square Construction (Siamese / de la Loubere Method):
%   Places 1..25 into a 5x5 grid starting at top-middle (0,2), moving up-right
%   mod 5 (and stepping down 1 row if target cell is occupied).
%   Independently verifies that ALL 5 rows, ALL 5 columns, and BOTH diagonals sum to 65!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.2'-20 [30] 5x5 Magic Square: magic_sum=",0
M1      BYTE    ", lines_ok=",0
M2      BYTE    "/12, center=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
        GREG    @
Sq      LOC     @+200           % 25 octas

        LOC     #100
Main    LDA     $0,Sq
        SET     $1,0
        SET     $2,0
1H      SL      $3,$1,3
        STO     $2,$0,$3
        ADD     $1,$1,1
        CMP     $255,$1,25
        BN      $255,1B

        % Siamese placement for k = 1..25
        SET     $1,0            % r = 0
        SET     $2,2            % c = 2 (top center)
        SET     $3,1            % k = 1..25
2H      MUL     $4,$1,5
        ADD     $4,$4,$2
        SL      $4,$4,3
        STO     $3,$0,$4        % Sq[r][c] = k
        CMP     $255,$3,25
        BZ      $255,Verify
        % Candidate: nr = (r + 4) mod 5, nc = (c + 1) mod 5
        ADD     $5,$1,4
        CMP     $255,$5,5
        BN      $255,3F
        SUB     $5,$5,5
3H      ADD     $6,$2,1
        CMP     $255,$6,5
        BN      $255,4F
        SUB     $6,$6,5
4H      MUL     $7,$5,5
        ADD     $7,$7,$6
        SL      $7,$7,3
        LDO     $8,$0,$7
        BNZ     $8,Occupied
        SET     $1,$5
        SET     $2,$6
        JMP     NextK
Occupied ADD    $1,$1,1         % step down 1 row (mod 5)
        CMP     $255,$1,5
        BN      $255,NextK
        SUB     $1,$1,5
NextK   ADD     $3,$3,1
        JMP     2B

Verify  % Verify all 5 rows + 5 cols + 2 diagonals == 65
        SET     $1,0            % okLines = 0
        SET     $2,0            % i = 0..4
RowChk  SET     $3,0            % rSum
        SET     $4,0            % cSum
        SET     $5,0            % j = 0..4
5H      MUL     $6,$2,5
        ADD     $6,$6,$5
        SL      $6,$6,3
        LDO     $7,$0,$6
        ADD     $3,$3,$7
        MUL     $6,$5,5
        ADD     $6,$6,$2
        SL      $6,$6,3
        LDO     $7,$0,$6
        ADD     $4,$4,$7
        ADD     $5,$5,1
        CMP     $255,$5,5
        BN      $255,5B
        CMP     $255,$3,65
        BNZ     $255,6F
        ADD     $1,$1,1
6H      CMP     $255,$4,65
        BNZ     $255,7F
        ADD     $1,$1,1
7H      ADD     $2,$2,1
        CMP     $255,$2,5
        BN      $255,RowChk

        % Both diagonals
        SET     $3,0            % d1
        SET     $4,0            % d2
        SET     $5,0
8H      MUL     $6,$5,6         % (i,i) = 6*i
        SL      $6,$6,3
        LDO     $7,$0,$6
        ADD     $3,$3,$7
        MUL     $6,$5,4
        ADD     $6,$6,4         % (i,4-i) = 4*i + 4
        SL      $6,$6,3
        LDO     $7,$0,$6
        ADD     $4,$4,$7
        ADD     $5,$5,1
        CMP     $255,$5,5
        BN      $255,8B
        CMP     $255,$3,65
        BNZ     $255,9F
        ADD     $1,$1,1
9H      CMP     $255,$4,65
        BNZ     $255,PrintRes
        ADD     $1,$1,1

PrintRes LDA    $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $5,$3           % 65
        PUSHJ   $4,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $5,$1           % 12
        PUSHJ   $4,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        LDO     $5,$0,96        % Sq[2][2] = index 12 -> byte 96 (center = 13!)
        PUSHJ   $4,PrintUInt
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
