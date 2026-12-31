% TAOCP Vol. 3, Section 5.3.3 Exercise 14 / Hoare's FIND (Quickselect) [24]
% Finds the k-th smallest element in O(n) expected time via in-place partitioning.
% Queries k = 1, 8, 9, 16 (min, lower-median, upper-median, max) on Knuth's 16 keys:
%   Exact answers: 61, 509, 512, 908!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 5.3.3-14 [24] Quickselect (k=1,8,9,16):",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Orig    OCTA    503,87,512,61,908,170,897,275,653,426,154,509,612,677,765,703
N       IS      16
Queries OCTA    1,8,9,16
NQ      IS      4
        GREG    @
Work    LOC     @+128

        LOC     #100
Main    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDA     $0,Queries
        SET     $1,0
1H      SL      $2,$1,3
        LDO     $3,$0,$2        % k (1-based)
        % Copy Orig -> Work
        LDA     $4,Orig
        LDA     $5,Work
        SET     $6,0
2H      SL      $7,$6,3
        LDO     $8,$4,$7
        STO     $8,$5,$7
        ADD     $6,$6,1
        CMP     $255,$6,N
        BN      $255,2B

        % Call Quickselect(Work, 0, N-1, k-1)
        SET     $5,$5           % Work
        SET     $6,0            % lo
        SET     $7,N-1          % hi
        SUB     $8,$3,1         % target idx (0-based)
        PUSHJ   $4,QSelect      % $4 = answer

        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $6,$4
        PUSHJ   $5,PrintUInt
        ADD     $1,$1,1
        CMP     $255,$1,NQ
        BN      $255,1B

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% QSelect($0 = arr, $1 = lo, $2 = hi, $3 = k) -> $0 = arr[k]
QSelect CMP     $255,$1,$2
        BNN     $255,Done
        % Lomuto partition around pivot = arr[hi]
        SL      $4,$2,3
        LDO     $5,$0,$4        % pivot
        SET     $6,$1           % store = lo
        SET     $7,$1           % i = lo
1H      CMP     $255,$7,$2
        BNN     $255,2F
        SL      $8,$7,3
        LDO     $9,$0,$8
        CMP     $255,$9,$5
        BNN     $255,3F
        % swap arr[store], arr[i]
        SL      $10,$6,3
        LDO     $11,$0,$10
        STO     $9,$0,$10
        STO     $11,$0,$8
        ADD     $6,$6,1
3H      ADD     $7,$7,1
        JMP     1B
2H      % Place pivot at arr[store]
        SL      $10,$6,3
        LDO     $11,$0,$10
        STO     $5,$0,$10
        STO     $11,$0,$4
        % Compare store ($6) with k ($3)
        CMP     $255,$6,$3
        BZ      $255,Hit
        BP      $255,GoLeft
        ADD     $1,$6,1         % lo = store + 1
        JMP     QSelect
GoLeft  SUB     $2,$6,1         % hi = store - 1
        JMP     QSelect
Hit     SET     $0,$5
        POP     1,0
Done    SL      $4,$1,3
        LDO     $0,$0,$4
        POP     1,0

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
