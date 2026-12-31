% TAOCP Vol. 2, Section 4.3.3 Exercise 8 [25]
% Number-Theoretic Transform (NTT / Exact Modular FFT over F_17, N = 8):
%   Prime p = 17, primitive 8th root of unity w = 9 (since 9^2 = 81 = 13, 9^4 = 16 = -1, 9^8 = 1 mod 17;
%   inverse root w^-1 = 2 since 9*2 = 18 = 1 mod 17; N^-1 = 8^-1 = 15 mod 17).
%   Multiplies A(x) = 1 + 2x + 3x^2 + 4x^3 by B(x) = 2 + x + 2x^2 + x^3 via O(N log N) NTT:
%     Exact product = 2 + 5x + 10x^2 + 16x^3 + 12x^4 + 11x^5 + 4x^6 (all coeffs < 17)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 4.3.3-8 [25] NTT(F_17, N=8) A*B:",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
P       IS      17
N       IS      8
VecA    OCTA    1,2,3,4,0,0,0,0
VecB    OCTA    2,1,2,1,0,0,0,0
% Bit-reversal permutation for N=8: [0,4,2,6,1,5,3,7]
BitRev  OCTA    0,4,2,6,1,5,3,7
        GREG    @
% Forward powers w^k mod 17 (w=9): [1, 9, 13, 15, 16, 8, 4, 2]
PowFwd  OCTA    1,9,13,15,16,8,4,2
% Inverse powers w^-k mod 17 (w^-1=2): [1, 2, 4, 8, 16, 15, 13, 9]
PowInv  OCTA    1,2,4,8,16,15,13,9

        LOC     #100
Main    % 1) Forward NTT(VecA) and NTT(VecB)
        LDA     $1,VecA
        LDA     $2,PowFwd
        PUSHJ   $0,NTT8

        LDA     $1,VecB
        LDA     $2,PowFwd
        PUSHJ   $0,NTT8

        % 2) Pointwise multiply VecA[i] = (VecA[i] * VecB[i]) mod 17
        LDA     $0,VecA
        LDA     $1,VecB
        SET     $2,0
1H      SL      $3,$2,3
        LDO     $4,$0,$3
        LDO     $5,$1,$3
        MUL     $4,$4,$5
        DIV     $255,$4,P
        GET     $4,rR
        STO     $4,$0,$3
        ADD     $2,$2,1
        CMP     $255,$2,N
        BN      $255,1B

        % 3) Inverse NTT(VecA) and scale by N^-1 = 15 mod 17
        LDA     $3,VecA
        LDA     $4,PowInv
        PUSHJ   $2,NTT8

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $2,0
2H      SL      $3,$2,3
        LDO     $4,$0,$3
        MUL     $4,$4,15        % * 8^-1 mod 17
        DIV     $255,$4,P
        GET     $4,rR
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $6,$4
        PUSHJ   $5,PrintUInt
        ADD     $2,$2,1
        CMP     $255,$2,7       % print degree 0..6 (7 terms)
        BN      $255,2B

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% NTT8($0 = vecPtr, $1 = rootPowersPtr): in-place Cooley-Tukey radix-2 NTT mod 17
NTT8    % Bit-reversal permutation: swap vec[i] with vec[BitRev[i]] when i < BitRev[i]
        LDA     $2,BitRev
        SET     $3,0
1H      SL      $4,$3,3
        LDO     $5,$2,$4        % j = BitRev[i]
        CMP     $255,$3,$5
        BNN     $255,2F
        SL      $6,$5,3
        LDO     $7,$0,$4
        LDO     $8,$0,$6
        STO     $8,$0,$4
        STO     $7,$0,$6
2H      ADD     $3,$3,1
        CMP     $255,$3,N
        BN      $255,1B

        % Butterfly stages: len = 2, 4, 8 (half = 1, 2, 4; stride in rootPowers = 8/len = 4, 2, 1)
        SET     $3,2            % len = 2
Stage   CMP     $255,$3,N
        BP      $255,NttDone
        SR      $4,$3,1         % half = len / 2
        SET     $5,N
        DIV     $5,$5,$3        % wStride = 8 / len
        SET     $6,0            % base = 0
Block   CMP     $255,$6,N
        BNN     $255,NextStg
        SET     $7,0            % j = 0..half-1
Butt    CMP     $255,$7,$4
        BNN     $255,NextBlk
        MUL     $8,$7,$5        % wIdx = j * wStride
        SL      $8,$8,3
        LDO     $9,$1,$8        % w = Pow[wIdx]
        ADD     $10,$6,$7       % idxU = base + j
        ADD     $11,$10,$4      % idxV = base + j + half
        SL      $12,$10,3
        LDO     $13,$0,$12      % u
        SL      $14,$11,3
        LDO     $15,$0,$14      % v
        MUL     $15,$15,$9      % v * w mod 17
        DIV     $255,$15,P
        GET     $15,rR
        ADD     $16,$13,$15     % (u + v*w) mod 17
        CMP     $255,$16,P
        BN      $255,3F
        SUB     $16,$16,P
3H      SUB     $17,$13,$15     % (u - v*w) mod 17
        BNN     $17,4F
        ADD     $17,$17,P
4H      STO     $16,$0,$12
        STO     $17,$0,$14
        ADD     $7,$7,1
        JMP     Butt
NextBlk ADD     $6,$6,$3
        JMP     Block
NextStg SL      $3,$3,1
        JMP     Stage
NttDone POP     0,0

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
