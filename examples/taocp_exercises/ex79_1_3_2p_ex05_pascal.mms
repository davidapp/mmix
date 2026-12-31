% TAOCP Vol. 1 Fasc. 1, Section 1.3.2' Exercise 5 [20]
% Pascal's Triangle & Binomial Coefficients (In-Place Row-by-Row DP):
%   Computes row 12 of Pascal's triangle in O(n) space, verifying:
%     C(12,6) = 924, sum_{k=0..12} C(12,k) = 4096 = 2^12, and printing row 6!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.2'-5 [20] Pascal: row6=[",0
Sp      BYTE    " ",0
M1      BYTE    "], C(12,6)=",0
M2      BYTE    ", sum12=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Row     LOC     @+128           % Row[0..12]
Row6    LOC     @+64

        LOC     #100
Main    LDA     $0,Row
        SET     $1,0
        SET     $2,0
1H      SL      $3,$1,3
        STO     $2,$0,$3
        ADD     $1,$1,1
        CMP     $255,$1,13
        BN      $255,1B
        SET     $2,1
        STO     $2,$0,0         % C(0,0) = 1

        SET     $1,1            % n = 1..12
LoopN   SET     $2,$1           % k = n down to 1
LoopK   BZ      $2,AfterK
        SL      $3,$2,3
        LDO     $4,$0,$3        % Row[k]
        SUB     $5,$3,8
        LDO     $6,$0,$5        % Row[k-1]
        ADD     $4,$4,$6
        STO     $4,$0,$3
        SUB     $2,$2,1
        JMP     LoopK
AfterK  CMP     $255,$1,6
        BNZ     $255,NextN
        % Snapshot Row 6
        LDA     $3,Row6
        SET     $4,0
2H      SL      $5,$4,3
        LDO     $6,$0,$5
        STO     $6,$3,$5
        ADD     $4,$4,1
        CMP     $255,$4,7
        BN      $255,2B
NextN   ADD     $1,$1,1
        CMP     $255,$1,12
        BNP     $255,LoopN

        % Sum Row 12
        SET     $1,0            % sum
        SET     $2,0
3H      SL      $3,$2,3
        LDO     $4,$0,$3
        ADD     $1,$1,$4
        ADD     $2,$2,1
        CMP     $255,$2,13
        BN      $255,3B

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDA     $2,Row6
        SET     $3,0
4H      BZ      $3,5F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
5H      SL      $4,$3,3
        LDO     $6,$2,$4
        PUSHJ   $5,PrintUInt
        ADD     $3,$3,1
        CMP     $255,$3,7
        BN      $255,4B

        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        LDO     $6,$0,48        % C(12,6) = 924
        PUSHJ   $5,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $6,$1           % 4096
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
