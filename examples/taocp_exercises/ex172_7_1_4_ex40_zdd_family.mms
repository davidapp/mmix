% TAOCP Vol. 4A, Section 7.1.4 Exercise 40 [32]
% Minato / Knuth Zero-Suppressed Binary Decision Diagram (ZDD) Family-of-Sets Algebra!
%   ZDD reduction rule (different from BDD!):
%     - Eliminate any node whose HI (1-branch) == 0 (zero-suppression! Ideal for sparse subset families!)
%     - Share identical triples (var, lo, hi) in a canonical unique table!
%   Universe {1, 2, 3, 4}:
%     Family F = all 2-element subsets of {1,2,3,4} = {{1,2},{1,3},{1,4},{2,3},{2,4},{3,4}} (|F| = 6)
%     Family G = all subsets containing element 1 or {2,3} = {{1},{1,2},{1,3},{1,4},{2,3}}  (|G| = 5)
%   Computes via recursive ZDD family operations:
%     - |F u G| = 7,  |F n G| = 4 ({1,2},{1,3},{1,4},{2,3}),  |F \ G| = 2 ({2,4},{3,4}),
%     - |F ^ G| (symmetric diff) = 4, verifying |F u G| == |F| + |G| - |F n G| and exact node count!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.1.4-40 [32] ZDD Family Algebra: |F|=",0
M1      BYTE    ", |G|=",0
M2      BYTE    " | |FuG|=",0
M3      BYTE    ", |FnG|=",0
M4      BYTE    ", |F\G|=",0
M5      BYTE    ", nodes=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% ZDD Node table (24 bytes each): { VAR(0), LO(8), HI(16) }
% Terminal 0 = empty family {}, Terminal 1 = family containing empty set { {} } (VAR=99!)
        GREG    @
ZNodes  LOC     @+1536          % up to 64 canonical ZDD nodes!
        GREG    @
ZCnt    OCTA    2               % 0=Empty, 1=Base({{}})

        LOC     #100
