% TAOCP Vol. 4B, Section 7.2.2 Exercise 48 [30]
% Degree- & Adjacency-Pruned Graph Isomorphism Backtracker (VF2 / Ullmann Core Paradigm!):
%   Compares 3 6-vertex 3-regular (cubic) graphs (every vertex has degree 3 -> degree alone cannot separate!):
%     - G1: Triangular Prism (two triangles {0,1,2} & {3,4,5} linked by matching (0,3),(1,4),(2,5))
%     - G2: Relabeled isomorphic copy of G1 under permutation pi = [4, 2, 5, 0, 3, 1]!
%     - G3: Complete Bipartite Graph K_{3,3} (also 6-vertex 3-regular, 9 edges, ZERO triangles -> NOT isomorphic!)
%   Finds ALL 12 automorphisms/isomorphisms G1 ~= G2 (prism group D_3 x Z_2 has order 12!) and proves G1 !~= G3 (0)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2-48 [30] Graph Isomorphism (cubic 6v): iso(G1,G2)=",0
M1      BYTE    " (maps=",0
M2      BYTE    ") | iso(G1,K33)=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NV      IS      6
% G1: Triangular prism: {0,1,2} triangle, {3,4,5} triangle, matching (0,3),(1,4),(2,5)
G1      OCTA    #0E, #15, #23, #31, #2A, #1C
% G2: Isomorphic relabeling of G1 via pi(0)=4, pi(1)=2, pi(2)=5, pi(3)=0, pi(4)=3, pi(5)=1
%   Triangles {4,2,5} and {0,3,1}, matching (4,0),(2,3),(5,1):
%   v0:{1,3,4}=#1A, v1:{0,3,5}=#29, v2:{3,4,5}=#38, v3:{0,1,2}=#07, v4:{0,2,5}=#25, v5:{1,2,4}=#16
G2      OCTA    #1A, #29, #38, #07, #25, #16
% G3: K_{3,3} (parts {0,1,2} and {3,4,5}) — same NV=6, NE=9, all deg=3, but triangle-free!
G3      OCTA    #38, #38, #38, #07, #07, #07
        GREG    @
CurA    OCTA    0
CurB    OCTA    0
Map     LOC     @+64            % Map[u] = image vertex v in B
MapCnt  OCTA    0

        LOC     #100
Main    % 1) Count all isomorphisms G1 -> G2 (exact |Aut(Prism)| = 12!)
        LDA     $0,G1
        LDA     $1,G2
        STO     $0,CurA
        STO     $1,CurB
        SET     $2,0
        STO     $2,MapCnt
        SET     $4,0            % u = 0
        SET     $5,0            % usedMask = 0
        PUSHJ   $3,IsoSearch
        LDO     $2,MapCnt       % 12!
        ZSP     $3,$2,1         % iso12 = 1

        % 2) Count all isomorphisms G1 -> G3 (K_{3,3}) -> exact 0!
        LDA     $1,G3
        STO     $1,CurB
        SET     $4,0
        STO     $4,MapCnt
        SET     $6,0
        SET     $7,0
        PUSHJ   $5,IsoSearch
        LDO     $4,MapCnt       % 0!
        ZSP     $5,$4,1         % iso13 = 0

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $7,$3
        PUSHJ   $6,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $7,$2
        PUSHJ   $6,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $7,$5
        PUSHJ   $6,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% IsoSearch($0 = u in 0..NV, $1 = usedMaskB): exact adjacency-consistency pruning against all k < u!
IsoSearch CMP   $255,$0,NV
        BN      $255,TryImg
        LDO     $2,MapCnt
        ADD     $2,$2,1
        STO     $2,MapCnt
        POP     0,0

TryImg  GET     $2,rJ
        LDO     $3,CurA
        LDO     $4,CurB
        LDA     $5,Map
        SL      $6,$0,3
        LDO     $7,$3,$6        % AdjA[u]
        SADD    $8,$7,0         % degA(u)

        SET     $9,0            % candidate v = 0..5
VLp     SET     $10,1
        SLU     $10,$10,$9
        AND     $11,$1,$10
        BNZ     $11,NxtV        % v already mapped!

        % Degree check: degB(v) == degA(u)
        SL      $12,$9,3
        LDO     $13,$4,$12      % AdjB[v]
        SADD    $14,$13,0
        CMP     $255,$14,$8
        BNZ     $255,NxtV

        % Adjacency consistency with EVERY already-mapped k in 0..u-1:
        %   edgeA(u, k) == edgeB(v, Map[k])!
        SET     $15,1           % ok = 1
        SET     $16,0           % k = 0..u-1
ChkK    CMP     $255,$16,$0
        BNN     $255,EndK
        SRU     $17,$7,$16
        AND     $17,$17,1       % edgeA(u, k)
        SL      $18,$16,3
        LDO     $19,$5,$18      % mk = Map[k]
        SRU     $20,$13,$19
        AND     $20,$20,1       % edgeB(v, mk)
        CMP     $255,$17,$20
        BZ      $255,1F
        SET     $15,0           % edge mismatch -> PRUNE immediately!
        JMP     EndK
1H      ADD     $16,$16,1
        JMP     ChkK

EndK    BZ      $15,NxtV
        STO     $9,$5,$6        % Map[u] = v
        ADD     $18,$0,1
        OR      $19,$1,$10
        PUSHJ   $17,IsoSearch

NxtV    ADD     $9,$9,1
        CMP     $255,$9,NV
        BN      $255,VLp
        PUT     rJ,$2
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
