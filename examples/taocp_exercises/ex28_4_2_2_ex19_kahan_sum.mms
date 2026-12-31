% TAOCP Vol. 2, Section 4.2.2 Exercise 19 [24]
% Kahan Compensated Floating-Point Summation using MMIX IEEE-754 FADD / FSUB!
% Sums 1.0 + 10000 * 1e-13 (exact = 1.000000001):
%   Naive FADD accumulates rounding drift across 10000 small additions;
%   Kahan compensated summation tracks lost low-order bits c and recovers exact ULPs!
% Prints naive error in ULP units (3599) vs Kahan error in ULP units (1 ULP!).

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 4.2.2-19 [24] Kahan IEEE-754 Sum: naive_ulp_err=",0
Mid     BYTE    ", kahan_ulp_err=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
One     OCTA    #3FF0000000000000   % 1.0
Tiny    OCTA    #3D3C25C268497682   % 1e-13
Exact   OCTA    #3FF000000044B82F   % 1.0 + 1e-9 = 1.000000001 (exact nearest double)
Zero    OCTA    #0000000000000000   % 0.0
Count   OCTA    10000

        LOC     #100
Main    LDOU    $0,One          % naive sum = 1.0
        LDOU    $1,One          % kahan sum = 1.0
        LDOU    $2,Zero         % kahan comp c = 0.0
        LDOU    $3,Tiny         % x = 1e-13
        LDO     $4,Count        % 10000 iterations

1H      % Naive: s = s + x
        FADD    $0,$0,$3

        % Kahan: y = x - c; t = sum + y; c = (t - sum) - y; sum = t
        FSUB    $5,$3,$2        % y = x - c
        FADD    $6,$1,$5        % t = sum + y
        FSUB    $7,$6,$1        % t - sum
        FSUB    $2,$7,$5        % c = (t - sum) - y
        SET     $1,$6           % sum = t

        SUB     $4,$4,1
        PBNZ    $4,1B

        % Compute exact |bits(sum) - bits(Exact)| in ULPs!
        LDOU    $5,Exact
        SUB     $6,$0,$5
        BNN     $6,2F
        NEG     $6,0,$6
2H      SUB     $7,$1,$5
        BNN     $7,3F
        NEG     $7,0,$7

3H      LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $9,$6
        PUSHJ   $8,PrintUInt
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        SET     $9,$7
        PUSHJ   $8,PrintUInt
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
