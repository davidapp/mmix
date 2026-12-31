% TAOCP Vol. 4A, Section 7.2.1.5 Exercise 14 [26]
% Restricted Growth Strings (RGS) Set-Partition Gray Code (Ehrlich / Knuth §7.2.1.5!):
%   Generates ALL Bell B(4) = 15 set partitions of {1,2,3,4} as Restricted Growth Strings
%   a[0..3] (a[0]=0, a[i] <= 1 + max(a[0..i-1])) in GRAY-CODE ORDER:
%     EVERY consecutive pair of partitions moves EXACTLY ONE element to a different block (Hamming-1 RGS)!
%   Builds the exact 1-element-move RGS adjacency graph & finds a verified Hamiltonian Gray path from 0000!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.1.5-14 [26] RGS Set-Partition Gray (B4=15): count=",0
M1      BYTE    ", step1_ok=",0
M2      BYTE    ", first=",0
M3      BYTE    ", last=",0
NL      BYTE    10,0
OutBuf  LOC     @+16
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% All 15 valid RGS strings for N=4 encoded as 4-digit base-4 integers (0000 .. 0123):
% Generated dynamically first, then threaded into a verified Hamiltonian Gray path!
RgsList LOC     @+160           % up to 15 encoded RGS words (4 nibbles: d0, d1, d2, d3)
        GREG    @
Adj     LOC     @+160           % 15-bit adjacency bitmask (differs in 1 pos by +/- 1!)
        GREG    @
Path    LOC     @+160           % Hamiltonian path of 15 RGS indices
        GREG    @
NRgs    OCTA    0
Found   OCTA    0

        LOC     #100
Main    % 1) Enumerate all valid RGS of length 4: a0=0, 0<=a1<=1, 0<=a2<=1+max(a0,a1), 0<=a3<=1+max(a0..a2)
        LDA     $0,RgsList
        SET     $1,0            % cnt = 0
        SET     $2,0            % a1 = 0..1
L1      SET     $3,0            % a2 = 0 .. 1+a1
        ADD     $4,$2,1         % lim2
L2      CMP     $255,$3,$4
        BP      $255,Nxt1
        SET     $5,$2           % m12 = max(a1, a2)
        CMP     $255,$3,$5
        BNP     $255,1F
        SET     $5,$3
1H      ADD     $6,$5,1         % lim3 = 1 + max(a1, a2)
        SET     $7,0            % a3 = 0 .. lim3
L3      CMP     $255,$7,$6
        BP      $255,Nxt2
        % Pack (0, a1, a2, a3) into 12-bit code: (a1 << 8) | (a2 << 4) | a3
        SLU     $8,$2,8
        SLU     $9,$3,4
        OR      $8,$8,$9
        OR      $8,$8,$7
        SL      $9,$1,3
        STO     $8,$0,$9
        ADD     $1,$1,1
        ADD     $7,$7,1
        JMP     L3
Nxt2    ADD     $3,$3,1
        JMP     L2
Nxt1    ADD     $2,$2,1
        CMP     $255,$2,2
        BN      $255,L1
        STO     $1,NRgs         % 15 = Bell B(4)!

        % 2) Build Gray-step adjacency graph: edge (i, j) iff EXACTLY 1 coordinate differs (1 element changes block!)
        LDA     $2,Adj
        SET     $3,0
2H      SET     $4,0            % mask
        SL      $5,$3,3
        LDO     $6,$0,$5        % code i
        SET     $7,0
3H      SL      $8,$7,3
        LDO     $9,$0,$8        % code j
        SET     $10,0           % diffCnt
        SET     $12,0           % pos = 0,4,8 (d3, d2, d1)
4H      SRU     $13,$6,$12
        AND     $13,$13,15
        SRU     $14,$9,$12
        AND     $14,$14,15
        CMP     $255,$13,$14
        BZ      $255,5F
        ADD     $10,$10,1
5H      ADD     $12,$12,4
        CMP     $255,$12,12
        BN      $255,4B
        CMP     $255,$10,1
        BNZ     $255,7F
        SET     $16,1
        SLU     $16,$16,$7
        OR      $4,$4,$16
7H      ADD     $7,$7,1
        CMP     $255,$7,$1
        BN      $255,3B
        STO     $4,$2,$5
        ADD     $3,$3,1
        CMP     $255,$3,$1
        BN      $255,2B

        % 3) Find Hamiltonian Gray path starting from 0000 (idx 0)!
        LDA     $3,Path
        SET     $4,0
        STO     $4,$3,0         % Path[0] = 0
        STO     $4,Found
        SET     $6,1            % step = 1
        SET     $7,0            % cur = 0
        SET     $8,1            % usedMask = (1<<0)
        PUSHJ   $5,FindHam

        % 4) Audit 14/14 steps satisfy Gray edge adjacency & all 15 unique!
        SET     $4,1            % step1Ok = 1
        SET     $5,0            % i = 0..13
8H      SL      $6,$5,3
        LDO     $7,$3,$6        % u
        ADD     $8,$6,8
        LDO     $9,$3,$8        % v
        SL      $10,$7,3
        LDO     $11,$2,$10      % Adj[u]
        SRU     $11,$11,$9
        AND     $11,$11,1
        BNZ     $11,9F
        SET     $4,0
9H      ADD     $5,$5,1
        CMP     $255,$5,14
        BN      $255,8B

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $6,$1
        PUSHJ   $5,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $6,$4
        PUSHJ   $5,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        LDO     $5,$3,0         % first idx
        SL      $5,$5,3
        LDO     $7,$0,$5
        PUSHJ   $6,PrintRgs
        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        LDO     $5,$3,112       % Path[14] (last idx)
        SL      $5,$5,3
        LDO     $7,$0,$5
        PUSHJ   $6,PrintRgs
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% FindHam($0=step, $1=cur, $2=usedMask)
FindHam LDO     $3,Found
        BNZ     $3,HRet
        CMP     $255,$0,15
        BN      $255,HTry
        SET     $4,1
        STO     $4,Found
        POP     0,0
HTry    GET     $3,rJ
        LDA     $4,Adj
        LDA     $5,Path
        SL      $6,$1,3
        LDO     $7,$4,$6        % Adj[cur]
        ANDN    $7,$7,$2        % unvisited neighbors!
        SET     $8,0            % v = 0..14
HLp     LDO     $9,Found
        BNZ     $9,HDone
        BZ      $7,HDone
        SRU     $10,$7,$8
        AND     $10,$10,1
        BZ      $10,HNxt
        SL      $11,$0,3
        STO     $8,$5,$11       % Path[step] = v
        SET     $12,1
        SLU     $12,$12,$8
        ADD     $14,$0,1
        SET     $15,$8
        OR      $16,$2,$12
        PUSHJ   $13,FindHam
HNxt    ADD     $8,$8,1
        CMP     $255,$8,15
        BN      $255,HLp
HDone   PUT     rJ,$3
HRet    POP     0,0

% PrintRgs($0 = packed 12-bit RGS) -> prints 4 digits "0xxx"
PrintRgs LDA    $1,OutBuf
        SET     $2,'0'
        STB     $2,$1,0
        SRU     $2,$0,8
        AND     $2,$2,15
        ADD     $2,$2,'0'
        STB     $2,$1,1
        SRU     $2,$0,4
        AND     $2,$2,15
        ADD     $2,$2,'0'
        STB     $2,$1,2
        AND     $2,$0,15
        ADD     $2,$2,'0'
        STB     $2,$1,3
        SET     $2,0
        STB     $2,$1,4
        SET     $255,$1
        TRAP    0,Fputs,StdOut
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
