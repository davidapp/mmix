% TAOCP Vol. 3, Section 5.2.3 Exercise 18 [20]
% Binary Min-Heap Priority Queue (Push / PopMin / DecreaseKey on 1-based heap).
% Pushes {50, 20, 80, 10, 40, 30, 60}, pops min (10), pushes {5, 25},
% decreases key at index 4 (80 -> 12) and sifts up, then drains all elements in exact sorted order!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 5.2.3-18 [20] Min-Heap PQ drain:",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Init    OCTA    50,20,80,10,40,30,60
NInit   IS      7
HeapSz  OCTA    0
Heap    LOC     @+160           % 1-based Heap[1..19]

        LOC     #100
Main    % Push 7 initial keys
        LDA     $0,Init
        SET     $1,0
1H      SL      $2,$1,3
        LDO     $4,$0,$2
        PUSHJ   $3,HeapPush
        ADD     $1,$1,1
        CMP     $255,$1,NInit
        BN      $255,1B

        % Pop min (10)
        PUSHJ   $2,HeapPop      % returns 10 in $2
        SET     $0,$2           % remember first popped = 10

        % Push 5 and 25
        SET     $3,5
        PUSHJ   $2,HeapPush
        SET     $3,25
        PUSHJ   $2,HeapPush

        % Replace largest element (80) via DecreaseKey -> 12
        LDA     $1,Heap
        LDO     $2,HeapSz
        SET     $3,1
2H      CMP     $255,$3,$2
        BP      $255,3F
        SL      $4,$3,3
        LDO     $5,$1,$4
        CMP     $255,$5,80
        BNZ     $255,SkipDec
        SET     $6,$3           % index of 80
        SET     $7,12           % new key = 12
        PUSHJ   $5,HeapDecKey
        JMP     3F
SkipDec ADD     $3,$3,1
        JMP     2B

3H      LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        % Print first popped (10), then drain remaining 8 items: 5 12 20 25 30 40 50 60
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $2,$0
        PUSHJ   $1,PrintUInt

4H      LDO     $1,HeapSz
        BZ      $1,Done
        PUSHJ   $2,HeapPop
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $3,$2
        PUSHJ   $2,PrintUInt
        JMP     4B

Done    LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% HeapPush($0 = key)
HeapPush LDA    $1,Heap
        LDO     $2,HeapSz
        ADD     $2,$2,1
        STO     $2,HeapSz
        % Sift up from i = $2
1H      CMP     $255,$2,1
        BNP     $255,2F
        SR      $3,$2,1         % p = i / 2
        SL      $4,$3,3
        LDO     $5,$1,$4        % Heap[p]
        CMP     $255,$5,$0
        BNP     $255,2F
        SL      $6,$2,3
        STO     $5,$1,$6
        SET     $2,$3
        JMP     1B
2H      SL      $6,$2,3
        STO     $0,$1,$6
        POP     0,0

% HeapDecKey($0 = idx, $1 = newVal)
HeapDecKey LDA  $2,Heap
1H      CMP     $255,$0,1
        BNP     $255,2F
        SR      $3,$0,1
        SL      $4,$3,3
        LDO     $5,$2,$4
        CMP     $255,$5,$1
        BNP     $255,2F
        SL      $6,$0,3
        STO     $5,$2,$6
        SET     $0,$3
        JMP     1B
2H      SL      $6,$0,3
        STO     $1,$2,$6
        POP     0,0

% HeapPop() -> $0 = min element
HeapPop LDA     $1,Heap
        LDO     $2,HeapSz
        LDO     $0,$1,8         % min = Heap[1]
        SL      $3,$2,3
        LDO     $4,$1,$3        % last = Heap[n]
        SUB     $2,$2,1
        STO     $2,HeapSz
        BZ      $2,PopDone
        % Sift down $4 from i = 1
        SET     $5,1
1H      SL      $6,$5,1         % c = 2*i
        CMP     $255,$6,$2
        BP      $255,3F
        % If c+1 <= n and Heap[c+1] < Heap[c], c++
        ADD     $7,$6,1
        CMP     $255,$7,$2
        BP      $255,2F
        SL      $8,$6,3
        LDO     $9,$1,$8
        SL      $10,$7,3
        LDO     $11,$1,$10
        CMP     $255,$11,$9
        BNN     $255,2F
        SET     $6,$7
2H      SL      $8,$6,3
        LDO     $9,$1,$8
        CMP     $255,$4,$9
        BNP     $255,3F
        SL      $10,$5,3
        STO     $9,$1,$10
        SET     $5,$6
        JMP     1B
3H      SL      $10,$5,3
        STO     $4,$1,$10
PopDone POP     1,0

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
