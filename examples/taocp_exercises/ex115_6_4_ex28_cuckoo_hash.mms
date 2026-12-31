% TAOCP Vol. 3, Section 6.4 Exercise 28 / Pagh-Rodler Cuckoo Hashing [26]
% Two-Table Cuckoo Hashing (Worst-Case O(1) — Exactly 2 Probes Maximum!):
%   Two prime-sized tables T1[0..10], T2[0..10] (M=11 each):
%     h1(k) = k mod 11,   h2(k) = (k / 11) mod 11
%   Inserts 12 TAOCP keys with eviction-kicking between T1 and T2, records total kicks,
%   and verifies all 12 keys found in <= 2 probes (0 misses) & 2 absent keys return 0!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 6.4-28 [26] Cuckoo Hash (2x11): found=",0
M1      BYTE    "/12, absent_ok=",0
M2      BYTE    ", kicks=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
M       IS      11
Keys    OCTA    503,87,512,61,908,170,897,275,653,426,154,509
N       IS      12
        GREG    @
T1      LOC     @+96            % 11 octas (0 = empty)
T2      LOC     @+96            % 11 octas (0 = empty)

        LOC     #100
Main    % Zero T1 and T2
        LDA     $0,T1
        LDA     $1,T2
        SET     $2,0
        SET     $3,0
1H      SL      $4,$2,3
        STO     $3,$0,$4
        STO     $3,$1,$4
        ADD     $2,$2,1
        CMP     $255,$2,M
        BN      $255,1B

        % Insert all 12 keys via Cuckoo eviction loop
        LDA     $2,Keys
        SET     $3,0            % kicks = 0
        SET     $4,0            % i = 0..11
InsLp   SL      $5,$4,3
        LDO     $6,$2,$5        % curKey
        SET     $7,0            % curTable = 0 (T1) or 1 (T2)
KickLp  BNZ     $7,UseT2
        % Table 1: h1(k) = k mod 11
        PUT     rD,0
        DIVU    $255,$6,M
        GET     $8,rR
        SL      $9,$8,3
        LDO     $10,$0,$9       % evicted = T1[h1]
        STO     $6,$0,$9        % T1[h1] = curKey
        BZ      $10,InsNext
        SET     $6,$10
        SET     $7,1
        ADD     $3,$3,1
        JMP     KickLp
UseT2   % Table 2: h2(k) = (k / 11) mod 11
        PUT     rD,0
        DIVU    $8,$6,M
        DIVU    $255,$8,M
        GET     $8,rR
        SL      $9,$8,3
        LDO     $10,$1,$9       % evicted = T2[h2]
        STO     $6,$1,$9        % T2[h2] = curKey
        BZ      $10,InsNext
        SET     $6,$10
        SET     $7,0
        ADD     $3,$3,1
        JMP     KickLp
InsNext ADD     $4,$4,1
        CMP     $255,$4,N
        BN      $255,InsLp

        % Verify all 12 keys found in O(1) (at most 2 lookups!)
        SET     $4,0            % foundCnt
        SET     $5,0
2H      SL      $6,$5,3
        LDO     $8,$2,$6
        PUSHJ   $7,CuckooFind
        ADD     $4,$4,$7
        ADD     $5,$5,1
        CMP     $255,$5,N
        BN      $255,2B

        % Verify absent keys 500 and 999 return 0
        SET     $7,500
        PUSHJ   $6,CuckooFind
        SET     $8,999
        PUSHJ   $7,CuckooFind
        OR      $6,$6,$7
        ZSZ     $5,$6,1         % absent_ok = 1 iff both absent

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $7,$4
        PUSHJ   $6,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $7,$5
        PUSHJ   $6,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $7,$3
        PUSHJ   $6,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% CuckooFind($0 = key) -> $0 = 1 if in T1[h1(k)] or T2[h2(k)] else 0
CuckooFind LDA  $1,T1
        PUT     rD,0
        DIVU    $2,$0,M         % $2 = k / 11
        GET     $3,rR           % $3 = h1(k)
        SL      $3,$3,3
        LDO     $4,$1,$3
        CMP     $255,$4,$0
        BZ      $255,Hit
        LDA     $1,T2
        DIVU    $255,$2,M
        GET     $3,rR           % h2(k)
        SL      $3,$3,3
        LDO     $4,$1,$3
        CMP     $255,$4,$0
        BZ      $255,Hit
        SET     $0,0
        POP     1,0
Hit     SET     $0,1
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