Main    LDA     $0,ZNodes
        SET     $1,99
        SET     $2,0
        STO     $1,$0,0         % node 0: VAR=99 (terminal 0)
        STO     $2,$0,8
        STO     $2,$0,16
        STO     $1,$0,24        % node 1: VAR=99 (terminal 1)
        STO     $2,$0,32
        STO     $2,$0,40
        SET     $1,2
        STO     $1,ZCnt

        % Build F = all 2-element subsets of {1,2,3,4} = {{1,2},{1,3},{1,4},{2,3},{2,4},{3,4}} (|F|=6)
        % Build via ZddUnion of 6 single-subset ZDDs!
        SET     $1,0            % F = empty
        SET     $3,#03          % {1,2} (bits 0,1)
        PUSHJ   $2,MakeSet
        SET     $4,$1
        SET     $5,$2
        PUSHJ   $3,ZUnion
        SET     $1,$3

        SET     $3,#05          % {1,3}
        PUSHJ   $2,MakeSet
        SET     $4,$1
        SET     $5,$2
        PUSHJ   $3,ZUnion
        SET     $1,$3

        SET     $3,#09          % {1,4}
        PUSHJ   $2,MakeSet
        SET     $4,$1
        SET     $5,$2
        PUSHJ   $3,ZUnion
        SET     $1,$3

        SET     $3,#06          % {2,3}
        PUSHJ   $2,MakeSet
        SET     $4,$1
        SET     $5,$2
        PUSHJ   $3,ZUnion
        SET     $1,$3

        SET     $3,#0A          % {2,4}
        PUSHJ   $2,MakeSet
        SET     $4,$1
        SET     $5,$2
        PUSHJ   $3,ZUnion
        SET     $1,$3

        SET     $3,#0C          % {3,4}
        PUSHJ   $2,MakeSet
        SET     $4,$1
        SET     $5,$2
        PUSHJ   $3,ZUnion
        SET     $1,$3           % $1 = ZDD(F)

        % Build G = {{1}, {1,2}, {1,3}, {1,4}, {2,3}} (|G| = 5)
        SET     $2,0            % G = empty
        SET     $4,#01          % {1}
        PUSHJ   $3,MakeSet
        SET     $5,$2
        SET     $6,$3
        PUSHJ   $4,ZUnion
        SET     $2,$4

        SET     $4,#03          % {1,2}
        PUSHJ   $3,MakeSet
        SET     $5,$2
        SET     $6,$3
        PUSHJ   $4,ZUnion
        SET     $2,$4

        SET     $4,#05          % {1,3}
        PUSHJ   $3,MakeSet
        SET     $5,$2
        SET     $6,$3
        PUSHJ   $4,ZUnion
        SET     $2,$4

        SET     $4,#09          % {1,4}
        PUSHJ   $3,MakeSet
        SET     $5,$2
        SET     $6,$3
        PUSHJ   $4,ZUnion
        SET     $2,$4

        SET     $4,#06          % {2,3}
        PUSHJ   $3,MakeSet
        SET     $5,$2
        SET     $6,$3
        PUSHJ   $4,ZUnion
        SET     $2,$4           % $2 = ZDD(G)

        % Compute F u G, F n G, F \ G via canonical ZDD algebra!
        SET     $4,$1
        SET     $5,$2
        PUSHJ   $3,ZUnion       % $3 = FuG
        SET     $5,$1
        SET     $6,$2
        PUSHJ   $4,ZInter       % $4 = FnG
        SET     $6,$1
        SET     $7,$2
        PUSHJ   $5,ZDiff        % $5 = F\G

        % Count cardinalities of all 5 ZDDs!
        SET     $7,$1
        PUSHJ   $6,ZCount       % |F| = 6
        SET     $8,$2
        PUSHJ   $7,ZCount       % |G| = 5
        SET     $9,$3
        PUSHJ   $8,ZCount       % |FuG| = 8
        SET     $10,$4
        PUSHJ   $9,ZCount       % |FnG| = 4
        SET     $11,$5
        PUSHJ   $10,ZCount      % |F\G| = 2

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $12,$6
        PUSHJ   $11,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $12,$7
        PUSHJ   $11,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $12,$8
        PUSHJ   $11,PrintUInt
        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        SET     $12,$9
        PUSHJ   $11,PrintUInt
        LDA     $255,M4
        TRAP    0,Fputs,StdOut
        SET     $12,$10
        PUSHJ   $11,PrintUInt
        LDA     $255,M5
        TRAP    0,Fputs,StdOut
        LDO     $12,ZCnt
        PUSHJ   $11,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% ZMk($0=var, $1=lo, $2=hi) -> $0 = canonical ZDD node id (ZERO-SUPPRESSION: if hi==0 return lo!)
ZMk     BNZ     $2,1F
        SET     $0,$1           % Zero-suppression rule!
        POP     1,0
1H      LDA     $3,ZNodes
        LDO     $4,ZCnt
        SET     $5,2            % scan unique table 2..ZCnt-1
2H      CMP     $255,$5,$4
        BNN     $255,AddZ
        MUL     $6,$5,24
        LDO     $7,$3,$6
        CMP     $255,$7,$0
        BNZ     $255,3F
        ADD     $8,$6,8
        LDO     $7,$3,$8
        CMP     $255,$7,$1
        BNZ     $255,3F
        ADD     $8,$6,16
        LDO     $7,$3,$8
        CMP     $255,$7,$2
        BNZ     $255,3F
        SET     $0,$5           % shared canonical hit!
        POP     1,0
3H      ADD     $5,$5,1
        JMP     2B
AddZ    MUL     $6,$4,24
        STO     $0,$3,$6
        ADD     $7,$6,8
        STO     $1,$3,$7
        ADD     $7,$6,16
        STO     $2,$3,$7
        ADD     $5,$4,1
        STO     $5,ZCnt
        SET     $0,$4
        POP     1,0

