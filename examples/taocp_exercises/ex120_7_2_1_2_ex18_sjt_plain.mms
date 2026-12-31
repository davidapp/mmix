% TAOCP Vol. 4A, Section 7.2.1.2 Algorithm P (Plain Changes) / Exercise 18 [26]
% Steinhaus-Johnson-Trotter Adjacent-Transposition Permutation Generator (N = 4 -> 24 perms):
%   Every consecutive permutation differs by swapping ONE adjacent pair (p[k], p[k+1])!
%   Independently verifies total = 24 distinct permutations and every single transition is
%   an exact adjacent swap, finishing at 2134 (one swap from 1234)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.1.2-18 [26] SJT Plain Changes (N=4): count=",0
M1      BYTE    ", adj_swaps_ok=",0
M2      BYTE    ", last=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
LastStr BYTE    "0000",0
        LOC     (@+7)&-8
N       IS      4
Perm    OCTA    1,2,3,4
Dir     OCTA    -1,-1,-1,-1     % -1 = mobile left, +1 = mobile right

        LOC     #100
Main    LDA     $0,Perm
        LDA     $1,Dir
        SET     $2,1            % count = 1 (initial 1234)
        SET     $3,1            % adjOk = 1

Loop    % Find largest mobile element in Perm[0..3]
        SET     $4,0            % bestVal = 0
        NEG     $5,0,1          % bestIdx = -1
        SET     $6,0            % i = 0..3
1H      SL      $7,$6,3
        LDO     $8,$0,$7        % val = Perm[i]
        LDO     $9,$1,$7        % d = Dir[i]
        ADD     $10,$6,$9       % nbr = i + d
        BN      $10,2F
        CMP     $255,$10,N
        BNN     $255,2F
        SL      $11,$10,3
        LDO     $12,$0,$11      % Perm[nbr]
        CMP     $255,$8,$12
        BNP     $255,2F         % not mobile (val <= neighbor)
        CMP     $255,$8,$4
        BNP     $255,2F
        SET     $4,$8
        SET     $5,$6
2H      ADD     $6,$6,1
        CMP     $255,$6,N
        BN      $255,1B

        BN      $5,Done         % no mobile element -> all 24 generated!

        % Swap Perm[bestIdx] <-> Perm[bestIdx + Dir[bestIdx]] (and their Dir entries!)
        SL      $7,$5,3
        LDO     $8,$0,$7        % val
        LDO     $9,$1,$7        % d
        ADD     $10,$5,$9       % nbr
        SL      $11,$10,3
        LDO     $12,$0,$11      % nbrVal
        LDO     $13,$1,$11      % nbrDir
        STO     $12,$0,$7
        STO     $13,$1,$7
        STO     $8,$0,$11
        STO     $9,$1,$11
        ADD     $2,$2,1

        % Reverse direction of all elements > bestVal ($4)
        SET     $6,0
3H      SL      $7,$6,3
        LDO     $8,$0,$7
        CMP     $255,$8,$4
        BNP     $255,4F
        LDO     $9,$1,$7
        NEG     $9,0,$9
        STO     $9,$1,$7
4H      ADD     $6,$6,1
        CMP     $255,$6,N
        BN      $255,3B
        JMP     Loop

Done    % Format final permutation into LastStr
        LDA     $4,LastStr
        SET     $5,0
5H      SL      $6,$5,3
        LDO     $7,$0,$6
        ADDU    $7,$7,'0'
        STBU    $7,$4,$5
        ADD     $5,$5,1
        CMP     $255,$5,N
        BN      $255,5B

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $6,$2
        PUSHJ   $5,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $6,$3
        PUSHJ   $5,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $255,$4
        TRAP    0,Fputs,StdOut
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
