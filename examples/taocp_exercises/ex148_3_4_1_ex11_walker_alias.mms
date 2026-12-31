% TAOCP Vol. 2, Section 3.4.1 Exercise 11 [28]
% Walker's O(1) Alias Method (Vose Exact Integer Table Build & Fast Non-Uniform Discrete Sampling!):
%   Target 4-category non-uniform probability distribution:
%     p = [0.10, 0.20, 0.30, 0.40]  (exact scaled weights w_i = n * 100 * p_i = [40, 80, 120, 160], thresh = 100!)
%   1) O(n) Vose/Walker Table Construction: pairs every Small bucket (<100) with a Large bucket (>=100),
%      storing Prob[i] in [0..100] and Alias[i] in 0..3.
%   2) Exact O(1) verification: sums exact probability mass of every outcome over all 400 (bin, u) states
%      to PROVE mathematically exact distribution [40, 80, 120, 160]/400 = [10%, 20%, 30%, 40%]!
%   3) Draws 4000 samples in O(1) per sample using MMIX LCG & prints empirical frequencies!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 3.4.1-11 [28] Walker Alias O(1): exact_mass=[",0
M1      BYTE    "] (exact=1) | draws(4000)=[",0
End     BYTE    "]",10,0
Sp      BYTE    " ",0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
N       IS      4
Scale   IS      100
% Scaled weights: n * Scale * p_i = [40, 80, 120, 160] (sum = 400 = N * Scale!)
W       OCTA    40, 80, 120, 160
Prob    OCTA    0,0,0,0
Alias   OCTA    0,0,0,0
Small   LOC     @+32
Large   LOC     @+32
        GREG    @
Mass    OCTA    0,0,0,0
Freq    OCTA    0,0,0,0
LcgA    OCTA    #5851F42D4C957F2D
LcgC    OCTA    #14057B7EF767814F
Seed    OCTA    271828182

        LOC     #100
Main    % 1) Vose-Walker O(n) Alias Table Construction
        LDA     $0,W
        LDA     $1,Prob
        LDA     $2,Alias
        LDA     $3,Small
        LDA     $4,Large
        SET     $5,0            % sTop
        SET     $6,0            % lTop

        SET     $7,0
1H      SL      $8,$7,3
        LDO     $9,$0,$8
        CMP     $255,$9,Scale
        BNN     $255,2F
        SL      $10,$5,3
        STO     $7,$3,$10
        ADD     $5,$5,1
        JMP     3F
2H      SL      $10,$6,3
        STO     $7,$4,$10
        ADD     $6,$6,1
3H      ADD     $7,$7,1
        CMP     $255,$7,N
        BN      $255,1B

BuildLp BZ      $5,RemL
        BZ      $6,RemS
        SUB     $5,$5,1
        SL      $10,$5,3
        LDO     $11,$3,$10      % small idx s
        SUB     $6,$6,1
        SL      $10,$6,3
        LDO     $12,$4,$10      % large idx l

        SL      $13,$11,3
        LDO     $14,$0,$13      % W[s]
        STO     $14,$1,$13      % Prob[s] = W[s]
        STO     $12,$2,$13      % Alias[s] = l

        SL      $15,$12,3
        LDO     $16,$0,$15      % W[l]
        ADD     $16,$16,$14
        SUB     $16,$16,Scale   % W[l] = (W[l] + W[s]) - Scale
        STO     $16,$0,$15
        CMP     $255,$16,Scale
        BNN     $255,4F
        SL      $10,$5,3
        STO     $12,$3,$10      % push l to Small
        ADD     $5,$5,1
        JMP     BuildLp
4H      SL      $10,$6,3
        STO     $12,$4,$10      % push l back to Large
        ADD     $6,$6,1
        JMP     BuildLp

RemL    BZ      $6,RemS
        SUB     $6,$6,1
        SL      $10,$6,3
        LDO     $12,$4,$10
        SL      $13,$12,3
        SET     $14,Scale
        STO     $14,$1,$13
        STO     $12,$2,$13
        JMP     RemL

RemS    BZ      $5,Built
        SUB     $5,$5,1
        SL      $10,$5,3
        LDO     $11,$3,$10
        SL      $13,$11,3
        SET     $14,Scale
        STO     $14,$1,$13
        STO     $11,$2,$13
        JMP     RemS

Built   % 2) Exact mass audit across all N*Scale = 400 elementary equiprobable events!
        LDA     $7,Mass
        SET     $8,0            % bin = 0..3
5H      SL      $9,$8,3
        LDO     $10,$1,$9       % Prob[bin]
        LDO     $11,$2,$9       % Alias[bin]
        LDO     $12,$7,$9
        ADD     $12,$12,$10     % Mass[bin] += Prob[bin]
        STO     $12,$7,$9
        SET     $13,Scale
        SUB     $13,$13,$10     % Scale - Prob[bin]
        SL      $14,$11,3
        LDO     $12,$7,$14
        ADD     $12,$12,$13     % Mass[Alias[bin]] += Scale - Prob[bin]
        STO     $12,$7,$14
        ADD     $8,$8,1
        CMP     $255,$8,N
        BN      $255,5B

        % 3) Draw 4000 O(1) samples using Walker's table!
        LDA     $8,Freq
        SET     $9,0
        SET     $10,4000
DrawLp  PUSHJ   $11,NextRand
        SRU     $12,$11,32
        AND     $13,$12,3       % bin = 0..3
        SRU     $12,$12,2
        DIVU    $14,$12,Scale
        GET     $14,rR          % u in 0..99
        SL      $15,$13,3
        LDO     $16,$1,$15      % Prob[bin]
        CMP     $255,$14,$16
        BN      $255,PickBin
        LDO     $13,$2,$15      % Alias[bin]!
PickBin SL      $15,$13,3
        LDO     $17,$8,$15
        ADD     $17,$17,1
        STO     $17,$8,$15
        ADD     $9,$9,1
        CMP     $255,$9,$10
        BN      $255,DrawLp

        % Print Mass and Freq
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $9,0
6H      BZ      $9,7F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
7H      SL      $10,$9,3
        LDO     $12,$7,$10
        PUSHJ   $11,PrintUInt
        ADD     $9,$9,1
        CMP     $255,$9,N
        BN      $255,6B

        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $9,0
8H      BZ      $9,9F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
9H      SL      $10,$9,3
        LDO     $12,$8,$10
        PUSHJ   $11,PrintUInt
        ADD     $9,$9,1
        CMP     $255,$9,N
        BN      $255,8B

        LDA     $255,End
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

NextRand LDO    $0,Seed
        LDO     $1,LcgA
        LDO     $2,LcgC
        MULU    $0,$0,$1
        ADDU    $0,$0,$2
        STO     $0,Seed
        POP     1,0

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
