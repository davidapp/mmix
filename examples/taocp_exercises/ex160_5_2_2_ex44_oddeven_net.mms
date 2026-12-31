% TAOCP Vol. 3, Section 5.2.2 Algorithm M / Exercise 44 [26]
% Batcher's 16-Wire Odd-Even Mergesort Network (Knuth Vol. 3 Algorithm M, Data-Oblivious!):
%   Uses ONLY branchless conditional-move comparators (CMP / CSN / CSP) in Batcher's exact
%   Algorithm M schedule (p = 8, 4, 2, 1; q = 8..p; r = 0, p; d = q - r)!
%   Sorts Knuth's iconic 16-key Vol. 3 benchmark array using EXACTLY 63 comparators (fewer than
%   Bitonic's 80 comparators for N=16!)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 5.2.2-44 [26] Batcher Odd-Even Net (cmps=",0
Mid     BYTE    "): ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
N       IS      16
% Knuth's iconic 16-key Vol. 3 Table 1 benchmark array
Keys    OCTA    503, 87, 512, 61, 908, 170, 897, 275
        OCTA    653, 426, 154, 509, 612, 677, 765, 703
CmpCnt  OCTA    0

        LOC     #100
Main    LDA     $0,Keys
        SET     $1,0            % cmpCnt = 0

        % Knuth Vol. 3 §5.2.2 Algorithm M (Merge Exchange / Odd-Even Sort Network!)
        % M1: p = N/2 = 8, 4, 2, 1
        SET     $2,8            % p = 8
MLoopP  BZ      $2,MDone
        SET     $3,8            % q = 8
        SET     $4,0            % r = 0
        SET     $5,$2           % d = p

MLoopQ  % M3: for i = 0 .. N - d - 1: if (i & p) == r -> compare-exchange (Keys[i], Keys[i+d])!
        SET     $6,0            % i = 0
        SET     $7,N
        SUB     $7,$7,$5        % limit = N - d
MLoopI  CMP     $255,$6,$7
        BNN     $255,M5
        AND     $8,$6,$2        % i & p
        CMP     $255,$8,$4      % == r ?
        BNZ     $255,NextI

        % Branchless compare-exchange (Keys[i], Keys[i+d])!
        SL      $9,$6,3
        ADD     $10,$6,$5
        SL      $10,$10,3
        LDO     $11,$0,$9       % a = Keys[i]
        LDO     $12,$0,$10      % b = Keys[i+d]
        CMP     $13,$11,$12     % >0 iff a > b
        SET     $14,$11
        CSP     $14,$13,$12     % min(a, b)
        SET     $15,$12
        CSP     $15,$13,$11     % max(a, b)
        STO     $14,$0,$9
        STO     $15,$0,$10
        ADD     $1,$1,1         % cmpCnt++

NextI   ADD     $6,$6,1
        JMP     MLoopI

M5      % If q != p: d = q - p; q >>= 1; r = p; goto MLoopQ!
        CMP     $255,$3,$2
        BZ      $255,M6
        SUB     $5,$3,$2        % d = q - p
        SRU     $3,$3,1         % q >>= 1
        SET     $4,$2           % r = p
        JMP     MLoopQ

M6      SRU     $2,$2,1         % p >>= 1
        JMP     MLoopP

MDone   STO     $1,CmpCnt
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $3,$1
        PUSHJ   $2,PrintUInt
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut

        SET     $2,0
1H      BZ      $2,2F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
2H      SL      $3,$2,3
        LDO     $5,$0,$3
        PUSHJ   $4,PrintUInt
        ADD     $2,$2,1
        CMP     $255,$2,N
        BN      $255,1B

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
