% TAOCP Vol. 3, Section 5.2.2 - Program Q (Quicksort)
% Sorts Knuth's classic 16-key Chapter 5 table using Knuth/Hoare partitioning
% with sentinels (-inf at K[0], +inf at K[N+1]) and MMIX PUSHJ recursion.

        LOC     Data_Segment
        GREG    @
N       IS      16
Arr     OCTA    -1              % K[0] = -1 sentinel
        OCTA    503,87,512,61,908,170,897,275,653,426,154,509,612,677,765,703
        OCTA    999999          % K[N+1] = +inf sentinel
        GREG    @
Lbl     BYTE    "5.2.2Q Quicksort: ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $1,Arr          % base
        SET     $2,1            % l = 1
        SET     $3,N            % r = 16
        PUSHJ   $0,QSort

        LDA     $255,Lbl; TRAP 0,Fputs,StdOut
        LDA     $1,Arr; SET $2,N
        PUSHJ   $0,PrintArr
        SET     $255,0
        TRAP    0,Halt,0

% --- TAOCP Algorithm 5.2.2Q: QSort($0=base, $1=l, $2=r) ---
QSort   CMP     $255,$1,$2      % if l >= r return
        BNN     $255,QRet
        GET     $3,rJ           % save rJ
        % Q2: pivot K = K[l], i = l, j = r + 1
        SLU     $4,$1,3
        LDO     $5,$0,$4        % K = pivot
        SET     $6,$1           % i = l
        ADDU    $7,$2,1         % j = r + 1

Q3      ADDU    $6,$6,1         % i <- i + 1 until K[i] >= K
        SLU     $8,$6,3
        LDO     $9,$0,$8
        CMP     $255,$9,$5
        BN      $255,Q3

Q4      SUB     $7,$7,1         % j <- j - 1 until K[j] <= K
        SLU     $10,$7,3
        LDO     $11,$0,$10
        CMP     $255,$11,$5
        BP      $255,Q4

Q5      CMP     $255,$7,$6      % if j <= i -> place pivot at j!
        BNP     $255,Q6
        STO     $11,$0,$8       % swap K[i] <-> K[j]
        STO     $9,$0,$10
        JMP     Q3

Q6      STO     $11,$0,$4       % K[l] <- K[j]
        STO     $5,$0,$10       % K[j] <- K (pivot in final spot!)

        % Recurse left: QSort(base, l, j-1)
        SET     $13,$0
        SET     $14,$1
        SUB     $15,$7,1
        PUSHJ   $12,QSort

        % Recurse right: QSort(base, j+1, r)
        SET     $13,$0
        ADDU    $14,$7,1
        SET     $15,$2
        PUSHJ   $12,QSort

        PUT     rJ,$3
QRet    POP     0,0

PrintArr GET    $2,rJ
        SET     $3,1
1H      SLU     $4,$3,3
        LDO     $6,$0,$4
        PUSHJ   $5,PrintUInt
        CMP     $255,$3,$1
        BZ      $255,2F
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
        ADDU    $3,$3,1
        JMP     1B
2H      LDA     $255,NL; TRAP 0,Fputs,StdOut
        PUT     rJ,$2
        POP     0,0

PrintUInt PUT   rD,0
        LDA     $1,NumBuf+30
        SET     $2,0; STBU $2,$1,1
1H      DIVU    $0,$0,10
        GET     $3,rR; ADDU $3,$3,'0'
        STBU    $3,$1,0; SUBU $1,$1,1
        PBNZ    $0,1B
        ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
