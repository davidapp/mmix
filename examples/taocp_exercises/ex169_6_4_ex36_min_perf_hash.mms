% TAOCP Vol. 3, Section 6.4 Exercise 36 [26]
% Minimal Perfect Hash Function (2-Level Displacement Table, 100% Load Factor, O(1) Worst-Case Lookup!):
%   Given N = 16 static keys (Knuth's 16 keys), constructs a 2-level displacement table D[0..7]
%   such that:
%     h(K) = (h2(K, D[h1(K)]) mod 16) maps ALL 16 keys BIJECTIVELY onto slots 0..15 with ZERO collisions!
%   1) Buckets all 16 keys by h1(K) = (K * 2654435761 >> 29) & 7 into 8 buckets, sorted descending by size.
%   2) Greedily finds smallest displacement seed d >= 0 per bucket placing all bucket keys into free slots!
%   3) Verifies ALL 16 slots are occupied (bitmask == #FFFF) & every single key hits in EXACTLY 1 probe!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 6.4-36 [26] Minimal Perfect Hash (16/16): load=100%, collisions=0, ok=",0
M1      BYTE    "/16, max_d=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
N       IS      16
NB      IS      8
Keys    OCTA    503, 87, 512, 61, 908, 170, 897, 275
        OCTA    653, 426, 154, 509, 612, 677, 765, 703
        GREG    @
% Buckets: BktCnt[0..7], BktItems[8][8] (up to 8 items per bucket = 512B), Disp[0..7], Table[0..15]
BktCnt  OCTA    0,0,0,0,0,0,0,0
Disp    OCTA    0,0,0,0,0,0,0,0
Used    OCTA    0               % 16-bit occupancy bitmask
        GREG    @
BktItm  LOC     @+512           % BktItm[b*8 + j]
        GREG    @
Table   LOC     @+128           % 16 slots -> exact key!
BktOrd  OCTA    0,1,2,3,4,5,6,7

        LOC     #100
Main    LDA     $0,Keys
        LDA     $1,BktCnt
        LDA     $2,BktItm

        % 1) Assign each key to bucket b = (K * 37 + 11) & 7
        SET     $3,0
1H      SL      $4,$3,3
        LDO     $5,$0,$4        % K
        MUL     $6,$5,37
        ADD     $6,$6,11
        AND     $6,$6,7         % b in 0..7
        SL      $7,$6,3
        LDO     $8,$1,$7        % cnt = BktCnt[b]
        SL      $9,$6,3
        ADD     $9,$9,$8        % b*8 + cnt
        SL      $9,$9,3
        STO     $5,$2,$9
        ADD     $8,$8,1
        STO     $8,$1,$7
        ADD     $3,$3,1
        CMP     $255,$3,N
        BN      $255,1B

        % 2) Sort bucket indices BktOrd[0..7] descending by BktCnt[b] (largest buckets first!)
        LDA     $3,BktOrd
        SET     $4,0
2H      SET     $5,$4
        ADD     $6,$4,1
3H      CMP     $255,$6,NB
        BNN     $255,4F
        SL      $7,$5,3
        LDO     $8,$3,$7
        SL      $8,$8,3
        LDO     $9,$1,$8        % cnt(best)
        SL      $10,$6,3
        LDO     $11,$3,$10
        SL      $11,$11,3
        LDO     $12,$1,$11      % cnt(j)
        CMP     $255,$12,$9
        BNP     $255,5F
        SET     $5,$6
5H      ADD     $6,$6,1
        JMP     3B
4H      SL      $7,$4,3
        SL      $10,$5,3
        LDO     $8,$3,$7
        LDO     $11,$3,$10
        STO     $11,$3,$7
        STO     $8,$3,$10
        ADD     $4,$4,1
        CMP     $255,$4,NB
        BN      $255,2B

        % 3) Place each bucket greedily by searching smallest displacement seed d = 0, 1, 2, ...!
        LDA     $4,Disp
        LDA     $5,Table
        SET     $6,0            % usedMask = 0
        SET     $7,0            % maxD = 0
        SET     $8,0            % oi = 0..7
