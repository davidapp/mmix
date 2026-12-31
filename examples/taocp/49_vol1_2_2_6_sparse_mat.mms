% TAOCP Vol. 1, Section 2.2.6 - Sparse Matrix Multiplication (Linked Triples)
% Multiplies two sparse 4x4 matrices A and B stored as (row, col, val) lists:
%   A = {(0,0,1),(0,2,2),(1,1,3),(1,3,4),(2,2,5),(3,0,6),(3,3,7)}
%   B = {(0,1,2),(1,0,1),(1,3,3),(2,2,4),(3,1,5),(3,3,1)}
% Exact sparse product C = A * B:
%   Row 0: 0 2 8 0   Row 1: 3 20 0 13   Row 2: 0 0 20 0   Row 3: 0 47 0 7

        LOC     Data_Segment
        GREG    @
% Sparse triples: {row, col, val}, terminated by row = -1
SpA     OCTA    0,0,1, 0,2,2, 1,1,3, 1,3,4, 2,2,5, 3,0,6, 3,3,7, -1
        GREG    @
SpB     OCTA    0,1,2, 1,0,1, 1,3,3, 2,2,4, 3,1,5, 3,3,1, -1
        GREG    @
MatC    LOC     @+128           % 4x4 result matrix (16 octas, initialized 0)
        GREG    @
Hdr     BYTE    "2.2.6 Sparse A*B (4x4):",10,0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $0,SpA
        LDA     $1,MatC

% For every nonzero (i, k, a_ik) in SpA, scan matching (k, j, b_kj) in SpB
LpA     LDO     $2,$0,0         % i (row of A)
        BN      $2,PrintC       % -1 terminator
        LDO     $3,$0,8         % k (col of A)
        LDO     $4,$0,16        % a_ik
        ADDU    $0,$0,24

        LDA     $5,SpB
LpB     LDO     $6,$5,0         % bk (row of B)
        BN      $6,LpA
        LDO     $7,$5,8         % j (col of B)
        LDO     $8,$5,16        % b_kj
        ADDU    $5,$5,24
        CMP     $255,$6,$3      % match k == bk?
        BNZ     $255,LpB
        % C[i][j] += a_ik * b_kj
        MUL     $9,$4,$8
        SLU     $10,$2,2        % 4*i
        ADDU    $10,$10,$7      % 4*i + j
        SLU     $10,$10,3
        LDO     $11,$1,$10
        ADD     $11,$11,$9
        STO     $11,$1,$10
        JMP     LpB

PrintC  LDA     $255,Hdr; TRAP 0,Fputs,StdOut
        SET     $2,0            % row 0..3
PrR     SET     $3,0            % col 0..3
PrC     SLU     $4,$2,2; ADDU $4,$4,$3; SLU $4,$4,3
        LDO     $6,$1,$4
        PUSHJ   $5,PrintUInt
        ADDU    $3,$3,1
        CMP     $255,$3,4
        BNN     $255,EndRow
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
        JMP     PrC
EndRow  LDA     $255,NL; TRAP 0,Fputs,StdOut
        ADDU    $2,$2,1
        CMP     $255,$2,4
        PBN     $255,PrR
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
