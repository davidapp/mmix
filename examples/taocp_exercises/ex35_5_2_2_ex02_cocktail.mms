% TAOCP Vol. 3, Section 5.2.2 Exercise 2 [18]
% Cocktail Shaker Sort (Bidirectional Bubble Sort with shrinking [L..R] bounds).
% Eliminates "turtles" by alternating upward and downward bubble passes.
% Sorts Knuth's 16 TAOCP keys -> 61 87 154 ... 897 908.

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 5.2.2-2 [18] Cocktail Shaker Sort:",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Keys    OCTA    503,87,512,61,908,170,897,275,653,426,154,509,612,677,765,703
N       IS      16

        LOC     #100
Main    LDA     $0,Keys
        SET     $1,0            % left = 0
        SET     $2,N-1          % right = 15

Loop    CMP     $255,$1,$2
        BNN     $255,Done
        % Forward pass: i = left .. right-1
        SET     $3,$1           % newRight = left
        SET     $4,$1
1H      CMP     $255,$4,$2
        BNN     $255,2F
        SL      $5,$4,3
        LDO     $6,$0,$5        % a = K[i]
        ADD     $7,$5,8
        LDO     $8,$0,$7        % b = K[i+1]
        CMP     $255,$6,$8
        BNP     $255,3F
        STO     $8,$0,$5
        STO     $6,$0,$7
        SET     $3,$4           % last swap pos
3H      ADD     $4,$4,1
        JMP     1B
2H      SET     $2,$3           % right = lastSwap
        CMP     $255,$1,$2
        BNN     $255,Done

        % Backward pass: i = right-1 down to left
        SET     $3,$2           % newLeft = right
        SUB     $4,$2,1
4H      CMP     $255,$4,$1
        BN      $255,5F
        SL      $5,$4,3
        LDO     $6,$0,$5
        ADD     $7,$5,8
        LDO     $8,$0,$7
        CMP     $255,$6,$8
        BNP     $255,6F
        STO     $8,$0,$5
        STO     $6,$0,$7
        ADD     $3,$4,1         % last swap right idx
6H      SUB     $4,$4,1
        JMP     4B
5H      SET     $1,$3           % left = newLeft
        JMP     Loop

Done    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $1,0
7H      LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SL      $2,$1,3
        LDO     $4,$0,$2
        PUSHJ   $3,PrintUInt
        ADD     $1,$1,1
        CMP     $255,$1,N
        BN      $255,7B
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
