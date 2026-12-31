% TAOCP Vol. 3, Sections 6.1 (Program Q) & 6.2.1 (Program B)
% Searches Knuth's sorted 16-key Chapter 5/6 table using BOTH:
%   1) Algorithm 6.1Q  : Quick Sequential Search with Sentinel K[N+1] = target
%   2) Algorithm 6.2.1B: Binary Search (l=1, u=N, i=floor((l+u)/2))
% Queries: 61 (->1), 503 (->7), 908 (->16), 500 (->-1 not found).

        LOC     Data_Segment
        GREG    @
N       IS      16
Table   OCTA    0               % 1-based sorted table K[1..16]
        OCTA    61,87,154,170,275,426,503,509,512,612,653,677,703,765,897,908
        OCTA    0               % K[17] sentinel slot for Algorithm 6.1Q
        GREG    @
Queries OCTA    61,503,908,500,0
HdrQ    BYTE    "6.1Q   SeqSearch(61,503,908,500): ",0
HdrB    BYTE    "6.2.1B BinSearch(61,503,908,500): ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    % --- Test Algorithm 6.1Q (Quick Sequential Search) ---
        LDA     $255,HdrQ; TRAP 0,Fputs,StdOut
        LDA     $0,Queries
QLp     LDO     $3,$0,0
        BZ      $3,QEnd
        LDA     $4,Table
        SET     $5,N
        SET     $6,$3
        PUSHJ   $3,SeqSearchQ
        SET     $5,$3
        PUSHJ   $4,PrintInt
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
        ADDU    $0,$0,8
        JMP     QLp
QEnd    LDA     $255,NL; TRAP 0,Fputs,StdOut

        % --- Test Algorithm 6.2.1B (Binary Search) ---
        LDA     $255,HdrB; TRAP 0,Fputs,StdOut
        LDA     $0,Queries
BLp     LDO     $3,$0,0
        BZ      $3,BEnd
        LDA     $4,Table
        SET     $5,N
        SET     $6,$3
        PUSHJ   $3,BinSearchB
        SET     $5,$3
        PUSHJ   $4,PrintInt
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
        ADDU    $0,$0,8
        JMP     BLp
BEnd    LDA     $255,NL; TRAP 0,Fputs,StdOut

        SET     $255,0
        TRAP    0,Halt,0

% --- TAOCP Algorithm 6.1Q: SeqSearchQ($0=table, $1=n, $2=key) -> 1-based idx or -1 ---
SeqSearchQ ADDU $3,$1,1         % Q1: place sentinel K[N+1] <- key
        SLU     $4,$3,3
        STO     $2,$0,$4
        SET     $5,1            % i <- 1
Q2      SLU     $6,$5,3
        LDO     $7,$0,$6
        CMP     $255,$7,$2
        BZ      $255,Q4         % found (or hit sentinel)!
        ADDU    $5,$5,1
        JMP     Q2
Q4      CMP     $255,$5,$1      % if i <= N -> success, else -1
        BNP     $255,QHit
        NEG     $0,0,1
        POP     1,0
QHit    SET     $0,$5
        POP     1,0

% --- TAOCP Algorithm 6.2.1B: BinSearchB($0=table, $1=n, $2=key) -> 1-based idx or -1 ---
% l=$3, u=$4, i=$5
BinSearchB SET  $3,1            % B1: l <- 1
        SET     $4,$1           % u <- N
B2      CMP     $255,$4,$3      % if u < l -> not found
        BN      $255,BMiss
        ADDU    $5,$3,$4        % B2: i <- floor((l + u) / 2)
        SRU     $5,$5,1
        SLU     $6,$5,3         % B3: compare key vs K[i]
        LDO     $7,$0,$6
        CMP     $255,$2,$7
        BZ      $255,BHit
        BP      $255,B5
        SUB     $4,$5,1         % B4: key < K[i] -> u <- i - 1
        JMP     B2
B5      ADDU    $3,$5,1         % B5: key > K[i] -> l <- i + 1
        JMP     B2
BHit    SET     $0,$5
        POP     1,0
BMiss   NEG     $0,0,1
        POP     1,0

PrintInt PUT    rD,0
        LDA     $1,NumBuf+30
        SET     $2,0; STBU $2,$1,1
        SET     $4,0
        PBNN    $0,1F
        SET     $4,1
        NEG     $0,0,$0
1H      DIVU    $0,$0,10
        GET     $3,rR; ADDU $3,$3,'0'
        STBU    $3,$1,0; SUBU $1,$1,1
        PBNZ    $0,1B
        BZ      $4,2F
        SET     $3,'-'
        STBU    $3,$1,0; SUBU $1,$1,1
2H      ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
