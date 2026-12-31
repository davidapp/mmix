% TAOCP Vol. 1 Fasc. 1, Section 1.3.2' Exercise 9 / Section 1.3.2 Ex 22 [20]
% Josephus Problem: n people in a circle, every m-th eliminated.
% Computes J(41, 3) = 31 (classic Flavius Josephus problem) and J(10, 3) = 4,
% verified both via O(n) recurrence and circular linked-list simulation!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.2'-9 [20] Josephus: J(41,3)=",0
Mid1    BYTE    " (sim=",0
Mid2    BYTE    "), J(10,3)=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NextArr LOC     @+400           % circular list next[1..41]

        LOC     #100
Main    SET     $1,41
        SET     $2,3
        PUSHJ   $0,JosRec       % $0 = 31 (1-based)
        SET     $2,41
        SET     $3,3
        PUSHJ   $1,JosSim       % $1 = 31 (1-based)
        SET     $3,10
        SET     $4,3
        PUSHJ   $2,JosRec       % $2 = 4 (1-based)

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $4,$0
        PUSHJ   $3,PrintUInt
        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        SET     $4,$1
        PUSHJ   $3,PrintUInt
        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        SET     $4,$2
        PUSHJ   $3,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% JosRec($0 = n, $1 = m) -> $0 = 1-based survivor
JosRec  SET     $2,0            % f(1) = 0 (0-based)
        SET     $3,2            % i = 2..n
1H      CMP     $255,$3,$0
        BP      $255,2F
        ADD     $2,$2,$1
        PUT     rD,0
        DIVU    $4,$2,$3
        GET     $2,rR           % f(i) = (f(i-1) + m) mod i
        ADD     $3,$3,1
        JMP     1B
2H      ADD     $0,$2,1
        POP     1,0

% JosSim($0 = n, $1 = m) -> $0 = 1-based survivor via circular linked list
JosSim  LDA     $2,NextArr
        SET     $3,1
1H      ADD     $4,$3,1
        CMP     $255,$3,$0
        BNZ     $255,2F
        SET     $4,1
2H      SL      $5,$3,3
        STO     $4,$2,$5        % next[i] = (i==n ? 1 : i+1)
        ADD     $3,$3,1
        CMP     $255,$3,$0
        BNP     $255,1B

        SET     $3,$0           % prev = n (so next[prev] = 1)
        SET     $4,$0           % remaining = n
3H      CMP     $255,$4,1
        BNP     $255,5F
        % Advance m-1 times
        SET     $5,1
4H      CMP     $255,$5,$1
        BNN     $255,6F
        SL      $6,$3,3
        LDO     $3,$2,$6        % prev = next[prev]
        ADD     $5,$5,1
        JMP     4B
6H      % Remove cur = next[prev]: next[prev] = next[cur]
        SL      $6,$3,3
        LDO     $7,$2,$6        % cur
        SL      $8,$7,3
        LDO     $9,$2,$8        % next[cur]
        STO     $9,$2,$6        % next[prev] = next[cur]
        SUB     $4,$4,1
        JMP     3B
5H      SET     $0,$3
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
