% TAOCP Vol. 3, Section 6.2.1 - Program F (Fibonacci Search, Zero Division!)
% Searches Knuth's sorted 16-key table (padded with +inf to F_8 - 1 = 20 slots)
% using ONLY additions & subtractions of Fibonacci numbers (F_7=13, F_6=8, F_5=5).
% Queries (61, 503, 908, 500) -> 1 7 16 -1.

        LOC     Data_Segment
        GREG    @
Table   OCTA    0               % 1-based K[1..20] (F_8 - 1 = 20)
        OCTA    61,87,154,170,275,426,503,509,512,612,653,677,703,765,897,908
        OCTA    999999,999999,999999,999999   % padding K[17..20] = +inf
        GREG    @
Queries OCTA    61,503,908,500,0
Hdr     BYTE    "6.2.1F FibSearch(61,503,908,500): ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $255,Hdr; TRAP 0,Fputs,StdOut
        LDA     $0,Queries
QLp     LDO     $3,$0,0
        BZ      $3,QEnd
        LDA     $4,Table
        SET     $5,$3
        PUSHJ   $3,FibSearch
        SET     $5,$3; PUSHJ $4,PrintInt
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
        ADDU    $0,$0,8
        JMP     QLp
QEnd    LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% --- TAOCP Algorithm 6.2.1F: FibSearch($0=table, $1=key) -> 1-based idx or -1 ---
% i=$2 (F_7=13), p=$3 (F_6=8), q=$4 (F_5=5)
FibSearch SET   $2,13           % F1: i <- F_7, p <- F_6, q <- F_5
        SET     $3,8
        SET     $4,5
F2      SLU     $5,$2,3
        LDO     $6,$0,$5        % K[i]
        CMP     $255,$1,$6      % F2: compare key vs K[i]
        BZ      $255,FHit
        BP      $255,F4
        % F3: key < K[i]
        BZ      $4,FMiss        % if q == 0 -> not found!
        SUB     $2,$2,$4        % i <- i - q
        SUB     $7,$3,$4        % new_q = p - q
        SET     $3,$4           % p <- q
        SET     $4,$7           % q <- p - q
        JMP     F2
F4      % F4: key > K[i]
        CMP     $255,$3,1       % if p == 1 -> not found!
        BZ      $255,FMiss
        ADDU    $2,$2,$4        % i <- i + q
        SUB     $3,$3,$4        % p <- p - q
        SUB     $4,$4,$3        % q <- q - p
        JMP     F2
FHit    SET     $0,$2
        POP     1,0
FMiss   NEG     $0,0,1
        POP     1,0

PrintInt PUT    rD,0
        LDA     $1,NumBuf+30
        SET     $2,0; STBU $2,$1,1
        SET     $4,0
        PBNN    $0,1F
        SET     $4,1; NEG $0,0,$0
1H      DIVU    $0,$0,10
        GET     $3,rR; ADDU $3,$3,'0'
        STBU    $3,$1,0; SUBU $1,$1,1
        PBNZ    $0,1B
        BZ      $4,2F
        SET     $3,'-'; STBU $3,$1,0; SUBU $1,$1,1
2H      ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
