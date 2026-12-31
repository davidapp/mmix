% TAOCP Vol. 2, Section 4.6.4 / 4.3.3 Exercise 32 [32]
% Cooley-Tukey Radix-2 IEEE-754 Complex FFT & Inverse FFT (N=8 Polynomial Convolution!):
%   Multiplies A(x) = 1 + 2x + 3x^2 + 4x^3 and B(x) = 2 + 1x + 0x^2 + 3x^3 via IEEE-754 Complex FFT!
%   Uses exact precomputed 8th roots of unity w_8^k = cos(2*pi*k/8) - i*sin(2*pi*k/8) (sqrt(2)/2!)
%   with bit-reversal permutation + 3 radix-2 butterfly stages (O(N log N)) -> pointwise complex mul
%   -> Inverse FFT (conjugate twiddles + divide by 8) -> rounds to exact integer coefficients:
%     A(x)*B(x) = 2 + 5x + 8x^2 + 14x^3 + 10x^4 + 9x^5 + 12x^6!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 4.6.4-32 [32] Complex Radix-2 FFT (N=8) A*B: ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
N       IS      8
% IEEE-754 constants
F_0     OCTA    #0000000000000000       % 0.0
F_1     OCTA    #3FF0000000000000       % 1.0
F_M1    OCTA    #BFF0000000000000       % -1.0
F_S2    OCTA    #3FE6A09E667F3BCD       % +sqrt(2)/2 = 0.7071067811865476
F_MS2   OCTA    #BFE6A09E667F3BCD       % -sqrt(2)/2
F_Inv8  OCTA    #3FC0000000000000       % 1/8 = 0.125
F_Half  OCTA    #3FE0000000000000       % 0.5
SignBit OCTA    #8000000000000000
% Bit-reversal table for N=8: 0,4,2,6,1,5,3,7
BitRev  OCTA    0,4,2,6,1,5,3,7
        GREG    @
% Forward twiddle factors W_8^k = exp(-2*pi*i*k/8) for k=0..3: (1,0), (s2,-s2), (0,-1), (-s2,-s2)
WRe     OCTA    #3FF0000000000000, #3FE6A09E667F3BCD, #0000000000000000, #BFE6A09E667F3BCD
WIm     OCTA    #0000000000000000, #BFE6A09E667F3BCD, #BFF0000000000000, #BFE6A09E667F3BCD
% Input integer coeffs A and B (zero-padded to N=8)
InA     OCTA    1,2,3,4, 0,0,0,0
InB     OCTA    2,1,0,3, 0,0,0,0
        GREG    @
ARe     LOC     @+64
AIm     LOC     @+64
BRe     LOC     @+64
BIm     LOC     @+64

        LOC     #100
Main    % Load A & B into complex IEEE-754 arrays (zero imaginary parts)
        LDA     $0,InA
        LDA     $1,InB
        LDA     $2,ARe
        LDA     $3,AIm
        LDA     $4,BRe
        LDA     $5,BIm
        LDO     $6,F_0
        SET     $7,0
1H      SL      $8,$7,3
        LDO     $9,$0,$8
        FLOT    $9,$9
        STO     $9,$2,$8
        STO     $6,$3,$8
        LDO     $9,$1,$8
        FLOT    $9,$9
        STO     $9,$4,$8
        STO     $6,$5,$8
        ADD     $7,$7,1
        CMP     $255,$7,N
        BN      $255,1B

        % 1) Forward FFT(A) & Forward FFT(B)
        SET     $8,$2
        SET     $9,$3
        SET     $10,0           % inv = 0 (forward)
        PUSHJ   $7,FFT8

        SET     $8,$4
        SET     $9,$5
        SET     $10,0
        PUSHJ   $7,FFT8

        % 2) Pointwise complex multiplication: A[k] = A[k] * B[k]
        SET     $7,0
2H      SL      $8,$7,3
        LDO     $9,$2,$8        % ar
        LDO     $10,$3,$8       % ai
        LDO     $11,$4,$8       % br
        LDO     $12,$5,$8       % bi
        FMUL    $13,$9,$11      % ar*br
        FMUL    $14,$10,$12     % ai*bi
        FSUB    $13,$13,$14     % cr = ar*br - ai*bi
        FMUL    $14,$9,$12      % ar*bi
        FMUL    $15,$10,$11     % ai*br
        FADD    $14,$14,$15     % ci = ar*bi + ai*br
        STO     $13,$2,$8
        STO     $14,$3,$8
        ADD     $7,$7,1
        CMP     $255,$7,N
        BN      $255,2B

        % 3) Inverse FFT(A)
        SET     $8,$2
        SET     $9,$3
        SET     $10,1           % inv = 1 (conjugate twiddles + scale by 1/8)
        PUSHJ   $7,FFT8

        % 4) Print rounded integer coefficients c0..c6!
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $6,F_Half
        SET     $7,0