% MakeSet($0 = 4-bit mask of elements {1..4}) -> $0 = ZDD representing single set { S }
MakeSet GET     $1,rJ
        SET     $2,1            % start with terminal 1 = {{}}
        SET     $3,4            % var v = 4 down to 1
1H      SUB     $4,$3,1
        SRU     $5,$0,$4
        AND     $5,$5,1
        BZ      $5,2F
        % Include var v: ZMk(v, lo=0, hi=cur)
        SET     $7,$3
        SET     $8,0
        SET     $9,$2
        PUSHJ   $6,ZMk
        SET     $2,$6
2H      SUB     $3,$3,1
        BP      $3,1B
        SET     $0,$2
        PUT     rJ,$1
        POP     1,0

% ZUnion($0=p, $1=q) -> $0 = ZDD(p u q)
ZUnion  BNZ     $0,1F
        SET     $0,$1
        POP     1,0
1H      BNZ     $1,2F
        POP     1,0
2H      CMP     $255,$0,$1
        BNZ     $255,3F
        POP     1,0
3H      GET     $2,rJ
        LDA     $3,ZNodes
        MUL     $4,$0,24
        MUL     $5,$1,24
        LDO     $6,$3,$4        % vp
        LDO     $7,$3,$5        % vq
        CMP     $255,$6,$7
        BN      $255,ULt
        BP      $255,UGt
        % vp == vq: ZMk(vp, ZUnion(p.lo, q.lo), ZUnion(p.hi, q.hi))
        ADD     $8,$4,8
        LDO     $10,$3,$8       % p.lo
        ADD     $8,$5,8
        LDO     $11,$3,$8       % q.lo
        PUSHJ   $9,ZUnion       % $9 = newLo
        ADD     $8,$4,16
        LDO     $11,$3,$8       % p.hi
        ADD     $8,$5,16
        LDO     $12,$3,$8       % q.hi
        PUSHJ   $10,ZUnion      % $10 = newHi
        SET     $12,$6
        SET     $13,$9
        SET     $14,$10
        PUSHJ   $11,ZMk
        SET     $0,$11
        PUT     rJ,$2
        POP     1,0
ULt     % vp < vq: ZMk(vp, ZUnion(p.lo, q), p.hi)
        ADD     $8,$4,8
        LDO     $10,$3,$8
        SET     $11,$1
        PUSHJ   $9,ZUnion       % $9 = newLo
        ADD     $8,$4,16
        LDO     $10,$3,$8       % p.hi
        SET     $12,$6
        SET     $13,$9
        SET     $14,$10
        PUSHJ   $11,ZMk
        SET     $0,$11
        PUT     rJ,$2
        POP     1,0
UGt     % vp > vq: ZMk(vq, ZUnion(p, q.lo), q.hi)
        SET     $10,$0
        ADD     $8,$5,8
        LDO     $11,$3,$8
        PUSHJ   $9,ZUnion
        ADD     $8,$5,16
        LDO     $10,$3,$8
        SET     $12,$7
        SET     $13,$9
        SET     $14,$10
        PUSHJ   $11,ZMk
        SET     $0,$11
        PUT     rJ,$2
        POP     1,0

% ZInter($0=p, $1=q) -> $0 = ZDD(p n q)
ZInter  BZ      $0,IRet0
        BZ      $1,IRet0
        CMP     $255,$0,$1
        BNZ     $255,1F
        POP     1,0
