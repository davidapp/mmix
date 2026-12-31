% TAOCP Vol. 1 Fasc. 1, Section 1.4.1' Exercise 6 [23]
% Mutual Recursion (IsEven/IsOdd) & Nested Recursion (McCarthy 91 Function) via PUSHJ/POP:
%   McCarthy 91: M(n) = n - 10 if n > 100 else M(M(n + 11))
%   Verifies Even(42)=1, Odd(42)=0, M(87)=91, M(99)=91, M(105)=95!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.4.1'-6 [23] Mutual/M91: even(42)=",0
M1      BYTE    ", odd(42)=",0
M2      BYTE    " | M(87)=",0
M3      BYTE    ", M(99)=",0
M4      BYTE    ", M(105)=",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    SET     $1,42
        PUSHJ   $0,IsEven       % 1
        SET     $2,42
        PUSHJ   $1,IsOdd        % 0
        SET     $3,87
        PUSHJ   $2,Mc91         % 91
        SET     $4,99
        PUSHJ   $3,Mc91         % 91
        SET     $5,105
        PUSHJ   $4,Mc91         % 95

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $6,$0
        PUSHJ   $5,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $6,$1
        PUSHJ   $5,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $6,$2
        PUSHJ   $5,PrintUInt
        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        SET     $6,$3
        PUSHJ   $5,PrintUInt
        LDA     $255,M4
        TRAP    0,Fputs,StdOut
        SET     $6,$4
        PUSHJ   $5,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

IsEven  BNZ     $0,1F
        SET     $0,1
        POP     1,0
1H      GET     $1,rJ
        SUB     $3,$0,1
        PUSHJ   $2,IsOdd
        SET     $0,$2
        PUT     rJ,$1
        POP     1,0

IsOdd   BNZ     $0,1F
        SET     $0,0
        POP     1,0
1H      GET     $1,rJ
        SUB     $3,$0,1
        PUSHJ   $2,IsEven
        SET     $0,$2
        PUT     rJ,$1
        POP     1,0

Mc91    CMP     $255,$0,100
        BNP     $255,1F
        SUB     $0,$0,10
        POP     1,0
1H      GET     $1,rJ
        ADD     $3,$0,11
        PUSHJ   $2,Mc91         % inner M(n + 11)
        SET     $3,$2
        PUSHJ   $2,Mc91         % outer M(M(n + 11))
        SET     $0,$2
        PUT     rJ,$1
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
