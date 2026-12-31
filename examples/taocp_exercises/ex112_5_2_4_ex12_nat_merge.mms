% TAOCP Vol. 3, Section 5.2.4 Algorithm N / Exercise 12 [25]
% Adaptive Natural 2-Way Merge Sort (exploits pre-existing ascending runs in data!):
%   Each pass scans left-to-right identifying maximal ascending runs [lo..mid] and
%   [mid+1..hi], merging adjacent run pairs into an auxiliary buffer until 1 run remains!
%   Sorts Knuth's 16 TAOCP keys -> 61 87 154 ... 897 908 and reports exact merge passes (= 3)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 5.2.4-12 [25] Natural MergeSort (passes=",0
Mid     BYTE    "):",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Keys    OCTA    503,87,512,61,908,170,897,275,653,426,154,509,612,677,765,703
N       IS      16
        GREG    @
Aux     LOC     @+128

        LOC     #100
Main    LDA     $0,Keys         % src
        LDA     $1,Aux          % dst
        SET     $2,0            % passes = 0

PassLp  SET     $3,0            % pos = 0
        SET     $4,0            % runsInPass = 0

RunPair CMP     $255,$3,N
        BNN     $255,EndPass
        % Find end of run 1: [lo=$3 .. mid=$5]
        SET     $5,$3
1H      ADD     $6,$5,1
        CMP     $255,$6,N
        BNN     $255,GotR1
        SL      $7,$5,3
        LDO     $8,$0,$7
        SL      $7,$6,3
        LDO     $9,$0,$7
        CMP     $255,$8,$9
        BP      $255,GotR1
        SET     $5,$6
        JMP     1B

GotR1   ADD     $4,$4,1
        ADD     $6,$5,1         % start of run 2
        CMP     $255,$6,N
        BN      $255,FindR2
        % Only 1 trailing run left: copy [lo..mid] to dst
        SET     $7,$3
2H      CMP     $255,$7,$5
        BP      $255,EndPass
        SL      $8,$7,3
        LDO     $9,$0,$8
        STO     $9,$1,$8
        ADD     $7,$7,1
        JMP     2B

FindR2  % Find end of run 2: [mid+1 .. hi=$10]
        ADD     $4,$4,1
        SET     $10,$6
3H      ADD     $11,$10,1
        CMP     $255,$11,N
        BNN     $255,DoMerge
        SL      $7,$10,3
        LDO     $8,$0,$7
        SL      $7,$11,3
        LDO     $9,$0,$7
        CMP     $255,$8,$9
        BP      $255,DoMerge
        SET     $10,$11
        JMP     3B

DoMerge % Merge src[lo=$3..mid=$5] and src[mid+1=$6..hi=$10] -> dst[lo..hi]
        SET     $11,$3          % i = lo
        SET     $12,$6          % j = mid + 1
        SET     $13,$3          % k = lo
4H      CMP     $255,$11,$5
        BP      $255,CopyR2
        CMP     $255,$12,$10
        BP      $255,CopyR1
        SL      $14,$11,3
        LDO     $15,$0,$14      % src[i]
        SL      $16,$12,3
        LDO     $17,$0,$16      % src[j]
        SL      $18,$13,3
        CMP     $255,$15,$17
        BP      $255,TakeJ
        STO     $15,$1,$18
        ADD     $11,$11,1
        ADD     $13,$13,1
        JMP     4B
TakeJ   STO     $17,$1,$18
        ADD     $12,$12,1
        ADD     $13,$13,1
        JMP     4B
CopyR1  CMP     $255,$11,$5
        BP      $255,AfterM
        SL      $14,$11,3
        LDO     $15,$0,$14
        SL      $18,$13,3
        STO     $15,$1,$18
        ADD     $11,$11,1
        ADD     $13,$13,1
        JMP     CopyR1
CopyR2  CMP     $255,$12,$10
        BP      $255,AfterM
        SL      $16,$12,3
        LDO     $17,$0,$16
        SL      $18,$13,3
        STO     $17,$1,$18
        ADD     $12,$12,1
        ADD     $13,$13,1
        JMP     CopyR2

AfterM  ADD     $3,$10,1        % pos = hi + 1
        JMP     RunPair

EndPass CMP     $255,$4,1
        BNP     $255,Done       % <= 1 run -> already sorted!
        ADD     $2,$2,1         % passes++
        % Swap src <-> dst
        SET     $5,$0
        SET     $0,$1
        SET     $1,$5
        JMP     PassLp

Done    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $4,$2
        PUSHJ   $3,PrintUInt
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        SET     $3,0
5H      LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SL      $4,$3,3
        LDO     $6,$0,$4
        PUSHJ   $5,PrintUInt
        ADD     $3,$3,1
        CMP     $255,$3,N
        BN      $255,5B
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
