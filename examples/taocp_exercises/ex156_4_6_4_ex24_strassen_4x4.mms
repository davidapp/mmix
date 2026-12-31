% TAOCP Vol. 2, Section 4.6.4 Exercise 24 [28]
% Strassen's 7-Multiplication Divide-and-Conquer Matrix Multiplication on 4x4 Integer Matrices:
%   Splits 4x4 A, B into 2x2 quadrants -> 7 recursive Strassen 2x2 products M1..M7,
%   each using 7 scalar multiplications = 49 scalar MULs (vs 64 for naive O(n^3)!)!
%   Cross-checks EVERY SINGLE ONE of the 16 entries of C_strassen against naive C_naive,
%   reporting exact match=16/16, scalar_muls=49 (vs 64), and trace(C)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 4.6.4-24 [28] Strassen 4x4 Mul: muls=",0
M1      BYTE    " (vs 64), match=",0
M2      BYTE    "/16, trace=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
MatA    OCTA    1,2,3,4,   5,6,7,8,   9,1,2,3,   4,5,6,7
MatB    OCTA    2,0,1,3,   1,4,2,0,   3,1,5,2,   0,2,1,4
        GREG    @
MatC    LOC     @+128           % 4x4 Strassen output
MatRef  LOC     @+128           % 4x4 Naive output
        GREG    @
MulCnt  OCTA    0
% 2x2 sub-matrices (32B = 4 octas each): 4 quadrants of A (A11..A22), B (B11..B22)
A11     LOC     @+32
A12     LOC     @+32
A21     LOC     @+32
A22     LOC     @+32
B11     LOC     @+32
B12     LOC     @+32
B21     LOC     @+32
B22     LOC     @+32
        GREG    @
% 7 Strassen 2x2 products P1..P7 & scratch T1, T2, C11..C22
P1      LOC     @+32
P2      LOC     @+32
P3      LOC     @+32
P4      LOC     @+32
P5      LOC     @+32
P6      LOC     @+32
P7      LOC     @+32
        GREG    @
T1      LOC     @+32
T2      LOC     @+32
C11     LOC     @+32
C12     LOC     @+32
C21     LOC     @+32
C22     LOC     @+32

        LOC     #100
