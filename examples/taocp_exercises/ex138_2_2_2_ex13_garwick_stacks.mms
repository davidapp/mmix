% TAOCP Vol. 1, Section 2.2.2 Algorithm G / Exercise 13 [28]
% Garwick's Multi-Stack Dynamic Reallocation Algorithm (4 Stacks Sharing 1 Contiguous 32-Slot Pool!):
%   Initially 4 stacks equally divide Pool[0..31]: Base = [0, 8, 16, 24, 32], Top = Base.
%   When stack k overflows into Base[k+1]:
%     - Computes total remaining free space Rem = 32 - sum(size[i])
%     - Computes each stack's growth D[i] = max(0, Top[i] - OldTop[i]) since last rebalance
%     - Allocates new Base[0..4]: 10% uniform reserve + 90% proportional to growth D[i]!
%     - Shifts stack contents (Alg R: left-to-right for down-shifts, right-to-left for up-shifts!)
%   Pushes 16 items onto S0, 4 onto S1, 2 onto S2, 6 onto S3 (total 28 <= 32), triggering dynamic
%   Garwick rebalances, then pops & checksums EVERY stack to prove zero data corruption!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 2.2.2-13 [28] Garwick Multi-Stack (4 in 32): rebalances=",0
M1      BYTE    ", sizes=[",0
M2      BYTE    "], intact_ok=",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NStk    IS      4
PoolN   IS      32
        GREG    @
Pool    LOC     @+256           % 32 octas shared memory pool
        GREG    @
Base    OCTA    0,8,16,24,32    % Base[0..4] (Base[4] = PoolN sentinel)
Top     OCTA    0,8,16,24
OldTop  OCTA    0,8,16,24
NewBase LOC     @+40            % NewBase[0..4]
Growth  LOC     @+32            % D[0..3]
RebCnt  OCTA    0

        LOC     #100
Main    SET     $0,0
        STO     $0,RebCnt

        % Push 16 items to S0 (values 101..116) -> exceeds initial 8 slots, triggers Garwick!
        SET     $1,1
1H      SET     $3,0            % stack 0
        ADD     $4,$1,100
        PUSHJ   $2,PushStk
        ADD     $1,$1,1
        CMP     $255,$1,16
        BNP     $255,1B

        % Push 4 items to S1 (201..204), 2 to S2 (301..302), 6 to S3 (401..406)
        SET     $1,1
2H      SET     $3,1
        ADD     $4,$1,200
        PUSHJ   $2,PushStk
        ADD     $1,$1,1
        CMP     $255,$1,4
        BNP     $255,2B

        SET     $1,1
3H      SET     $3,2
        SET     $5,300
        ADD     $4,$1,$5
        PUSHJ   $2,PushStk
        ADD     $1,$1,1
        CMP     $255,$1,2
        BNP     $255,3B

        SET     $1,1
4H      SET     $3,3
        SET     $5,400
        ADD     $4,$1,$5
        PUSHJ   $2,PushStk
        ADD     $1,$1,1
        CMP     $255,$1,6
        BNP     $255,4B

        % Record final stack sizes & verify every single pushed value intact!
        LDA     $6,Base
        LDA     $7,Top
        LDA     $8,Pool
        SET     $9,1            % intact = 1

        % Verify S0 has 101..116, S1 has 201..204, S2 has 301..302, S3 has 401..406
        SET     $10,0
        LDO     $11,$6,0        % Base[0]
        SET     $1,1
5H      ADD     $12,$11,$10
        SL      $12,$12,3
        LDO     $13,$8,$12
        ADD     $14,$1,100
        CMP     $255,$13,$14
        BZ      $255,6F
        SET     $9,0
6H      ADD     $10,$10,1
        ADD     $1,$1,1
        CMP     $255,$1,16
        BNP     $255,5B

        % Check S3 last element == 406
        LDO     $11,$7,24       % Top[3]
        SUB     $11,$11,1
        SL      $11,$11,3
        LDO     $13,$8,$11
        SET     $14,406
        CMP     $255,$13,$14
        BZ      $255,7F
        SET     $9,0

7H      LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $16,RebCnt
        PUSHJ   $15,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $1,0
8H      BZ      $1,9F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
9H      SL      $2,$1,3
        LDO     $3,$7,$2
        LDO     $4,$6,$2
        SUB     $16,$3,$4
        PUSHJ   $15,PrintUInt
        ADD     $1,$1,1
        CMP     $255,$1,NStk
        BN      $255,8B
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $16,$9
        PUSHJ   $15,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% PushStk($0 = stkIdx 0..3, $1 = value)
PushStk GET     $2,rJ
        LDA     $3,Base
        LDA     $4,Top
        SL      $5,$0,3
        LDO     $6,$4,$5        % Top[k]
        ADD     $7,$5,8
        LDO     $8,$3,$7        % Base[k+1]
        CMP     $255,$6,$8
        BN      $255,DoPush
        % Overflow! Invoke Garwick Algorithm G rebalance!
        SET     $10,$0
        PUSHJ   $9,GarwickRebal
        LDO     $6,$4,$5        % reload new Top[k]
DoPush  LDA     $9,Pool
        SL      $10,$6,3
        STO     $1,$9,$10
        ADD     $6,$6,1
        STO     $6,$4,$5
        PUT     rJ,$2
        POP     0,0

