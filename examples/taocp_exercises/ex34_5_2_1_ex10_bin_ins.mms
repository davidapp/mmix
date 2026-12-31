% TAOCP Vol. 3, Section 5.2.1 Exercise 10 [18]
% Binary Insertion Sort: uses binary search over K[0..j-1] to locate the exact
% insertion slot in O(log j) comparisons, then shifts elements right.
% Sorts Knuth's classic 16 TAOCP keys -> 61 87 154 ... 897 908.

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 5.2.1-10 [18] Binary Insertion Sort:",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Keys    OCTA    503,87,512,61,908,170,897,275,653,426,154,509,612,677,765,703
N       IS      16

        LOC     #100
Main    LDA     $0,Keys
        SET     $1,1            % j = 1..N-1
1H      CMP     $255,$1,N
        BNN     $255,Done
        SL      $2,$1,3
        LDO     $3,$0,$2        % key = Keys[j]
        % Binary search for first pos in [0..j] where Keys[pos] > key
        SET     $4,0            % lo = 0
        SET     $5,$1           % hi = j
2H      CMP     $255,$4,$5
        BNN     $255,3F
        ADD     $6,$4,$5
        SR      $6,$6,1         % mid = (lo + hi) / 2
        SL      $7,$6,3
        LDO     $8,$0,$7
        CMP     $255,$8,$3
        BP      $255,4F         % Keys[mid] > key -> hi = mid
        ADD     $4,$6,1         % lo = mid + 1
        JMP     2B
4H      SET     $5,$6
        JMP     2B
3H      % Shift Keys[lo..j-1] right by 1 into [lo+1..j]
        SET     $6,$1
5H      CMP     $255,$6,$4
        BNP     $255,6F
        SUB     $7,$6,1
        SL      $8,$7,3
        LDO     $9,$0,$8
        SL      $8,$6,3
        STO     $9,$0,$8
        SUB     $6,$6,1
        JMP     5B
6H      SL      $8,$4,3
        STO     $3,$0,$8        % Keys[lo] = key
        ADD     $1,$1,1
        JMP     1B

Done    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $1,0
7H      LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SL      $2,$1,3
        LDO     $4,$0,$2
        PUSHJ   $3,PrintUInt
        ADD     $1,$1,1
        CMP     $255,$1,N
        BN      $255,7B
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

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