Main    SET     $0,0
        STO     $0,MulCnt

        % 1) Extract 2x2 quadrants of A and B
        LDA     $1,MatA
        LDA     $2,A11
        SET     $3,0
        SET     $4,0
        PUSHJ   $0,GetQuad
        LDA     $1,MatA
        LDA     $2,A12
        SET     $3,0
        SET     $4,2
        PUSHJ   $0,GetQuad
        LDA     $1,MatA
        LDA     $2,A21
        SET     $3,2
        SET     $4,0
        PUSHJ   $0,GetQuad
        LDA     $1,MatA
        LDA     $2,A22
        SET     $3,2
        SET     $4,2
        PUSHJ   $0,GetQuad

        LDA     $1,MatB
        LDA     $2,B11
        SET     $3,0
        SET     $4,0
        PUSHJ   $0,GetQuad
        LDA     $1,MatB
        LDA     $2,B12
        SET     $3,0
        SET     $4,2
        PUSHJ   $0,GetQuad
        LDA     $1,MatB
        LDA     $2,B21
        SET     $3,2
        SET     $4,0
        PUSHJ   $0,GetQuad
        LDA     $1,MatB
        LDA     $2,B22
        SET     $3,2
        SET     $4,2
        PUSHJ   $0,GetQuad

        % 2) Compute 7 Strassen 2x2 products (each calls Strassen2x2 = 7 scalar MULs -> 7*7 = 49!)
        % P1 = (A11 + A22) * (B11 + B22)
        LDA     $1,A11
        LDA     $2,A22
        LDA     $3,T1
        PUSHJ   $0,Add2
        LDA     $1,B11
        LDA     $2,B22
        LDA     $3,T2
        PUSHJ   $0,Add2
        LDA     $1,T1
        LDA     $2,T2
        LDA     $3,P1
        PUSHJ   $0,Stras2

        % P2 = (A21 + A22) * B11
        LDA     $1,A21
        LDA     $2,A22
        LDA     $3,T1
        PUSHJ   $0,Add2
        LDA     $1,T1
        LDA     $2,B11
        LDA     $3,P2
        PUSHJ   $0,Stras2

        % P3 = A11 * (B12 - B22)
        LDA     $1,B12
        LDA     $2,B22
        LDA     $3,T2
        PUSHJ   $0,Sub2
        LDA     $1,A11
        LDA     $2,T2
        LDA     $3,P3
        PUSHJ   $0,Stras2

        % P4 = A22 * (B21 - B11)
        LDA     $1,B21
        LDA     $2,B11
        LDA     $3,T2
        PUSHJ   $0,Sub2
        LDA     $1,A22
        LDA     $2,T2
        LDA     $3,P4
        PUSHJ   $0,Stras2

        % P5 = (A11 + A12) * B22
        LDA     $1,A11
        LDA     $2,A12
        LDA     $3,T1
        PUSHJ   $0,Add2
        LDA     $1,T1
        LDA     $2,B22
        LDA     $3,P5
        PUSHJ   $0,Stras2

        % P6 = (A21 - A11) * (B11 + B12)
        LDA     $1,A21
        LDA     $2,A11
        LDA     $3,T1
        PUSHJ   $0,Sub2
        LDA     $1,B11
        LDA     $2,B12
        LDA     $3,T2
        PUSHJ   $0,Add2
        LDA     $1,T1
        LDA     $2,T2
        LDA     $3,P6
        PUSHJ   $0,Stras2

        % P7 = (A12 - A22) * (B21 + B22)
        LDA     $1,A12
        LDA     $2,A22
        LDA     $3,T1
        PUSHJ   $0,Sub2
        LDA     $1,B21
        LDA     $2,B22
        LDA     $3,T2
        PUSHJ   $0,Add2
        LDA     $1,T1
        LDA     $2,T2
        LDA     $3,P7
        PUSHJ   $0,Stras2

        % 3) Combine into C11, C12, C21, C22
        % C11 = P1 + P4 - P5 + P7
        LDA     $1,P1
        LDA     $2,P4
        LDA     $3,T1
        PUSHJ   $0,Add2
        LDA     $1,T1
        LDA     $2,P5
        LDA     $3,T2
        PUSHJ   $0,Sub2
        LDA     $1,T2
        LDA     $2,P7
        LDA     $3,C11
        PUSHJ   $0,Add2

        % C12 = P3 + P5
        LDA     $1,P3
        LDA     $2,P5
        LDA     $3,C12
        PUSHJ   $0,Add2

        % C21 = P2 + P4
        LDA     $1,P2
        LDA     $2,P4
        LDA     $3,C21
        PUSHJ   $0,Add2

        % C22 = P1 - P2 + P3 + P6
        LDA     $1,P1
        LDA     $2,P2
        LDA     $3,T1
        PUSHJ   $0,Sub2
        LDA     $1,T1
        LDA     $2,P3
        LDA     $3,T2
        PUSHJ   $0,Add2
        LDA     $1,T2
        LDA     $2,P6
        LDA     $3,C22
        PUSHJ   $0,Add2

        % Write quadrants into MatC
        LDA     $1,C11
        LDA     $2,MatC
        SET     $3,0
        SET     $4,0
        PUSHJ   $0,PutQuad
        LDA     $1,C12
        LDA     $2,MatC
        SET     $3,0
        SET     $4,2
        PUSHJ   $0,PutQuad
        LDA     $1,C21
        LDA     $2,MatC
        SET     $3,2
        SET     $4,0
        PUSHJ   $0,PutQuad
        LDA     $1,C22
        LDA     $2,MatC
        SET     $3,2
        SET     $4,2
        PUSHJ   $0,PutQuad

        % 4) Compute naive MatRef = MatA * MatB and compare all 16 entries!
        LDA     $1,MatA
        LDA     $2,MatB
        LDA     $3,MatRef
        SET     $4,0            % i
1H      SET     $5,0            % j
2H      SET     $6,0            % sum
        SET     $7,0            % k
3H      SL      $8,$4,2
        ADD     $8,$8,$7
        SL      $8,$8,3
        LDO     $9,$1,$8
        SL      $10,$7,2
        ADD     $10,$10,$5
        SL      $10,$10,3
        LDO     $11,$2,$10
        MUL     $9,$9,$11
        ADD     $6,$6,$9
        ADD     $7,$7,1
        CMP     $255,$7,4
        BN      $255,3B
        SL      $8,$4,2
        ADD     $8,$8,$5
        SL      $8,$8,3
        STO     $6,$3,$8
        ADD     $5,$5,1
        CMP     $255,$5,4
        BN      $255,2B
        ADD     $4,$4,1
        CMP     $255,$4,4
        BN      $255,1B

        LDA     $4,MatC
        SET     $5,0            % matchCnt
        SET     $6,0
4H      SL      $7,$6,3
        LDO     $8,$4,$7
        LDO     $9,$3,$7
        CMP     $255,$8,$9
        BNZ     $255,5F
        ADD     $5,$5,1