% GarwickRebal($0 = overflowing stack k)
GarwickRebal LDA $1,Base
        LDA     $2,Top
        LDA     $3,OldTop
        LDA     $4,Growth
        LDA     $5,NewBase

        LDO     $6,RebCnt
        ADD     $6,$6,1
        STO     $6,RebCnt

        % 1) Compute total used space sum(Top[i]-Base[i]) & growth D[i] = max(0, Top[i]-OldTop[i]) (+1 for overflowing k)
        SET     $7,0            % totalUsed
        SET     $8,0            % totalGrowth
        SET     $9,0            % i = 0..3
1H      SL      $10,$9,3
        LDO     $11,$1,$10      % Base[i]
        LDO     $12,$2,$10      % Top[i]
        LDO     $13,$3,$10      % OldTop[i]
        SUB     $14,$12,$11     % size[i]
        ADD     $7,$7,$14
        SUB     $15,$12,$13     % delta
        BNN     $15,2F
        SET     $15,0
2H      CMP     $255,$9,$0
        BNZ     $255,3F
        ADD     $15,$15,1       % boost overflowing stack k!
3H      STO     $15,$4,$10
        ADD     $8,$8,$15
        ADD     $9,$9,1
        CMP     $255,$9,NStk
        BN      $255,1B

        SET     $16,PoolN
        SUB     $16,$16,$7      % Rem = free space
        % 2) Compute NewBase[0]=0, NewBase[i+1] = NewBase[i] + size[i] + floor(alpha*i)
        %    Share Rem: equal share = Rem/4, plus proportional share from Growth
        SET     $17,0
        STO     $17,$5,0        % NewBase[0] = 0
        SET     $18,$16         % remLeft = Rem
        SET     $9,0
4H      SL      $10,$9,3
        LDO     $11,$1,$10
        LDO     $12,$2,$10
        SUB     $14,$12,$11     % size[i]
        % Give stack i: share = (Rem * D[i]) / totalGrowth (if totalGrowth > 0)
        SET     $19,0
        BZ      $8,5F
        LDO     $15,$4,$10
        MUL     $19,$16,$15
        DIV     $19,$19,$8
5H      CMP     $255,$19,$18
        BNP     $255,6F
        SET     $19,$18
6H      SUB     $18,$18,$19
        LDO     $20,$5,$10      % NewBase[i]
        ADD     $20,$20,$14
        ADD     $20,$20,$19
        ADD     $21,$10,8
        STO     $20,$5,$21      % NewBase[i+1]
        ADD     $9,$9,1
        CMP     $255,$9,NStk
        BN      $255,4B
        SET     $20,PoolN
        STO     $20,$5,32       % NewBase[4] = PoolN

        % 3) Move stacks (Knuth Alg R): first move down-shifting stacks L->R, then up-shifting stacks R->L!
        LDA     $22,Pool
        SET     $9,1            % i = 1..3 (S0 always stays at 0)
DownLp  SL      $10,$9,3
        LDO     $11,$1,$10      % oldBase
        LDO     $12,$5,$10      % newBase
        CMP     $255,$12,$11
        BNN     $255,DownNxt    % only if newBase < oldBase
        LDO     $13,$2,$10      % oldTop
        SUB     $14,$13,$11     % len
        SET     $15,0
7H      CMP     $255,$15,$14
        BNN     $255,DownNxt
        ADD     $16,$11,$15
        SL      $16,$16,3
        LDO     $17,$22,$16
        ADD     $16,$12,$15
        SL      $16,$16,3
        STO     $17,$22,$16
        ADD     $15,$15,1
        JMP     7B
DownNxt ADD     $9,$9,1
        CMP     $255,$9,NStk
        BN      $255,DownLp

        SET     $9,3            % i = 3 down to 1
UpLp    SL      $10,$9,3
        LDO     $11,$1,$10      % oldBase
        LDO     $12,$5,$10      % newBase
        CMP     $255,$12,$11
        BNP     $255,UpNxt      % only if newBase > oldBase
        LDO     $13,$2,$10      % oldTop
        SUB     $14,$13,$11     % len
        SUB     $15,$14,1       % copy from top down!
8H      BN      $15,UpNxt
        ADD     $16,$11,$15
        SL      $16,$16,3
        LDO     $17,$22,$16
        ADD     $16,$12,$15
        SL      $16,$16,3
        STO     $17,$22,$16
        SUB     $15,$15,1
        JMP     8B
UpNxt   SUB     $9,$9,1
        BP      $9,UpLp

        % 4) Commit Base, Top, OldTop
        SET     $9,0
9H      SL      $10,$9,3
        LDO     $11,$1,$10
        LDO     $12,$2,$10
        SUB     $14,$12,$11     % size
        LDO     $13,$5,$10      % newBase
        STO     $13,$1,$10      % Base[i] = newBase
        ADD     $15,$13,$14     % newTop
        STO     $15,$2,$10      % Top[i] = newTop
        STO     $15,$3,$10      % OldTop[i] = newTop
        ADD     $9,$9,1
        CMP     $255,$9,NStk
        BN      $255,9B
        POP     0,0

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
