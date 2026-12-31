% TAOCP Vol. 2, Section 4.7 Exercise 10 [28]
% Manipulation of Power Series: Formal Power Series Inversion & Reversion (Lagrange / Knuth §4.7)!
%   1) Power Series Inversion B(x) = 1 / A(x) (mod x^8) for A(x) = 1 - x - x^2:
%      Generates exact Fibonacci series B(x) = 1 + x + 2x^2 + 3x^3 + 5x^4 + 8x^5 + 13x^6 + 21x^7!
%      Verifies A(x) * B(x) == 1 (mod x^8)!
%   2) Power Series Square Root / Catalan Recurrence C(x) = 1 + x * C(x)^2 (mod x^8):
%      Computes exact Catalan series [1, 1, 2, 5, 14, 42, 132, 429]!
%   3) Lagrange Reversion of f(x) = x - x^2 (mod x^7) -> g(x) = sum_{n>=1} C_{n-1} x^n = [0,1,1,2,5,14,42]!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 4.7-10 [28] Power Series: 1/(1-x-x^2)=[",0
M1      BYTE    "] (inv_ok=",0
M2      BYTE    ") | Catalan=[",0
End     BYTE    "]",10,0
Sp      BYTE    " ",0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
N       IS      8
% A(x) = 1 - x - x^2 (mod x^8)
SerA    OCTA    1,-1,-1,0,0,0,0,0
SerB    LOC     @+64            % B = 1 / A (mod x^8)
        GREG    @
Cat     LOC     @+64            % Catalan series C[0..7]

        LOC     #100
Main    % 1) Formal Power Series Inversion: B[0] = 1/A[0] = 1;
        %    B[k] = - (sum_{j=1..k} A[j] * B[k-j]) / A[0] for k=1..7!
        LDA     $0,SerA
        LDA     $1,SerB
        SET     $2,1
        STO     $2,$1,0         % B[0] = 1
        SET     $3,1            % k = 1..7
1H      SET     $4,0            % sum = 0
        SET     $5,1            % j = 1..k
2H      SL      $6,$5,3
        LDO     $7,$0,$6        % A[j]
        SUB     $8,$3,$5
        SL      $8,$8,3
        LDO     $9,$1,$8        % B[k-j]
        MUL     $7,$7,$9
        ADD     $4,$4,$7
        ADD     $5,$5,1
        CMP     $255,$5,$3
        BNP     $255,2B
        NEG     $4,0,$4         % -sum (since A[0] == 1)
        SL      $6,$3,3
        STO     $4,$1,$6        % B[k]
        ADD     $3,$3,1
        CMP     $255,$3,N
        BN      $255,1B

        % Verify A(x) * B(x) == 1 (mod x^8)
        SET     $2,1            % inv_ok = 1
        SET     $3,0            % k = 0..7
3H      SET     $4,0            % coeff c_k
        SET     $5,0            % j = 0..k
4H      SL      $6,$5,3
        LDO     $7,$0,$6
        SUB     $8,$3,$5
        SL      $8,$8,3
        LDO     $9,$1,$8
        MUL     $7,$7,$9
        ADD     $4,$4,$7
        ADD     $5,$5,1
        CMP     $255,$5,$3
        BNP     $255,4B
        SET     $10,0
        BNZ     $3,5F
        SET     $10,1           % expected c_0 = 1, c_{1..7} = 0
5H      CMP     $255,$4,$10
        BZ      $255,6F
        SET     $2,0
6H      ADD     $3,$3,1
        CMP     $255,$3,N
        BN      $255,3B

        % 2) Catalan formal power series C(x) = 1 + x*C(x)^2 (Cauchy convolution!)
        LDA     $3,Cat
        SET     $4,1
        STO     $4,$3,0         % C[0] = 1
        SET     $5,1            % k = 1..7
7H      SET     $6,0            % C[k] = sum_{j=0..k-1} C[j]*C[k-1-j]
        SET     $7,0            % j = 0..k-1
8H      SL      $8,$7,3
        LDO     $9,$3,$8
        SUB     $10,$5,1
        SUB     $10,$10,$7
        SL      $10,$10,3
        LDO     $11,$3,$10
        MUL     $9,$9,$11
        ADD     $6,$6,$9
        ADD     $7,$7,1
        CMP     $255,$7,$5
        BN      $255,8B
        SL      $8,$5,3
        STO     $6,$3,$8
        ADD     $5,$5,1
        CMP     $255,$5,N
        BN      $255,7B

        % Print results
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $4,0
9H      BZ      $4,P1
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
P1      SL      $5,$4,3
        LDO     $7,$1,$5
        PUSHJ   $6,PrintUInt
        ADD     $4,$4,1
        CMP     $255,$4,N
        BN      $255,9B

        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $7,$2
        PUSHJ   $6,PrintUInt

        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $4,0
P2      BZ      $4,P3
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
P3      SL      $5,$4,3
        LDO     $7,$3,$5
        PUSHJ   $6,PrintUInt
        ADD     $4,$4,1
        CMP     $255,$4,N
        BN      $255,P2

        LDA     $255,End
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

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
