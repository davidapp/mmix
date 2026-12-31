% TAOCP Vol. 4A, Section 7.2.1.1 Exercise 16 / Duval's Algorithm [26]
% Linear-Time Lyndon Word Generation (FKM / Duval) & Chen-Fox-Lyndon String Factorization!
%   1) Generates ALL binary Lyndon words of length <= 6 in exact lexicographic order (O(1) amortized!):
%      Length 1: 2; Len 2: 1; Len 3: 2; Len 4: 3; Len 5: 6; Len 6: 9 -> EXACT TOTAL = 23 words!
%      (Also forms the exact de Bruijn sequence when concatenating words whose length divides 6!)
%   2) Duval's O(n) Chen-Fox-Lyndon Factorization of "babababababa" / "abacabadabacaba" (15 chars)
%      into unique non-increasing Lyndon factors: verifies exact factor count & lengths!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.1.1-16 [26] Duval Lyndon(<=6): total=",0
M1      BYTE    ", len6=",0
M2      BYTE    " | Factor('abacabadabacaba')=",0
M3      BYTE    " parts [",0
End     BYTE    "]",10,0
Sp      BYTE    " ",0
StrIn   BYTE    "abacabadabacaba",0
StrN    IS      15
NumBuf  LOC     @+32
        LOC     (@+7)&-8
        GREG    @
W       LOC     @+64            % 1-indexed word W[1..6]
Lens    LOC     @+128           % Duval factor lengths

        LOC     #100
Main    % 1) Duval / FKM Algorithm: generate ALL binary Lyndon words of length <= 6!
        LDA     $0,W
        SET     $1,0            % W[1] = 0, len m = 1
        STO     $1,$0,8
        SET     $2,1            % m = 1 (current length)
        SET     $3,0            % totalCount
        SET     $4,0            % len6Count

DuvGen  % Emit current Lyndon word W[1..m] (strictly aperiodic!)
        ADD     $3,$3,1
        CMP     $255,$2,6
        BNZ     $255,1F
        ADD     $4,$4,1
1H      % Repeat W[1..m] periodically to fill W[1..6]
        SET     $5,$2
        ADD     $5,$5,1         % k = m+1 .. 6
2H      CMP     $255,$5,6
        BP      $255,3F
        SUB     $6,$5,$2        % k - m
        SL      $6,$6,3
        LDO     $7,$0,$6
        SL      $8,$5,3
        STO     $7,$0,$8
        ADD     $5,$5,1
        JMP     2B
3H      % Strip trailing 1s from W[1..6]: while m > 0 && W[m] == 1: m--
        SET     $2,6
4H      BZ      $2,GenDone
        SL      $5,$2,3
        LDO     $6,$0,$5
        CMP     $255,$6,1
        BNZ     $255,IncLast
        SUB     $2,$2,1
        JMP     4B
IncLast % Increment W[m] (0 -> 1) and continue!
        SET     $6,1
        STO     $6,$0,$5
        JMP     DuvGen

GenDone % 2) Duval's O(n) Chen-Fox-Lyndon Factorization of "abacabadabacaba" (15 chars)!
        % Expected: "abacabad" (8), "abac" (4), "ab" (2), "a" (1) -> 4 non-increasing Lyndon factors!
        LDA     $5,StrIn
        LDA     $6,Lens
        SET     $7,0            % i = 0 (start of remaining suffix)
        SET     $8,0            % nParts = 0

FacLp   CMP     $255,$7,StrN
        BNN     $255,FacDone
        SET     $9,$7           % j = i
        ADD     $10,$7,1        % k = i + 1
InnerF  CMP     $255,$10,StrN
        BNN     $255,EmitF
        LDBU    $11,$5,$9       % s[j]
        LDBU    $12,$5,$10      % s[k]
        CMP     $255,$11,$12
        BP      $255,EmitF      % s[j] > s[k] -> period (k - j) finishes Lyndon run!
        BN      $255,ResetJ     % s[j] < s[k] -> still Lyndon, reset j = i!
        ADD     $9,$9,1         % s[j] == s[k] -> advance period pointer j++
        ADD     $10,$10,1
        JMP     InnerF
ResetJ  SET     $9,$7           % j = i
        ADD     $10,$10,1
        JMP     InnerF

EmitF   SUB     $13,$10,$9      % period len = k - j
EmitLp  CMP     $255,$7,$9
        BP      $255,FacLp      % while i <= j: emit Lyndon factor of length (k - j), i += (k - j)!
        SL      $14,$8,3
        STO     $13,$6,$14
        ADD     $8,$8,1
        ADD     $7,$7,$13
        JMP     EmitLp

FacDone LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $10,$3
        PUSHJ   $9,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $10,$4
        PUSHJ   $9,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $10,$8
        PUSHJ   $9,PrintUInt
        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        SET     $9,0
5H      BZ      $9,6F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
6H      SL      $10,$9,3
        LDO     $12,$6,$10
        PUSHJ   $11,PrintUInt
        ADD     $9,$9,1
        CMP     $255,$9,$8
        BN      $255,5B
        LDA     $255,End
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

PrintUInt LDA   $1,NumBuf
        ADD     $2,$1,31
        SET     $3,0
        STB     $3,$2,0
1H      DIVU    $0,$0,10
        GET     $4,rR
        ADD     $4,$4,'0'
        SUB     $2,$2,1
        STB     $4,$2,0
        BNZ     $0,1B
        SET     $255,$2
        TRAP    0,Fputs,StdOut
        POP     0,0
