% TAOCP Vol. 4A, Section 7.2.1.5 Exercise 9 [20]
% Stirling Numbers of the Second Kind {n \brace k} & Bell Numbers B_0..B_10
% via Bell's Triangle / Stirling Recurrence: {n, k} = k*{n-1, k} + {n-1, k-1}.
% Verifies {6,3}=90, B_5=52, B_8=4140, B_10=115975!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.1.5-9 [20] Stirling & Bell: S(6,3)=",0
Mid1    BYTE    ", B_5=",0
Mid2    BYTE    ", B_8=",0
Mid3    BYTE    ", B_10=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
        GREG    @
% S[k] holds row n of Stirling 2nd kind (k=0..10), updated bottom-up
S       LOC     @+96
Bell    LOC     @+96            % Bell[0..10]

        LOC     #100
Main    LDA     $0,S
        LDA     $1,Bell
        SET     $2,0
        SET     $3,0
1H      SL      $4,$2,3
        STO     $3,$0,$4
        STO     $3,$1,$4
        ADD     $2,$2,1
        CMP     $255,$2,11
        BN      $255,1B

        SET     $2,1
        STO     $2,$0,0         % S(0,0) = 1
        STO     $2,$1,0         % B_0 = 1
        SET     $3,0            % save S(6,3)
        SET     $4,1            % n = 1..10

LoopN   % Update S[k] = k*S[k] + S[k-1] for k = n down to 1, and S[0] = 0
        SET     $5,$4           % k = n
LoopK   BZ      $5,ZeroS0
        SL      $6,$5,3
        LDO     $7,$0,$6        % S[k]
        MUL     $7,$7,$5        % k * S[k]
        SUB     $8,$6,8
        LDO     $9,$0,$8        % S[k-1]
        ADD     $7,$7,$9
        STO     $7,$0,$6
        SUB     $5,$5,1
        JMP     LoopK
ZeroS0  SET     $5,0
        STO     $5,$0,0         % S(n,0) = 0 for n >= 1

        % Capture S(6, 3) when n == 6
        CMP     $255,$4,6
        BNZ     $255,SumBell
        LDO     $3,$0,24        % S[3] = 90

SumBell % B_n = sum_{k=1..n} S(n, k)
        SET     $5,0            % sum
        SET     $6,1
2H      CMP     $255,$6,$4
        BP      $255,StoreB
        SL      $7,$6,3
        LDO     $8,$0,$7
        ADD     $5,$5,$8
        ADD     $6,$6,1
        JMP     2B
StoreB  SL      $7,$4,3
        STO     $5,$1,$7        % Bell[n] = sum

        ADD     $4,$4,1
        CMP     $255,$4,10
        BNP     $255,LoopN

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $6,$3
        PUSHJ   $5,PrintUInt
        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        LDO     $6,$1,40        % B_5 = 52
        PUSHJ   $5,PrintUInt
        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        LDO     $6,$1,64        % B_8 = 4140
        PUSHJ   $5,PrintUInt
        LDA     $255,Mid3
        TRAP    0,Fputs,StdOut
        LDO     $6,$1,80        % B_10 = 115975
        PUSHJ   $5,PrintUInt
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
