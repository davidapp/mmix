% TAOCP Vol. 3, Section 5.2.1 - Programs S (Insertion Sort) & D (Shellsort)
% Sorts Knuth's classic 16-key Chapter 5 table using BOTH:
%   1) Algorithm 5.2.1S: Straight Insertion Sort
%   2) Algorithm 5.2.1D: Shellsort (Diminishing Increment Sort, h = 4, 2, 1)
% Expected: 61 87 154 170 275 426 503 509 512 612 653 677 703 765 897 908

        LOC     Data_Segment
        GREG    @
N       IS      16
ArrS    OCTA    0,503,87,512,61,908,170,897,275,653,426,154,509,612,677,765,703
        GREG    @
ArrD    OCTA    0,503,87,512,61,908,170,897,275,653,426,154,509,612,677,765,703
        GREG    @
Incr    OCTA    4,2,1,0         % Shellsort diminishing increments h_s
LblS    BYTE    "5.2.1S Insertion: ",0
LblD    BYTE    "5.2.1D Shellsort: ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    % 1) Straight Insertion Sort (Algorithm 5.2.1S)
        LDA     $1,ArrS; SET $2,N
        PUSHJ   $0,InsSort
        LDA     $255,LblS; TRAP 0,Fputs,StdOut
        LDA     $1,ArrS; SET $2,N
        PUSHJ   $0,PrintArr

        % 2) Shellsort (Algorithm 5.2.1D)
        LDA     $1,ArrD; SET $2,N; LDA $3,Incr
        PUSHJ   $0,ShellSort
        LDA     $255,LblD; TRAP 0,Fputs,StdOut
        LDA     $1,ArrD; SET $2,N
        PUSHJ   $0,PrintArr

        SET     $255,0
        TRAP    0,Halt,0

% --- TAOCP Algorithm 5.2.1S: InsSort($0=base, $1=n) (1-based) ---
% j=$2, i=$3, K=$4
InsSort SET     $2,2            % S1: j = 2..n
S1      CMP     $255,$2,$1
        BP      $255,SDone
        SLU     $5,$2,3
        LDO     $4,$0,$5        % S2: K <- K[j]
        SUB     $3,$2,1         % i <- j - 1
S3      SLU     $6,$3,3
        LDO     $7,$0,$6        % K[i]
        CMP     $255,$4,$7      % if K >= K[i] goto S5
        BNN     $255,S5
        ADDU    $8,$6,8         % K[i+1] <- K[i]
        STO     $7,$0,$8
        SUB     $3,$3,1         % S4: i <- i - 1
        PBP     $3,S3
S5      ADDU    $8,$3,1         % S5: K[i+1] <- K
        SLU     $8,$8,3
        STO     $4,$0,$8
        ADDU    $2,$2,1
        JMP     S1
SDone   POP     0,0

% --- TAOCP Algorithm 5.2.1D: ShellSort($0=base, $1=n, $2=incrPtr) ---
ShellSort LDO   $3,$2,0         % D1: h <- incr[s]
        BZ      $3,DDone
        ADDU    $2,$2,8
        ADDU    $4,$3,1         % D2: j = h+1 .. n
D2      CMP     $255,$4,$1
        BP      $255,ShellSort
        SLU     $5,$4,3
        LDO     $6,$0,$5        % D3: K <- K[j]
        SUB     $7,$4,$3        % i <- j - h
D4      SLU     $8,$7,3
        LDO     $9,$0,$8        % K[i]
        CMP     $255,$6,$9      % if K >= K[i] goto D6
        BNN     $255,D6
        ADDU    $10,$7,$3       % D5: K[i+h] <- K[i]
        SLU     $10,$10,3
        STO     $9,$0,$10
        SUB     $7,$7,$3        % i <- i - h
        PBP     $7,D4
D6      ADDU    $10,$7,$3       % D6: K[i+h] <- K
        SLU     $10,$10,3
        STO     $6,$0,$10
        ADDU    $4,$4,1
        JMP     D2
DDone   POP     0,0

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
