% TAOCP Vol. 2, Section 4.6.3 Exercise 26 [M22]
% Fast O(log n) 2x2 Matrix Exponentiation for Fibonacci Numbers:
%   [[1, 1], [1, 0]]^n = [[F_{n+1}, F_n], [F_n, F_{n-1}]]
% Computes exact 64-bit Fibonacci numbers:
%   F_50 = 12586269025, F_90 = 2880067194370816120 in ~200 instructions!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 4.6.3-26 [M22] Matrix Fib: F_50=",0
Mid     BYTE    ", F_90=",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $1,50
        PUSHJ   $0,MatFib
        SET     $1,$0
        PUSHJ   $0,PrintUInt

        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        SET     $1,90
        PUSHJ   $0,MatFib
        SET     $1,$0
        PUSHJ   $0,PrintUInt

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% MatFib($0 = n) -> $0 = F_n via binary powering of [[1,1],[1,0]]
% Result matrix R = (r00=$1, r01=$2, r10=$3, r11=$4) = Identity
% Base   matrix B = (b00=$5, b01=$6, b10=$7, b11=$8) = [[1,1],[1,0]]
MatFib  SET     $1,1
        SET     $2,0
        SET     $3,0
        SET     $4,1
        SET     $5,1
        SET     $6,1
        SET     $7,1
        SET     $8,0
1H      BZ      $0,Done
        AND     $255,$0,1
        BZ      $255,2F
        % R = R * B
        MULU    $9,$1,$5
        MULU    $10,$2,$7
        ADDU    $9,$9,$10       % nr00
        MULU    $10,$1,$6
        MULU    $11,$2,$8
        ADDU    $10,$10,$11     % nr01
        MULU    $11,$3,$5
        MULU    $12,$4,$7
        ADDU    $11,$11,$12     % nr10
        MULU    $12,$3,$6
        MULU    $13,$4,$8
        ADDU    $12,$12,$13     % nr11
        SET     $1,$9
        SET     $2,$10
        SET     $3,$11
        SET     $4,$12
2H      SRU     $0,$0,1
        BZ      $0,Done
        % B = B * B
        MULU    $9,$5,$5
        MULU    $10,$6,$7
        ADDU    $9,$9,$10       % nb00
        MULU    $10,$5,$6
        MULU    $11,$6,$8
        ADDU    $10,$10,$11     % nb01
        MULU    $11,$7,$5
        MULU    $12,$8,$7
        ADDU    $11,$11,$12     % nb10
        MULU    $12,$7,$6
        MULU    $13,$8,$8
        ADDU    $12,$12,$13     % nb11
        SET     $5,$9
        SET     $6,$10
        SET     $7,$11
        SET     $8,$12
        JMP     1B
Done    SET     $0,$2           % R[0][1] = F_n
        POP     1,0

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