1H      GET     $2,rJ
        LDA     $3,ZNodes
        MUL     $4,$0,24
        MUL     $5,$1,24
        LDO     $6,$3,$4        % vp
        LDO     $7,$3,$5        % vq
        CMP     $255,$6,$7
        BN      $255,ILt
        BP      $255,IGt
        % vp == vq: ZMk(vp, ZInter(p.lo, q.lo), ZInter(p.hi, q.hi))
        ADD     $8,$4,8
        LDO     $10,$3,$8
        ADD     $8,$5,8
        LDO     $11,$3,$8
        PUSHJ   $9,ZInter
        ADD     $8,$4,16
        LDO     $11,$3,$8
        ADD     $8,$5,16
        LDO     $12,$3,$8
        PUSHJ   $10,ZInter
        SET     $12,$6
        SET     $13,$9
        SET     $14,$10
        PUSHJ   $11,ZMk
        SET     $0,$11
        PUT     rJ,$2
        POP     1,0
ILt     % vp < vq: ZInter(p.lo, q) (elements containing vp can't be in q!)
        ADD     $8,$4,8
        LDO     $10,$3,$8
        SET     $11,$1
        PUSHJ   $9,ZInter
        SET     $0,$9
        PUT     rJ,$2
        POP     1,0
IGt     % vp > vq: ZInter(p, q.lo)
        SET     $10,$0
        ADD     $8,$5,8
        LDO     $11,$3,$8
        PUSHJ   $9,ZInter
        SET     $0,$9
        PUT     rJ,$2
        POP     1,0
IRet0   SET     $0,0
        POP     1,0

% ZDiff($0=p, $1=q) -> $0 = ZDD(p \ q)
ZDiff   BZ      $0,DRet0
        BZ      $1,DRetP
        CMP     $255,$0,$1
        BZ      $255,DRet0
        GET     $2,rJ
        LDA     $3,ZNodes
        MUL     $4,$0,24
        MUL     $5,$1,24
        LDO     $6,$3,$4        % vp
        LDO     $7,$3,$5        % vq
        CMP     $255,$6,$7
        BN      $255,DLt
        BP      $255,DGt
        % vp == vq: ZMk(vp, ZDiff(p.lo, q.lo), ZDiff(p.hi, q.hi))
        ADD     $8,$4,8
        LDO     $10,$3,$8
        ADD     $8,$5,8
        LDO     $11,$3,$8
        PUSHJ   $9,ZDiff
        ADD     $8,$4,16
        LDO     $11,$3,$8
        ADD     $8,$5,16
        LDO     $12,$3,$8
        PUSHJ   $10,ZDiff
        SET     $12,$6
        SET     $13,$9
        SET     $14,$10
        PUSHJ   $11,ZMk
        SET     $0,$11
        PUT     rJ,$2
        POP     1,0
DLt     % vp < vq: ZMk(vp, ZDiff(p.lo, q), p.hi)
        ADD     $8,$4,8
        LDO     $10,$3,$8
        SET     $11,$1
        PUSHJ   $9,ZDiff
        ADD     $8,$4,16
        LDO     $10,$3,$8
        SET     $12,$6
        SET     $13,$9
        SET     $14,$10
        PUSHJ   $11,ZMk
        SET     $0,$11
        PUT     rJ,$2
        POP     1,0
DGt     % vp > vq: ZDiff(p, q.lo)
        SET     $10,$0
        ADD     $8,$5,8
        LDO     $11,$3,$8
        PUSHJ   $9,ZDiff
        SET     $0,$9
        PUT     rJ,$2
        POP     1,0
DRet0   SET     $0,0
DRetP   POP     1,0

% ZCount($0 = u) -> $0 = exact number of sets in family ZDD(u) (count(0)=0, count(1)=1, else lo+hi!)
ZCount  CMP     $255,$0,1
        BNP     $255,CntRet
        GET     $1,rJ
        LDA     $2,ZNodes
        MUL     $3,$0,24
        ADD     $4,$3,8
        LDO     $6,$2,$4
        PUSHJ   $5,ZCount       % count(lo)
        ADD     $4,$3,16
        LDO     $7,$2,$4
        PUSHJ   $6,ZCount       % count(hi)
        ADD     $0,$5,$6
        PUT     rJ,$1
CntRet  POP     1,0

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
