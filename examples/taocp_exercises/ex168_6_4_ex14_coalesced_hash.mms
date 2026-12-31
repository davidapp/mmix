% TAOCP Vol. 3, Section 6.4 Algorithm C / Exercise 14 [24]
% Coalesced Hashing with Cellar Zone (Knuth Vol. 3 Algorithm C, EISCH / Cellar!):
%   Table of M = 19 slots (1..19): Address region 1..16 (M'=16), Cellar region 17..19 (3 cellar slots!).
%   Hash h(K) = (K mod 16) + 1 in [1..16]. On collision:
%     - Allocates next empty slot R scanning DOWNWARD from M=19 (uses cellar first, then address zone!)
%     - Links the colliding chain via LINK[i] (coalesced in-table chaining, zero external allocation!)
%   Inserts all 16 of Knuth's iconic keys, verifies 16/16 found + miss(500)=-1, and counts total probes!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 6.4-14 [24] Coalesced Hash (M=19, cellar=3): found=",0
M1      BYTE    "/16, miss(500)=",0
M2      BYTE    ", probes=",0
Minus   BYTE    "-",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
M       IS      19
MAddr   IS      16
N       IS      16
Keys    OCTA    503, 87, 512, 61, 908, 170, 897, 275
        OCTA    653, 426, 154, 509, 612, 677, 765, 703
        GREG    @
TblKey  LOC     @+160           % 1..19 (0 = empty)
TblLink LOC     @+160           % 1..19 (0 = end of chain)
        GREG    @
RoverR  OCTA    20              % downward free-slot cursor (starts at M + 1 = 20!)

        LOC     #100
Main    % Clear table 0..19
        LDA     $0,TblKey
        LDA     $1,TblLink
        SET     $2,0
        SET     $3,0
1H      SL      $4,$2,3
        STO     $3,$0,$4
        STO     $3,$1,$4
        ADD     $2,$2,1
        CMP     $255,$2,20
        BN      $255,1B
        SET     $2,20
        STO     $2,RoverR

        % 1) Insert all 16 keys using Knuth §6.4 Algorithm C!
        LDA     $2,Keys
        SET     $3,0
InsLp   SL      $4,$3,3
        LDO     $5,$2,$4        % K
        AND     $6,$5,15
        ADD     $6,$6,1         % i = h(K) = (K mod 16) + 1 in 1..16
        SL      $7,$6,3
        LDO     $8,$0,$7
        BZ      $8,StoreDir     % empty home slot!

        % Follow chain to end (C3-C4)
ChLp    LDO     $9,$1,$7        % LINK[i]
        BZ      $9,FindR
        SET     $6,$9
        SL      $7,$6,3
        JMP     ChLp

FindR   % C5: Decrement RoverR until empty slot found!
        LDO     $10,RoverR
2H      SUB     $10,$10,1
        SL      $11,$10,3
        LDO     $12,$0,$11
        BNZ     $12,2B
        STO     $10,RoverR
        STO     $10,$1,$7       % LINK[tail] = R
        STO     $5,$0,$11       % KEY[R] = K
        JMP     InsNxt

StoreDir STO    $5,$0,$7
InsNxt  ADD     $3,$3,1
        CMP     $255,$3,N
        BN      $255,InsLp

        % 2) Search all 16 keys, count found & total probes!
        SET     $3,0            % foundCnt
        SET     $4,0            % totalProbes
        SET     $5,0            % idx = 0..15
SrchLp  SL      $6,$5,3
        LDO     $8,$2,$6        % K
        PUSHJ   $7,CoalescedFind % $7=slot (or -1), $8=probes
        BN      $7,3F
        ADD     $3,$3,1
3H      ADD     $4,$4,$8
        ADD     $5,$5,1
        CMP     $255,$5,N
        BN      $255,SrchLp

        % 3) Search absent key 500 -> must return -1
        SET     $6,500
        PUSHJ   $5,CoalescedFind % $5 = -1

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $8,$3
        PUSHJ   $7,PrintSInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $8,$5
        PUSHJ   $7,PrintSInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $8,$4
        PUSHJ   $7,PrintSInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% CoalescedFind($0 = K) -> POP 2,0: $1 = slot (or -1) into hole, $0 = probes into hole+1
CoalescedFind LDA $1,TblKey
        LDA     $2,TblLink
        AND     $3,$0,15
        ADD     $3,$3,1         % i = h(K)
        SET     $4,0            % probes
1H      ADD     $4,$4,1
        SL      $5,$3,3
        LDO     $6,$1,$5
        BZ      $6,NotFnd
        CMP     $255,$6,$0
        BZ      $255,FndSlot
        LDO     $3,$2,$5        % i = LINK[i]
        BNZ     $3,1B
NotFnd  NEG     $1,0,1
        SET     $0,$4
        POP     2,0
FndSlot SET     $1,$3
        SET     $0,$4
        POP     2,0

PrintSInt BNN   $0,1F
        GET     $1,rJ
        LDA     $255,Minus
        TRAP    0,Fputs,StdOut
        NEG     $0,0,$0
        PUT     rJ,$1
1H      LDA     $1,NumBuf
        ADD     $2,$1,31
        SET     $3,0
        STB     $3,$2,0
2H      DIVU    $0,$0,10
        GET     $4,rR
        ADD     $4,$4,'0'
        SUB     $2,$2,1
        STB     $4,$2,0
        BNZ     $0,2B
        SET     $255,$2
        TRAP    0,Fputs,StdOut
        POP     0,0
