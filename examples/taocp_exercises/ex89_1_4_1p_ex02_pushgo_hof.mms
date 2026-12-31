% TAOCP Vol. 1 Fasc. 1, Section 1.4.1' Exercise 2 [20]
% Dynamic Indirect Calls via PUSHGO: Higher-Order MapReduce(arr, n, mapFn, init, redFn).
%   1) Map(Square) + Reduce(Add) on [1,2,3,4,5] -> sum of squares = 55
%   2) Map(Cube)   + Reduce(Add) on [1,2,3,4,5] -> sum of cubes   = 225 (= 15^2!)

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.4.1'-2 [20] PUSHGO MapReduce [1..5]: sum_sq=",0
Mid     BYTE    ", sum_cube=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Arr     OCTA    1,2,3,4,5
N       IS      5

        LOC     #100
Main    % 1) MapReduce(Arr, 5, FnSq, 0, FnAdd) -> 55
        LDA     $1,Arr
        SET     $2,N
        GETA    $3,FnSq
        SET     $4,0
        GETA    $5,FnAdd
        PUSHJ   $0,MapReduce    % $0 = 55

        % 2) MapReduce(Arr, 5, FnCube, 0, FnAdd) -> 225
        LDA     $2,Arr
        SET     $3,N
        GETA    $4,FnCube
        SET     $5,0
        GETA    $6,FnAdd
        PUSHJ   $1,MapReduce    % $1 = 225

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $3,$0
        PUSHJ   $2,PrintUInt
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        SET     $3,$1
        PUSHJ   $2,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% MapReduce($0=arr, $1=n, $2=mapFn, $3=acc, $4=redFn) -> $0=final acc
MapReduce GET   $5,rJ
        SET     $6,0            % i = 0..n-1
1H      CMP     $255,$6,$1
        BNN     $255,2F
        SL      $7,$6,3
        LDO     $9,$0,$7        % arr[i]
        PUSHGO  $8,$2,0         % $8 = mapFn(arr[i])
        SET     $10,$3          % acc
        SET     $11,$8          % mapped
        PUSHGO  $9,$4,0         % $9 = redFn(acc, mapped)
        SET     $3,$9
        ADD     $6,$6,1
        JMP     1B
2H      SET     $0,$3
        PUT     rJ,$5
        POP     1,0

FnSq    MUL     $0,$0,$0
        POP     1,0
FnCube  MUL     $1,$0,$0
        MUL     $0,$1,$0
        POP     1,0
FnAdd   ADD     $0,$0,$1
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
