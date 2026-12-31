% TAOCP Vol. 2, Section 4.6.3 - Algorithm A (Right-to-Left Binary Exponentiation)
% Computes modular powers (x^n mod m) in O(log n) multiplications using 128-bit
% MULU + DIVU reduction (overflow-free for any 64-bit modulus m!):
%   1) 2^10 mod 1000000007          = 1024
%   2) 3^1000 mod 1000000007        = 56888193
%   3) 7^1000000006 mod 1000000007  = 1  (Fermat's Little Theorem!)

        LOC     Data_Segment
        GREG    @
ModP    OCTA    1000000007
ExpFerm OCTA    1000000006
S1      BYTE    "TAOCP 4.6.3A  2^10 mod 1e9+7         = ",0
S2      BYTE    "TAOCP 4.6.3A  3^1000 mod 1e9+7       = ",0
S3      BYTE    "TAOCP 4.6.3A  7^(1e9+6) mod 1e9+7    = ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDO     $0,ModP         % keep ModP in $0 (preserved below hole $1!)

        % 1) 2^10 mod P
        LDA     $255,S1; TRAP 0,Fputs,StdOut
        SET     $2,2; SET $3,10; SET $4,$0
        PUSHJ   $1,ModPow
        SET     $3,$1; PUSHJ $2,PrintUInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        % 2) 3^1000 mod P
        LDA     $255,S2; TRAP 0,Fputs,StdOut
        SET     $2,3; SET $3,1000; SET $4,$0
        PUSHJ   $1,ModPow
        SET     $3,$1; PUSHJ $2,PrintUInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        % 3) 7^(P-1) mod P == 1
        LDA     $255,S3; TRAP 0,Fputs,StdOut
        SET     $2,7; LDO $3,ExpFerm; SET $4,$0
        PUSHJ   $1,ModPow
        SET     $3,$1; PUSHJ $2,PrintUInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        SET     $255,0
        TRAP    0,Halt,0

% --- TAOCP Algorithm 4.6.3A: ModPow($0=x, $1=n, $2=m) -> returns x^n mod m in $0 ---
% Y=$3 (result=1), Z=$4 (base=x mod m), N=$1
ModPow  PUT     rD,0
        DIVU    $4,$0,$2
        GET     $4,rR           % Z <- x mod m
        SET     $3,1            % A1: Y <- 1
A2      BZ      $1,A5           % if N == 0 return Y
        BEV     $1,A4           % A2: if N is even, skip multiply
        % A3: Y <- (Y * Z) mod m using 128-bit MULU + rH -> rD + DIVU
        MULU    $5,$3,$4
        GET     $6,rH
        PUT     rD,$6
        DIVU    $5,$5,$2
        GET     $3,rR
A4      SRU     $1,$1,1         % N <- floor(N / 2)
        BZ      $1,A5           % A4: if N == 0 return Y
        % A5: Z <- (Z * Z) mod m
        MULU    $5,$4,$4
        GET     $6,rH
        PUT     rD,$6
        DIVU    $5,$5,$2
        GET     $4,rR
        JMP     A2
A5      SET     $0,$3
        POP     1,0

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
