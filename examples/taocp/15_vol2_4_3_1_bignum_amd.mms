% TAOCP Vol. 2, Section 4.3.1 - Classical Multi-Precision Algorithms (A, S, M, D)
% Demonstrates 256-bit (4-limb, base 2^64, little-endian limb order) arithmetic:
%   Algorithm A: 256-bit Addition    A + B
%   Algorithm S: 256-bit Subtraction (A + B) - B == A
%   Algorithm M: 128x128->256-bit Multiplication C * D using MULU + rH
%   Algorithm D: 256/64-bit Short Division A / 1000000007 using DIVU + rD/rR

        LOC     Data_Segment
        GREG    @
% 256-bit operands in little-endian 64-bit limb order [limb0..limb3]
BigA    OCTA    #ffffffffffffffff,#0123456789abcdef,#fedcba9876543210,#123456789abcdef0
BigB    OCTA    #0000000000000005,#0000000000000003,#0000000000000002,#0000000000000001
BigC    OCTA    #8000000000000001,#0000000000000001
BigD    OCTA    #0000000000000003,#0000000000000002
Divisor OCTA    1000000007

        GREG    @
SumAB   LOC     @+32            % 4 limbs
DiffA   LOC     @+32            % 4 limbs
ProdCD  LOC     @+32            % 4 limbs
QuotA   LOC     @+32            % 4 limbs
LblA    BYTE    "4.3.1A A+B     = #",0
LblS    BYTE    "4.3.1S (A+B)-B = #",0
LblM    BYTE    "4.3.1M C*D     = #",0
LblDq   BYTE    "4.3.1D A/1e9+7 = #",0
LblDr   BYTE    " rem ",0
NL      BYTE    10,0
        GREG    @
HexDig  BYTE    "0123456789abcdef"
HexBuf  LOC     @+24
NumBuf  LOC     @+32

        LOC     #100
Main    % --- Algorithm 4.3.1A: SumAB = BigA + BigB ---
        LDA     $0,BigA
        LDA     $1,BigB
        LDA     $2,SumAB
        SET     $3,0            % carry = 0
        SET     $4,0            % byte offset 0,8,16,24
AddLp   LDOU    $5,$0,$4        % u_j
        LDOU    $6,$1,$4        % v_j
        ADDU    $7,$5,$6        % s1 = u_j + v_j
        CMPU    $8,$7,$5        % c1 = (s1 < u_j) ? 1 : 0
        ZSN     $8,$8,1
        ADDU    $9,$7,$3        % w_j = s1 + carry
        CMPU    $10,$9,$7       % c2 = (w_j < s1) ? 1 : 0
        ZSN     $10,$10,1
        ADDU    $3,$8,$10       % new carry
        STOU    $9,$2,$4
        ADDU    $4,$4,8
        CMP     $255,$4,32
        PBN     $255,AddLp

        LDA     $255,LblA; TRAP 0,Fputs,StdOut
        LDA     $11,SumAB; PUSHJ $10,PrintHex256
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        % --- Algorithm 4.3.1S: DiffA = SumAB - BigB (verifies == BigA) ---
        LDA     $0,SumAB
        LDA     $1,BigB
        LDA     $2,DiffA
        SET     $3,0            % borrow = 0
        SET     $4,0
SubLp   LDOU    $5,$0,$4        % u_j
        LDOU    $6,$1,$4        % v_j
        SUBU    $7,$5,$6        % d1 = u_j - v_j
        CMPU    $8,$5,$6        % b1 = (u_j < v_j) ? 1 : 0
        ZSN     $8,$8,1
        SUBU    $9,$7,$3        % w_j = d1 - borrow
        CMPU    $10,$7,$3       % b2 = (d1 < borrow) ? 1 : 0
        ZSN     $10,$10,1
        ADDU    $3,$8,$10       % new borrow
        STOU    $9,$2,$4
        ADDU    $4,$4,8
        CMP     $255,$4,32
        PBN     $255,SubLp

        LDA     $255,LblS; TRAP 0,Fputs,StdOut
        LDA     $11,DiffA; PUSHJ $10,PrintHex256
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        % --- Algorithm 4.3.1M: ProdCD = BigC (2 limbs) * BigD (2 limbs) -> 4 limbs ---
        LDA     $0,BigC
        LDA     $1,BigD
        LDA     $2,ProdCD
        SET     $4,0            % j = 0..1 (limb of D)
MulJ    SLU     $12,$4,3
        LDOU    $6,$1,$12       % v_j
        SET     $3,0            % k = 0 (carry limb)
        SET     $5,0            % i = 0..1 (limb of C)
MulI    SLU     $13,$5,3
        LDOU    $7,$0,$13       % u_i
        MULU    $8,$7,$6        % lo = low(u_i * v_j), rH = high
        GET     $9,rH           % hi
        ADDU    $14,$4,$5       % idx = i + j
        SLU     $14,$14,3
        LDOU    $15,$2,$14      % w[i+j]
        % w_new = w[i+j] + lo + k, carry_hi = hi + carries
        ADDU    $16,$15,$8
        CMPU    $17,$16,$15
        ZSN     $17,$17,1
        ADDU    $9,$9,$17
        ADDU    $15,$16,$3
        CMPU    $17,$15,$16
        ZSN     $17,$17,1
        ADDU    $3,$9,$17       % k <- hi + carries
        STOU    $15,$2,$14
        ADDU    $5,$5,1
        CMP     $255,$5,2
        PBN     $255,MulI
        % w[j + 2] <- k
        ADDU    $14,$4,2
        SLU     $14,$14,3
        STOU    $3,$2,$14
        ADDU    $4,$4,1
        CMP     $255,$4,2
        PBN     $255,MulJ

        LDA     $255,LblM; TRAP 0,Fputs,StdOut
        LDA     $11,ProdCD; PUSHJ $10,PrintHex256
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        % --- Algorithm 4.3.1D (Short Division): BigA / 1000000007 -> QuotA, rem ---
        LDA     $0,BigA
        LDA     $2,QuotA
        LDOU    $6,Divisor
        SET     $3,0            % rem = 0
        SET     $4,24           % top-down byte offset: 24, 16, 8, 0
DivLp   LDOU    $5,$0,$4        % limb
        PUT     rD,$3           % high dividend = previous remainder!
        DIVU    $7,$5,$6        % (rem * 2^64 + limb) / Divisor
        GET     $3,rR           % new remainder
        STOU    $7,$2,$4
        SUB     $4,$4,8
        PBNN    $4,DivLp

        LDA     $255,LblDq; TRAP 0,Fputs,StdOut
        LDA     $11,QuotA; PUSHJ $10,PrintHex256
        LDA     $255,LblDr; TRAP 0,Fputs,StdOut
        SET     $11,$3          % remainder = 986826192
        PUSHJ   $10,PrintUInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% PrintHex256($0 = address of 4 little-endian 64-bit limbs)
PrintHex256 GET $1,rJ
        SET     $2,24
1H      LDOU    $4,$0,$2
        PUSHJ   $3,PrintHex64
        SUB     $2,$2,8
        PBNN    $2,1B
        PUT     rJ,$1
        POP     0,0

PrintHex64 LDA  $1,HexBuf
        LDA     $2,HexDig
        SET     $3,15
1H      AND     $4,$0,#f
        LDBU    $5,$2,$4
        STBU    $5,$1,$3
        SRU     $0,$0,4
        SUB     $3,$3,1
        PBNN    $3,1B
        SET     $4,0
        STBU    $4,$1,16
        SET     $255,$1
        TRAP    0,Fputs,StdOut
        POP     0,0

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
