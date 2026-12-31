% TAOCP Vol. 2, Section 4.6.4 Exercise 18 [25]
% Newton Divided-Difference Polynomial Interpolation & Horner Evaluation:
%   Given points (0, 1), (1, 3), (2, 11), (3, 31) from P(x) = x^3 + x + 1:
%   Builds divided-difference table d[0..3] = [1, 2, 3, 1] in-place,
%   then evaluates Newton form P(x) = d0 + (x-x0)(d1 + (x-x1)(d2 + (x-x2)d3)):
%     P(4) = 69, P(5) = 131, P(10) = 1011!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 4.6.4-18 [25] Newton Interp: dd=[",0
Sp      BYTE    " ",0
M1      BYTE    "], P(4)=",0
M2      BYTE    ", P(5)=",0
M3      BYTE    ", P(10)=",0
Minus   BYTE    "-",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
N       IS      4
Xs      OCTA    0,1,2,3
DD      OCTA    1,3,11,31       % starts as y_i, becomes divided differences in-place!

        LOC     #100
Main    LDA     $0,Xs
        LDA     $1,DD
        % Build Newton divided differences in-place:
        % for k = 1..N-1: for i = N-1 down to k: DD[i] = (DD[i] - DD[i-1]) / (X[i] - X[i-k])
        SET     $2,1            % k = 1..3
LoopK   SET     $3,N-1          % i = 3 down to k
LoopI   CMP     $255,$3,$2
        BN      $255,NextK
        SL      $4,$3,3
        LDO     $5,$1,$4        % DD[i]
        SUB     $6,$4,8
        LDO     $7,$1,$6        % DD[i-1]
        SUB     $5,$5,$7        % num
        LDO     $8,$0,$4        % X[i]
        SUB     $9,$3,$2
        SL      $9,$9,3
        LDO     $10,$0,$9       % X[i-k]
        SUB     $8,$8,$10       % den
        DIV     $5,$5,$8
        STO     $5,$1,$4        % DD[i]
        SUB     $3,$3,1
        JMP     LoopI
NextK   ADD     $2,$2,1
        CMP     $255,$2,N
        BN      $255,LoopK

        % Print divided differences [1, 2, 3, 1]
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $2,0
1H      BZ      $2,2F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
2H      SL      $3,$2,3
        LDO     $5,$1,$3
        PUSHJ   $4,PrintSInt
        ADD     $2,$2,1
        CMP     $255,$2,N
        BN      $255,1B

        % Evaluate P(4), P(5), P(10)
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $3,4
        PUSHJ   $2,EvalNewt
        SET     $3,$2
        PUSHJ   $2,PrintSInt

        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $3,5
        PUSHJ   $2,EvalNewt
        SET     $3,$2
        PUSHJ   $2,PrintSInt

        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        SET     $3,10
        PUSHJ   $2,EvalNewt
        SET     $3,$2
        PUSHJ   $2,PrintSInt

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% EvalNewt($0 = x) -> $0 = P(x) via nested Newton-Horner rule
EvalNewt LDA    $1,Xs
        LDA     $2,DD
        LDO     $3,$2,24        % acc = DD[3]
        SET     $4,2            % i = 2 down to 0
1H      SL      $5,$4,3
        LDO     $6,$1,$5        % X[i]
        SUB     $7,$0,$6        % x - X[i]
        MUL     $3,$3,$7
        LDO     $8,$2,$5        % DD[i]
        ADD     $3,$3,$8
        SUB     $4,$4,1
        BNN     $4,1B
        SET     $0,$3
        POP     1,0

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
