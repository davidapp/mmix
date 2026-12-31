% TAOCP Vol. 3, Section 5.2.2 - Program B (Bubble Sort with BOUND Tracking)
% Sorts Knuth's classic 16-key Chapter 5 table using Algorithm 5.2.2B, tracking
% the last exchange position t to skip already-settled tails on each pass.

        LOC     Data_Segment
        GREG    @
N       IS      16
Arr     OCTA    0,503,87,512,61,908,170,897,275,653,426,154,509,612,677,765,703
        GREG    @
Lbl     BYTE    "5.2.2B Bubble   : ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $0,Arr          % base (1-based)
        SET     $1,N            % B1: BOUND <- N

B2      SET     $2,0            % t <- 0 (last exchange index)
        SET     $3,1            % j <- 1
B3      CMP     $255,$3,$1      % j < BOUND ?
        BNN     $255,B4
        SLU     $4,$3,3
        LDO     $5,$0,$4        % K[j]
        LDO     $6,$0,$4        % compute offset j+1
        ADDU    $7,$4,8
        LDO     $6,$0,$7        % K[j+1]
        CMP     $255,$5,$6      % if K[j] <= K[j+1] no swap
        BNP     $255,B3Next
        STO     $6,$0,$4        % swap K[j] <-> K[j+1]
        STO     $5,$0,$7
        SET     $2,$3           % t <- j
B3Next  ADDU    $3,$3,1
        JMP     B3

B4      BZ      $2,Done         % if t == 0, sorted!
        SET     $1,$2           % BOUND <- t
        JMP     B2

Done    LDA     $255,Lbl; TRAP 0,Fputs,StdOut
        LDA     $1,Arr; SET $2,N
        PUSHJ   $0,PrintArr
        SET     $255,0
        TRAP    0,Halt,0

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