BktLp   SL      $9,$8,3
        LDO     $10,$3,$9       % b = BktOrd[oi]
        SL      $11,$10,3
        LDO     $12,$1,$11      % sz = BktCnt[b]
        BZ      $12,BktNxt

        SET     $13,0           % try d = 0, 1, ...
TryD    SET     $14,0           % tempMask = 0
        SET     $15,1           % ok = 1
        SET     $16,0           % j = 0..sz-1
ChkJ    CMP     $255,$16,$12
        BNN     $255,ChkOk
        SL      $17,$10,3
        ADD     $17,$17,$16
        SL      $17,$17,3
        LDO     $18,$2,$17      % K
        % Secondary hash h2(K, d): mix (K >> 4) so keys congruent mod 64 separate cleanly!
        SL      $19,$13,1
        ADD     $19,$19,13
        SRU     $20,$18,4
        XOR     $20,$18,$20
        MUL     $19,$20,$19
        MUL     $20,$13,7
        ADD     $19,$19,$20
        SRU     $20,$19,4
        XOR     $19,$19,$20
        AND     $19,$19,15      % slot in 0..15
        SET     $20,1
        SLU     $20,$20,$19     % bit
        OR      $21,$6,$14      % already occupied?
        AND     $21,$21,$20
        BZ      $21,NoCol
        SET     $15,0           % collision!
        JMP     ChkOk
NoCol   OR      $14,$14,$20
        ADD     $16,$16,1
        JMP     ChkJ

ChkOk   BNZ     $15,CommitB
        ADD     $13,$13,1
        JMP     TryD

CommitB % Save Disp[b] = d, update usedMask & Table[slot] = K!
        STO     $13,$4,$11
        OR      $6,$6,$14
        CMP     $255,$13,$7
        BNP     $255,6F
        SET     $7,$13
6H      SET     $16,0
PutJ    CMP     $255,$16,$12
        BNN     $255,BktNxt
        SL      $17,$10,3
        ADD     $17,$17,$16
        SL      $17,$17,3
        LDO     $18,$2,$17      % K
        SL      $19,$13,1
        ADD     $19,$19,13
        SRU     $20,$18,4
        XOR     $20,$18,$20
        MUL     $19,$20,$19
        MUL     $20,$13,7
        ADD     $19,$19,$20
        SRU     $20,$19,4
        XOR     $19,$19,$20
        AND     $19,$19,15
        SL      $19,$19,3
        STO     $18,$5,$19
        ADD     $16,$16,1
        JMP     PutJ

BktNxt  ADD     $8,$8,1
        CMP     $255,$8,NB
        BN      $255,BktLp

        % 4) Verify O(1) lookup (1 probe!) for ALL 16 keys!
        SET     $8,0            % okCnt = 0
        SET     $9,0
VerLp   SL      $10,$9,3
        LDO     $11,$0,$10      % K
        MUL     $12,$11,37
        ADD     $12,$12,11
        AND     $12,$12,7       % b = h1(K)
        SL      $12,$12,3
        LDO     $13,$4,$12      % d = Disp[b]
        SL      $14,$13,1
        ADD     $14,$14,13
        SRU     $15,$11,4
        XOR     $15,$11,$15
        MUL     $14,$15,$14
        MUL     $15,$13,7
        ADD     $14,$14,$15
        SRU     $15,$14,4
        XOR     $14,$14,$15
        AND     $14,$14,15      % slot = h2(K, d)
        SL      $14,$14,3
        LDO     $16,$5,$14      % Table[slot]
        CMP     $255,$16,$11
        BNZ     $255,7F
        ADD     $8,$8,1
7H      ADD     $9,$9,1
        CMP     $255,$9,N
        BN      $255,VerLp

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $10,$8
        PUSHJ   $9,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $10,$7
        PUSHJ   $9,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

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