5H      ADD     $6,$6,1
        CMP     $255,$6,16
        BN      $255,4B

        % Trace(MatC) = C[0] + C[5] + C[10] + C[15]
        LDO     $6,$4,0
        LDO     $7,$4,40
        ADD     $6,$6,$7
        LDO     $7,$4,80
        ADD     $6,$6,$7
        LDO     $7,$4,120
        ADD     $6,$6,$7

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $8,MulCnt
        PUSHJ   $7,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $8,$5
        PUSHJ   $7,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $8,$6
        PUSHJ   $7,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% GetQuad($0=src4x4, $1=dst2x2, $2=r0, $3=c0)
GetQuad SET     $4,0
1H      SET     $5,0
2H      ADD     $6,$2,$4
        SL      $6,$6,2
        ADD     $6,$6,$3
        ADD     $6,$6,$5
        SL      $6,$6,3
        LDO     $7,$0,$6
        SL      $8,$4,1
        ADD     $8,$8,$5
        SL      $8,$8,3
        STO     $7,$1,$8
        ADD     $5,$5,1
        CMP     $255,$5,2
        BN      $255,2B
        ADD     $4,$4,1
        CMP     $255,$4,2
        BN      $255,1B
        POP     0,0

% PutQuad($0=src2x2, $1=dst4x4, $2=r0, $3=c0)
PutQuad SET     $4,0
1H      SET     $5,0
2H      SL      $8,$4,1
        ADD     $8,$8,$5
        SL      $8,$8,3
        LDO     $7,$0,$8
        ADD     $6,$2,$4
        SL      $6,$6,2
        ADD     $6,$6,$3
        ADD     $6,$6,$5
        SL      $6,$6,3
        STO     $7,$1,$6
        ADD     $5,$5,1
        CMP     $255,$5,2
        BN      $255,2B
        ADD     $4,$4,1
        CMP     $255,$4,2
        BN      $255,1B
        POP     0,0

Add2    SET     $3,0
1H      SL      $4,$3,3
        LDO     $5,$0,$4
        LDO     $6,$1,$4
        ADD     $5,$5,$6
        STO     $5,$2,$4
        ADD     $3,$3,1
        CMP     $255,$3,4
        BN      $255,1B
        POP     0,0

Sub2    SET     $3,0
1H      SL      $4,$3,3
        LDO     $5,$0,$4
        LDO     $6,$1,$4
        SUB     $5,$5,$6
        STO     $5,$2,$4
        ADD     $3,$3,1
        CMP     $255,$3,4
        BN      $255,1B
        POP     0,0

% Stras2($0=X, $1=Y, $2=Z): 2x2 Strassen using EXACTLY 7 scalar MULs!
Stras2  LDO     $3,$0,0         % a
        LDO     $4,$0,8         % b
        LDO     $5,$0,16        % c
        LDO     $6,$0,24        % d
        LDO     $7,$1,0         % e
        LDO     $8,$1,8         % f
        LDO     $9,$1,16        % g
        LDO     $10,$1,24       % h

        ADD     $11,$3,$6       % a+d
        ADD     $12,$7,$10      % e+h
        MUL     $13,$11,$12     % m1 = (a+d)(e+h)
        ADD     $11,$5,$6
        MUL     $14,$11,$7      % m2 = (c+d)e
        SUB     $12,$8,$10
        MUL     $15,$3,$12      % m3 = a(f-h)
        SUB     $12,$9,$7
        MUL     $16,$6,$12      % m4 = d(g-e)
        ADD     $11,$3,$4
        MUL     $17,$11,$10     % m5 = (a+b)h
        SUB     $11,$5,$3
        ADD     $12,$7,$8
        MUL     $18,$11,$12     % m6 = (c-a)(e+f)
        SUB     $11,$4,$6
        ADD     $12,$9,$10
        MUL     $19,$11,$12     % m7 = (b-d)(g+h)

        LDO     $20,MulCnt
        ADD     $20,$20,7
        STO     $20,MulCnt

        ADD     $20,$13,$16
        SUB     $20,$20,$17
        ADD     $20,$20,$19
        STO     $20,$2,0        % z00 = m1+m4-m5+m7
        ADD     $20,$15,$17
        STO     $20,$2,8        % z01 = m3+m5
        ADD     $20,$14,$16
        STO     $20,$2,16       % z10 = m2+m4
        SUB     $20,$13,$14
        ADD     $20,$20,$15
        ADD     $20,$20,$18
        STO     $20,$2,24       % z11 = m1-m2+m3+m6
        POP     0,0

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
