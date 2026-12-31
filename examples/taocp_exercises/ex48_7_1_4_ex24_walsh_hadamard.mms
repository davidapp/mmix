% TAOCP Vol. 4A, Section 7.1.4 Exercise 24 / §7.1.1 [25]
% Fast Walsh-Hadamard Transform (FWHT) & Bent Boolean Function Verification!
% Evaluates 4-variable quadratic bent function f(x0,x1,x2,x3) = (x0 & x1) ^ (x2 & x3)
% in signed (+1/-1) representation (-1)^f(x), runs in-place O(N log N) butterfly FWHT,
% and verifies all 16 Walsh spectral coefficients satisfy |W_f(w)| == 4 (maximally nonlinear!).

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.1.4-24 [25] FWHT Bent(x0x1^x2x3): max|W|=",0
Mid1    BYTE    ", min|W|=",0
Mid2    BYTE    ", bent=",0
Mid3    BYTE    ", W[0..3]=",0
Sp      BYTE    " ",0
Minus   BYTE    "-",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Vec     LOC     @+128           % 16 signed octas

        LOC     #100
Main    % Build truth table Vec[x] = (-1)^((x0&x1)^(x2&x3)) for x = 0..15
        LDA     $0,Vec
        SET     $1,0
1H      AND     $2,$1,1         % x0
        SRU     $3,$1,1
        AND     $3,$3,1         % x1
        AND     $2,$2,$3        % x0 & x1
        SRU     $3,$1,2
        AND     $3,$3,1         % x2
        SRU     $4,$1,3
        AND     $4,$4,1         % x3
        AND     $3,$3,$4        % x2 & x3
        XOR     $2,$2,$3        % f(x) in {0, 1}
        SET     $5,1
        BZ      $2,2F
        NEG     $5,0,1          % -1 if f(x)==1
2H      SL      $6,$1,3
        STO     $5,$0,$6
        ADD     $1,$1,1
        CMP     $255,$1,16
        BN      $255,1B

        % In-place Fast Walsh-Hadamard butterfly: len = 1, 2, 4, 8
        SET     $1,1            % len = 1
Stage   CMP     $255,$1,16
        BNN     $255,Check
        SL      $2,$1,1         % step = 2*len
        SET     $3,0            % base = 0
Block   CMP     $255,$3,16
        BNN     $255,NextStg
        SET     $4,0            % j = 0..len-1
Butt    CMP     $255,$4,$1
        BNN     $255,NextBlk
        ADD     $5,$3,$4        % idx1 = base + j
        ADD     $6,$5,$1        % idx2 = base + j + len
        SL      $7,$5,3
        LDO     $8,$0,$7        % u
        SL      $9,$6,3
        LDO     $10,$0,$9       % v
        ADD     $11,$8,$10      % u + v
        SUB     $12,$8,$10      % u - v
        STO     $11,$0,$7
        STO     $12,$0,$9
        ADD     $4,$4,1
        JMP     Butt
NextBlk ADD     $3,$3,$2
        JMP     Block
NextStg SL      $1,$1,1
        JMP     Stage

Check   % Verify min|W| and max|W| across all 16 spectral bins (both must equal 4!)
        SET     $1,0            % max|W|
        SET     $2,999          % min|W|
        SET     $3,0
3H      SL      $4,$3,3
        LDO     $5,$0,$4
        BNN     $5,4F
        NEG     $5,0,$5
4H      CMP     $255,$5,$1
        BNP     $255,5F
        SET     $1,$5
5H      CMP     $255,$5,$2
        BNN     $255,6F
        SET     $2,$5
6H      ADD     $3,$3,1
        CMP     $255,$3,16
        BN      $255,3B

        % bent = (max|W| == 4 && min|W| == 4)
        SET     $3,0
        CMP     $255,$1,4
        BNZ     $255,7F
        CMP     $255,$2,4
        BNZ     $255,7F
        SET     $3,1

7H      LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $5,$1
        PUSHJ   $4,PrintSInt
        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        SET     $5,$2
        PUSHJ   $4,PrintSInt
        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        SET     $5,$3
        PUSHJ   $4,PrintSInt
        LDA     $255,Mid3
        TRAP    0,Fputs,StdOut
        SET     $4,0
8H      LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SL      $5,$4,3
        LDO     $7,$0,$5
        PUSHJ   $6,PrintSInt
        ADD     $4,$4,1
        CMP     $255,$4,4
        BN      $255,8B

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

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