3H      BZ      $7,4F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
4H      SL      $8,$7,3
        LDO     $9,$2,$8        % real part
        FADD    $9,$9,$6        % + 0.5
        FIX     $11,1,$9        % truncate -> rounded integer!
        PUSHJ   $10,PrintUInt
        ADD     $7,$7,1
        CMP     $255,$7,7
        BN      $255,3B

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% FFT8($0 = RePtr, $1 = ImPtr, $2 = invFlag: 0=fwd, 1=inv)
FFT8    % Step 1: In-place bit-reversal permutation (swap i < rev[i])
        LDA     $3,BitRev
        SET     $4,0
1H      SL      $5,$4,3
        LDO     $6,$3,$5        % j = BitRev[i]
        CMP     $255,$4,$6
        BNN     $255,2F
        SL      $7,$6,3
        LDO     $8,$0,$5
        LDO     $9,$0,$7
        STO     $9,$0,$5
        STO     $8,$0,$7
        LDO     $8,$1,$5
        LDO     $9,$1,$7
        STO     $9,$1,$5
        STO     $8,$1,$7
2H      ADD     $4,$4,1
        CMP     $255,$4,N
        BN      $255,1B

        % Step 2: 3 Cooley-Tukey butterfly stages: len = 2, 4, 8 (half = 1, 2, 4; step = 4, 2, 1)
        LDA     $3,WRe
        LDA     $4,WIm
        LDO     $5,SignBit
        SET     $6,2            % len = 2, 4, 8
StageLp CMP     $255,$6,N
        BP      $255,ScaleOut
        SRU     $7,$6,1         % half = len / 2
        SET     $8,N
        DIVU    $8,$8,$6        % twiddle stride = 8 / len
        SET     $9,0            % base i = 0, len, 2*len, ...
GrpLp   CMP     $255,$9,N
        BNN     $255,NxtStg
        SET     $10,0           % j = 0 .. half-1
BflyLp  CMP     $255,$10,$7
        BNN     $255,NxtGrp
        MUL     $11,$10,$8      % twIdx = j * stride in 0..3
        SL      $11,$11,3
        LDO     $12,$3,$11      % wr
        LDO     $13,$4,$11      % wi (negate if inv == 1!)
        BZ      $2,3F
        XOR     $13,$13,$5      % conjugate twiddle!
3H      ADD     $14,$9,$10      % idx1 = i + j
        ADD     $15,$14,$7      % idx2 = i + j + half
        SL      $14,$14,3
        SL      $15,$15,3
        LDO     $16,$0,$14      % ur
        LDO     $17,$1,$14      % ui
        LDO     $18,$0,$15      % vr
        LDO     $19,$1,$15      % vi
        % t = w * v
        FMUL    $20,$12,$18     % wr*vr
        FMUL    $21,$13,$19     % wi*vi
        FSUB    $20,$20,$21     % tr
        FMUL    $21,$12,$19     % wr*vi
        FMUL    $22,$13,$18     % wi*vr
        FADD    $21,$21,$22     % ti
        % A[idx1] = u + t; A[idx2] = u - t
        FADD    $22,$16,$20
        FADD    $23,$17,$21
        STO     $22,$0,$14
        STO     $23,$1,$14
        FSUB    $22,$16,$20
        FSUB    $23,$17,$21
        STO     $22,$0,$15
        STO     $23,$1,$15
        ADD     $10,$10,1
        JMP     BflyLp
NxtGrp  ADD     $9,$9,$6
        JMP     GrpLp
NxtStg  SL      $6,$6,1
        JMP     StageLp

ScaleOut BZ     $2,FFTEnd
        LDO     $6,F_Inv8
        SET     $7,0
4H      SL      $8,$7,3
        LDO     $9,$0,$8
        FMUL    $9,$9,$6
        STO     $9,$0,$8
        LDO     $9,$1,$8
        FMUL    $9,$9,$6
        STO     $9,$1,$8
        ADD     $7,$7,1
        CMP     $255,$7,N
        BN      $255,4B
FFTEnd  POP     0,0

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
