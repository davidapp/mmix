% TAOCP Vol. 2, Section 3.2.2 Exercise 4 / Section 3.6 [20]
% Subtractive Lagged Fibonacci PRNG: X_n = (X_{n-55} - X_{n-24}) mod 10^9.
% Seeds ring buffer X[0..54] deterministically, advances 100 warm-up steps,
% then prints the next 5 reproducible pseudorandom numbers in [0, 10^9).

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 3.2.2-4 [20] LaggedFib(55,24):",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Mod109  OCTA    1000000000
SeedMul OCTA    1664525
SeedInc OCTA    1013904223
        GREG    @
Ring    LOC     @+480           % 55 octas = 440 bytes

        LOC     #100
Main    LDA     $0,Ring
        LDO     $1,Mod109
        LDO     $2,SeedMul
        LDO     $3,SeedInc
        % Seed Ring[0..54] with deterministic LCG mod 10^9
        SET     $4,12345
        SET     $5,0
1H      MUL     $4,$4,$2
        ADD     $4,$4,$3
        DIV     $255,$4,$1
        GET     $4,rR
        BNN     $4,2F
        ADD     $4,$4,$1
2H      SL      $6,$5,3
        STO     $4,$0,$6
        ADD     $5,$5,1
        CMP     $255,$5,55
        BN      $255,1B

        % Run 100 warm-up steps + 5 output steps (total 105 steps)
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $5,0            % idx = 0..54 (position of X_{n-55})
        SET     $6,0            % step counter 0..104
3H      % j = (idx + 31) mod 55 -> position of X_{n-24}
        ADD     $7,$5,31
        CMP     $255,$7,55
        BN      $255,4F
        SUB     $7,$7,55
4H      SL      $8,$5,3
        LDO     $9,$0,$8        % X_{n-55}
        SL      $10,$7,3
        LDO     $11,$0,$10      % X_{n-24}
        SUB     $9,$9,$11
        BNN     $9,5F
        ADD     $9,$9,$1        % mod 10^9
5H      STO     $9,$0,$8        % overwrite slot with X_n
        CMP     $255,$6,100
        BN      $255,6F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $13,$9
        PUSHJ   $12,PrintUInt
6H      ADD     $5,$5,1
        CMP     $255,$5,55
        BN      $255,7F
        SET     $5,0
7H      ADD     $6,$6,1
        CMP     $255,$6,105
        BN      $255,3B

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
