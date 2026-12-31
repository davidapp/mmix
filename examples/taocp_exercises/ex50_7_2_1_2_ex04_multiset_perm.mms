% TAOCP Vol. 4A, Section 7.2.1.2 Exercise 4 [22]
% Lexicographic Multiset Permutations (Algorithm L on repeated elements {1, 1, 2, 3}):
%   Generates all 4! / (2! 1! 1!) = 12 distinct permutations in exact lexicographic order:
%   1123 1132 1213 1231 1312 1321 2113 2131 2311 3112 3121 3211.

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.1.2-4 [22] Multiset Perms {1,1,2,3}:",0
Sp      BYTE    " ",0
End1    BYTE    " (n=",0
End2    BYTE    ")",10,0
NumBuf  LOC     @+32
OutStr  BYTE    "0000",0
        LOC     (@+7)&-8
Arr     OCTA    1,1,2,3         % initial sorted multiset
N       IS      4

        LOC     #100
Main    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDA     $0,Arr
        LDA     $1,OutStr
        SET     $2,0            % count

Emit    % Format Arr[0..3] into OutStr and print
        SET     $3,0
1H      SL      $4,$3,3
        LDO     $5,$0,$4
        ADDU    $5,$5,'0'
        STBU    $5,$1,$3
        ADD     $3,$3,1
        CMP     $255,$3,N
        BN      $255,1B
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $255,$1
        TRAP    0,Fputs,StdOut
        ADD     $2,$2,1

        % Step L2: Find largest j in 0..N-2 with Arr[j] < Arr[j+1]
        SET     $3,N-2          % j = 2
2H      SL      $4,$3,3
        LDO     $5,$0,$4        % Arr[j]
        ADD     $6,$4,8
        LDO     $7,$0,$6        % Arr[j+1]
        CMP     $255,$5,$7
        BN      $255,FoundJ
        SUB     $3,$3,1
        BNN     $3,2B
        JMP     Done            % no ascent -> finished!

FoundJ  % Step L3: Find largest l > j with Arr[j] < Arr[l]
        SET     $6,N-1          % l = 3
3H      SL      $7,$6,3
        LDO     $8,$0,$7        % Arr[l]
        CMP     $255,$5,$8
        BN      $255,SwapJL
        SUB     $6,$6,1
        JMP     3B

SwapJL  STO     $8,$0,$4        % Arr[j] <-> Arr[l]
        STO     $5,$0,$7

        % Step L4: Reverse suffix Arr[j+1 .. N-1]
        ADD     $6,$3,1         % lo = j + 1
        SET     $7,N-1          % hi = N - 1
4H      CMP     $255,$6,$7
        BNN     $255,Emit
        SL      $8,$6,3
        LDO     $9,$0,$8
        SL      $10,$7,3
        LDO     $11,$0,$10
        STO     $11,$0,$8
        STO     $9,$0,$10
        ADD     $6,$6,1
        SUB     $7,$7,1
        JMP     4B

Done    LDA     $255,End1
        TRAP    0,Fputs,StdOut
        SET     $4,$2
        PUSHJ   $3,PrintUInt
        LDA     $255,End2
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
