% TAOCP Vol. 4B, Section 7.2.2 Exercise 30 [28]
% Bron-Kerbosch Bitmask Maximal Clique Enumeration with Pivoting!
%   8-vertex graph (vertices 0..7) containing a K_4 clique {0,1,2,3}, a K_3 {2,3,4},
%   a K_3 {4,5,6}, and edge (6,7) + bridge (5,7) -> K_3 {5,6,7}:
%   Uses 64-bit adjacency bitmasks Adj[v] & MMIX SADD popcount to enumerate EVERY maximal
%   clique in microseconds, finding exact clique number omega(G) = 4 and maximal clique count = 4!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2-30 [28] Bron-Kerbosch (8v): maximal_cliques=",0
M1      BYTE    ", omega(G)=",0
M2      BYTE    ", max_mask=#",0
NL      BYTE    10,0
HexDig  BYTE    "0123456789ABCDEF"
HexBuf  LOC     @+24
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% Adjacency bitmasks for vertices 0..7 (symmetric, no self-loops):
%   K_4 on {0,1,2,3} (#0F), K_3 on {2,3,4} (#1C), K_3 on {4,5,6} (#70), K_3 on {5,6,7} (#E0)
Adj     OCTA    #0E             % v0: {1,2,3}
        OCTA    #0D             % v1: {0,2,3}
        OCTA    #1B             % v2: {0,1,3,4}
        OCTA    #17             % v3: {0,1,2,4}
        OCTA    #6C             % v4: {2,3,5,6}
        OCTA    #D0             % v5: {4,6,7}
        OCTA    #B0             % v6: {4,5,7}
        OCTA    #60             % v7: {5,6}
MaxCnt  OCTA    0
Omega   OCTA    0
BestM   OCTA    0

        LOC     #100
Main    SET     $0,0
        STO     $0,MaxCnt
        STO     $0,Omega
        STO     $0,BestM

        % BK(R=0, P=#FF, X=0)
        SET     $1,0            % R
        SET     $2,#FF          % P = all 8 vertices
        SET     $3,0            % X
        PUSHJ   $0,BronK

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $1,MaxCnt
        PUSHJ   $0,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        LDO     $1,Omega
        PUSHJ   $0,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        LDO     $1,BestM
        SET     $2,2
        PUSHJ   $0,PrintHex
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% BronK($0 = R, $1 = P, $2 = X): bitmask Bron-Kerbosch with Tomita pivot u in (P | X)
BronK   OR      $3,$1,$2        % P | X
        BNZ     $3,BKCont
        % Maximal clique R found!
        LDO     $4,MaxCnt
        ADD     $4,$4,1
        STO     $4,MaxCnt
        SADD    $5,$0,0         % |R|
        LDO     $6,Omega
        CMP     $255,$5,$6
        BNP     $255,BKRet
        STO     $5,Omega
        STO     $0,BestM
BKRet   POP     0,0

BKCont  BZ      $1,BKRet        % P empty but X non-empty -> dead end!
        GET     $4,rJ
        LDA     $5,Adj
        % Pick pivot u = lowest vertex in (P | X)
        SET     $6,0            % u = 0..7
FindU   SET     $7,1
        SLU     $7,$7,$6
        AND     $255,$3,$7
        BNZ     $255,GotU
        ADD     $6,$6,1
        JMP     FindU
GotU    SL      $7,$6,3
        LDO     $8,$5,$7        % N(u) = Adj[u]
        ANDN    $9,$1,$8        % cand = P \ N(u)

        % Iterate over vertices v in cand ($9)
        SET     $10,0           % v = 0..7
LoopV   CMP     $255,$10,8
        BNN     $255,BKDone
        SET     $11,1
        SLU     $11,$11,$10     % bit(v)
        AND     $255,$9,$11
        BZ      $255,NextV
        SL      $12,$10,3
        LDO     $13,$5,$12      % N(v) = Adj[v]
        % Recurse BK(R | bit(v), P & N(v), X & N(v))
        OR      $15,$0,$11
        AND     $16,$1,$13
        AND     $17,$2,$13
        PUSHJ   $14,BronK
        % Move v from P to X: P &= ~bit(v), X |= bit(v)
        ANDN    $1,$1,$11
        OR      $2,$2,$11
NextV   ADD     $10,$10,1
        JMP     LoopV

BKDone  PUT     rJ,$4
        POP     0,0

PrintHex LDA    $2,HexBuf
        ADDU    $2,$2,$1
        SET     $3,0
        STBU    $3,$2,0
        LDA     $4,HexDig
1H      SUBU    $2,$2,1
        AND     $5,$0,#F
        LDBU    $6,$4,$5
        STBU    $6,$2,0
        SRU     $0,$0,4
        SUB     $1,$1,1
        PBNZ    $1,1B
        SET     $255,$2
        TRAP    0,Fputs,StdOut
        POP     0,0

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
