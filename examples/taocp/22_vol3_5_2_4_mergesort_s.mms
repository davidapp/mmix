% TAOCP Vol. 3, Section 5.2.4 - Program S (Straight Two-Way Merge Sort)
% Non-recursive bottom-up two-way merge sort (widths 1, 2, 4, 8) ping-ponging
% between two buffers BufA and BufB on Knuth's 16-key Chapter 5 array.

        LOC     Data_Segment
        GREG    @
N       IS      16
BufA    OCTA    503,87,512,61,908,170,897,275,653,426,154,509,612,677,765,703
        GREG    @
BufB    LOC     @+128
        GREG    @
Lbl     BYTE    "5.2.4S MergeSort: ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $0,BufA         % src buffer
        LDA     $1,BufB         % dst buffer
        SET     $2,1            % run width p = 1, 2, 4, 8

PassLp  CMP     $255,$2,N       % while p < N
        BNN     $255,Done
        SET     $3,0            % left = 0
MergeLp CMP     $255,$3,N       % while left < N
        BNN     $255,SwapBuf
        ADDU    $4,$3,$2        % mid = min(left + p, N)
        CMP     $255,$4,N
        BNP     $255,1F
        SET     $4,N
1H      ADDU    $5,$4,$2        % right = min(mid + p, N)
        CMP     $255,$5,N
        BNP     $255,2F
        SET     $5,N
2H      SET     $6,$3           % i = left
        SET     $7,$4           % j = mid
        SET     $8,$3           % k = left (dst index)

MTwo    CMP     $255,$6,$4      % i < mid ?
        BNN     $255,CopyR
        CMP     $255,$7,$5      % j < right ?
        BNN     $255,CopyL
        SLU     $9,$6,3; LDO $10,$0,$9    % src[i]
        SLU     $11,$7,3; LDO $12,$0,$11  % src[j]
        SLU     $13,$8,3
        CMP     $255,$10,$12    % stable: take src[i] if src[i] <= src[j]
        BP      $255,TakeR
        STO     $10,$1,$13
        ADDU    $6,$6,1; ADDU $8,$8,1
        JMP     MTwo
TakeR   STO     $12,$1,$13
        ADDU    $7,$7,1; ADDU $8,$8,1
        JMP     MTwo

CopyL   CMP     $255,$6,$4
        BNN     $255,NextRun
        SLU     $9,$6,3; LDO $10,$0,$9
        SLU     $13,$8,3; STO $10,$1,$13
        ADDU    $6,$6,1; ADDU $8,$8,1
        JMP     CopyL

CopyR   CMP     $255,$7,$5
        BNN     $255,NextRun
        SLU     $11,$7,3; LDO $12,$0,$11
        SLU     $13,$8,3; STO $12,$1,$13
        ADDU    $7,$7,1; ADDU $8,$8,1
        JMP     CopyR

NextRun SET     $3,$5           % left <- right
        JMP     MergeLp

SwapBuf SET     $14,$0          % swap src <-> dst
        SET     $0,$1
        SET     $1,$14
        SLU     $2,$2,1         % p <- 2*p
        JMP     PassLp

Done    LDA     $255,Lbl; TRAP 0,Fputs,StdOut
        SET     $1,$0           % $0 holds final sorted buffer!
        SET     $2,N
        PUSHJ   $0,PrintArr0
        SET     $255,0
        TRAP    0,Halt,0

% PrintArr0($0=base, $1=n) 0-based
PrintArr0 GET   $2,rJ
        SET     $3,0
1H      SLU     $4,$3,3
        LDO     $6,$0,$4
        PUSHJ   $5,PrintUInt
        ADDU    $3,$3,1
        CMP     $255,$3,$1
        BNN     $255,2F
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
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
