% TAOCP Vol. 1 Fasc. 1, Section 1.3.2' Exercise 7 [22]
% 3x3 Matrix Multiplication, Transpose & Determinant Identity: det(A*B) == det(A)*det(B)!
%   A = [[2,1,3],[0,-1,4],[5,2,1]]   -> det(A) = 2(-1-8) - 1(0-20) + 3(0+5) = -18 + 20 + 15 = 17
%   B = [[1,0,2],[3,1,-1],[2,4,1]]   -> det(B) = 1(1+4) - 0 + 2(12-2) = 5 + 20 = 25
%   det(A*B) = 17 * 25 = 425; also verifies det(A^T) == det(A) = 17!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.2'-7 [22] 3x3 Mat: det(A)=",0
M1      BYTE    ", det(A^T)=",0
M2      BYTE    ", det(B)=",0
M3      BYTE    ", det(AB)=",0
Minus   BYTE    "-",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
MatA    OCTA    2,1,3,  0,-1,4,  5,2,1
MatB    OCTA    1,0,2,  3,1,-1,  2,4,1
        GREG    @
MatAT   LOC     @+72
MatC    LOC     @+72

        LOC     #100
Main    % 1) Transpose A -> MatAT
        LDA     $0,MatA
        LDA     $1,MatAT
        SET     $2,0            % r = 0..2
1H      SET     $3,0            % c = 0..2
2H      MUL     $4,$2,3
        ADD     $4,$4,$3
        SL      $4,$4,3
        LDO     $5,$0,$4        % A[r][c]
        MUL     $6,$3,3
        ADD     $6,$6,$2
        SL      $6,$6,3
        STO     $5,$1,$6        % AT[c][r] = A[r][c]
        ADD     $3,$3,1
        CMP     $255,$3,3
        BN      $255,2B
        ADD     $2,$2,1
        CMP     $255,$2,3
        BN      $255,1B

        % 2) Multiply C = A * B
        LDA     $1,MatB
        LDA     $2,MatC
        SET     $3,0            % i
3H      SET     $4,0            % j
4H      SET     $5,0            % sum
        SET     $6,0            % k
5H      MUL     $7,$3,3
        ADD     $7,$7,$6
        SL      $7,$7,3
        LDO     $8,$0,$7        % A[i][k]
        MUL     $7,$6,3
        ADD     $7,$7,$4
        SL      $7,$7,3
        LDO     $9,$1,$7        % B[k][j]
        MUL     $8,$8,$9
        ADD     $5,$5,$8
        ADD     $6,$6,1
        CMP     $255,$6,3
        BN      $255,5B
        MUL     $7,$3,3
        ADD     $7,$7,$4
        SL      $7,$7,3
        STO     $5,$2,$7        % C[i][j] = sum
        ADD     $4,$4,1
        CMP     $255,$4,3
        BN      $255,4B
        ADD     $3,$3,1
        CMP     $255,$3,3
        BN      $255,3B

        % 3) Compute determinants
        LDA     $1,MatA
        PUSHJ   $0,Det3         % $0 = det(A) = 17
        LDA     $2,MatAT
        PUSHJ   $1,Det3         % $1 = det(A^T) = 17
        LDA     $3,MatB
        PUSHJ   $2,Det3         % $2 = det(B) = 25
        LDA     $4,MatC
        PUSHJ   $3,Det3         % $3 = det(AB) = 425

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $5,$0
        PUSHJ   $4,PrintSInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $5,$1
        PUSHJ   $4,PrintSInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $5,$2
        PUSHJ   $4,PrintSInt
        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        SET     $5,$3
        PUSHJ   $4,PrintSInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% Det3($0 = ptr to 9 octas) -> $0 = det(M)
Det3    LDO     $1,$0,0         % a00
        LDO     $2,$0,8         % a01
        LDO     $3,$0,16        % a02
        LDO     $4,$0,24        % a10
        LDO     $5,$0,32        % a11
        LDO     $6,$0,40        % a12
        LDO     $7,$0,48        % a20
        LDO     $8,$0,56        % a21
        LDO     $9,$0,64        % a22
        MUL     $10,$5,$9
        MUL     $11,$6,$8
        SUB     $10,$10,$11
        MUL     $10,$10,$1      % a00*(a11*a22 - a12*a21)
        MUL     $11,$4,$9
        MUL     $12,$6,$7
        SUB     $11,$11,$12
        MUL     $11,$11,$2      % a01*(a10*a22 - a12*a20)
        MUL     $12,$4,$8
        MUL     $13,$5,$7
        SUB     $12,$12,$13
        MUL     $12,$12,$3      % a02*(a10*a21 - a11*a20)
        SUB     $0,$10,$11
        ADD     $0,$0,$12
        POP     1,0

PrintSInt BNN   $0,1F
        NEG     $0,0,$0
        LDA     $255,Minus
        TRAP    0,Fputs,StdOut
1H      PUT     rD,0
        LDA     $1,NumBuf+30
        SET     $2,0
        STBU    $2,$1,1
2H      DIVU    $0,$0,10
        GET     $3,rR
        ADDU    $3,$3,'0'
        STBU    $3,$1,0
        SUBU    $1,$1,1
        PBNZ    $0,2B
        ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
