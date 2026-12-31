% TAOCP Vol. 1 Fasc. 1, Section 1.3.2' Exercise 10 - Matrix Saddle Point
% Finds a saddle point (minimum in its row AND maximum in its column) of a 3x4
% integer matrix:
%   Row 0:  1  5  3  9
%   Row 1:  9  8  7 12  <-- row min = 7 (col 2), col 2 = [3,7,5] max = 7!
%   Row 2:  4  6  5  2

        LOC     Data_Segment
        GREG    @
ROWS    IS      3
COLS    IS      4
Mat     OCTA    1,5,3,9
        OCTA    9,8,7,12
        OCTA    4,6,5,2
Lbl1    BYTE    "TAOCP 1.3.2' Saddle Point: row=",0
Lbl2    BYTE    ", col=",0
Lbl3    BYTE    ", val=",0
LblNone BYTE    "No saddle point",10,0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $0,Mat          % matrix base
        SET     $1,0            % r = 0..ROWS-1

RowLp   CMP     $255,$1,ROWS
        BNN     $255,NotFound
        % Find row minimum value minVal ($2) in row r
        MUL     $3,$1,COLS      % rowStart = r * COLS
        SLU     $4,$3,3
        LDO     $2,$0,$4        % minVal = Mat[r][0]
        SET     $5,1            % c = 1..COLS-1
MinLp   CMP     $255,$5,COLS
        BNN     $255,ChkCols
        ADDU    $6,$3,$5
        SLU     $6,$6,3
        LDO     $7,$0,$6
        CMP     $255,$7,$2
        BNN     $255,1F
        SET     $2,$7           % new row minimum
1H      ADDU    $5,$5,1
        JMP     MinLp

        % For every col c where Mat[r][c] == minVal, verify Mat[r][c] == max of col c
ChkCols SET     $5,0            % c = 0..COLS-1
ColLp   CMP     $255,$5,COLS
        BNN     $255,NextRow
        ADDU    $6,$3,$5
        SLU     $6,$6,3
        LDO     $7,$0,$6
        CMP     $255,$7,$2
        BNZ     $255,NextCol
        % Test whether all Mat[k][c] <= minVal
        SET     $8,0            % k = 0..ROWS-1
MaxChk  CMP     $255,$8,ROWS
        BNN     $255,Found      % passed all rows -> saddle point at (r, c, minVal)!
        MUL     $9,$8,COLS
        ADDU    $9,$9,$5
        SLU     $9,$9,3
        LDO     $10,$0,$9
        CMP     $255,$10,$2
        BP      $255,NextCol    % strictly larger element in column -> not saddle
        ADDU    $8,$8,1
        JMP     MaxChk
NextCol ADDU    $5,$5,1
        JMP     ColLp

NextRow ADDU    $1,$1,1
        JMP     RowLp

Found   LDA     $255,Lbl1; TRAP 0,Fputs,StdOut
        SET     $12,$1; PUSHJ $11,PrintUInt
        LDA     $255,Lbl2; TRAP 0,Fputs,StdOut
        SET     $12,$5; PUSHJ $11,PrintUInt
        LDA     $255,Lbl3; TRAP 0,Fputs,StdOut
        SET     $12,$2; PUSHJ $11,PrintUInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

NotFound LDA    $255,LblNone; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

PrintUInt PUT   rD,0
        LDA     $1,NumBuf+30
        SET     $2,0; STBU $2,$1,1
1H      DIVU    $0,$0,10
        GET     $3,rR; ADDU $3,$3,'0'
        STBU    $3,$1,0; SUBU $1,$1,1
        PBNZ    $0,1B
        ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
