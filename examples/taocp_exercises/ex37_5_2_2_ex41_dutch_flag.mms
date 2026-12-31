% TAOCP Vol. 3, Section 5.2.2 Exercise 41 [21]
% Dijkstra's Dutch National Flag 3-Way Partition (O(n) single-pass in-place):
%   Partitions 15 elements in {0, 1, 2} into [0..lo-1]=0, [lo..hi]=1, [hi+1..n-1]=2
%   with a single scan and zero extra memory!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 5.2.2-41 [21] Dutch National Flag (3-way):",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Arr     OCTA    2,0,1,2,1,0,0,2,1,0,2,1,0,2,1
N       IS      15

        LOC     #100
Main    LDA     $0,Arr
        SET     $1,0            % lo = 0
        SET     $2,0            % mid = 0
        SET     $3,N-1          % hi = 14

1H      CMP     $255,$2,$3
        BP      $255,Done
        SL      $4,$2,3
        LDO     $5,$0,$4        % v = Arr[mid]
        BNZ     $5,Not0
        % v == 0: swap(Arr[lo], Arr[mid]), lo++, mid++
        SL      $6,$1,3
        LDO     $7,$0,$6
        STO     $5,$0,$6
        STO     $7,$0,$4
        ADD     $1,$1,1
        ADD     $2,$2,1
        JMP     1B
Not0    CMP     $255,$5,1
        BNZ     $255,Is2
        % v == 1: mid++
        ADD     $2,$2,1
        JMP     1B
Is2     % v == 2: swap(Arr[mid], Arr[hi]), hi--
        SL      $6,$3,3
        LDO     $7,$0,$6
        STO     $5,$0,$6
        STO     $7,$0,$4
        SUB     $3,$3,1
        JMP     1B

Done    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $1,0
2H      LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SL      $2,$1,3
        LDO     $4,$0,$2
        PUSHJ   $3,PrintUInt
        ADD     $1,$1,1
        CMP     $255,$1,N
        BN      $255,2B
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
