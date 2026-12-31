% TAOCP Vol. 1 Fasc. 1, Section 1.4.1' Exercise 8 [24]
% Top-Down Memoized Dynamic Programming via PUSHJ: Levenshtein Edit Distance!
%   Computes minimum insert/delete/replace edits:
%     edit("kitten", "sitting") = 3
%     edit("taocp", "mmix")     = 5

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.4.1'-8 [24] Memoized EditDist: ('kitten','sitting')=",0
Mid     BYTE    ", ('taocp','mmix')=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
StrA1   BYTE    "kitten",0
StrB1   BYTE    "sitting",0
StrA2   BYTE    "taocp",0
StrB2   BYTE    "mmix",0
        LOC     (@+7)&-8
CurA    OCTA    0
CurB    OCTA    0
        GREG    @
% 10x10 memo table (-1 = uncomputed)
Memo    LOC     @+800

        LOC     #100
Main    % 1) edit("kitten", 6, "sitting", 7) = 3
        LDA     $1,StrA1
        SET     $2,6
        LDA     $3,StrB1
        SET     $4,7
        PUSHJ   $0,RunEdit      % $0 = 3

        % 2) edit("taocp", 5, "mmix", 4) = 5
        LDA     $2,StrA2
        SET     $3,5
        LDA     $4,StrB2
        SET     $5,4
        PUSHJ   $1,RunEdit      % $1 = 5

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

% RunEdit($0=A, $1=lenA, $2=B, $3=lenB) -> $0 = edit distance
RunEdit GET     $4,rJ
        STO     $0,CurA
        STO     $2,CurB
        % Clear 100 entries of Memo to -1
        LDA     $5,Memo
        NEG     $6,0,1
        SET     $7,0
1H      SL      $8,$7,3
        STO     $6,$5,$8
        ADD     $7,$7,1
        CMP     $255,$7,100
        BN      $255,1B
        SET     $6,$1
        SET     $7,$3
        PUSHJ   $5,EditDP
        SET     $0,$5
        PUT     rJ,$4
        POP     1,0

% EditDP($0 = i, $1 = j) -> $0 = edit distance of A[0..i-1] and B[0..j-1]
EditDP  BNZ     $0,1F
        SET     $0,$1
        POP     1,0
1H      BNZ     $1,2F
        POP     1,0             % $0 = i
2H      LDA     $2,Memo
        MUL     $3,$0,10
        ADD     $3,$3,$1
        SL      $3,$3,3
        LDO     $4,$2,$3
        BN      $4,3F
        SET     $0,$4           % memo hit!
        POP     1,0
3H      GET     $5,rJ
        LDOU    $6,CurA
        LDOU    $7,CurB
        SUB     $8,$0,1
        LDBU    $8,$6,$8        % A[i-1]
        SUB     $9,$1,1
        LDBU    $9,$7,$9        % B[j-1]
        CMP     $10,$8,$9
        ZSNZ    $10,$10,1       % subCost = (A[i-1] != B[j-1]) ? 1 : 0

        % d1 = EditDP(i-1, j-1) + subCost
        SUB     $12,$0,1
        SUB     $13,$1,1
        PUSHJ   $11,EditDP
        ADD     $11,$11,$10     % best = d1

        % d2 = EditDP(i-1, j) + 1 (delete)
        SUB     $13,$0,1
        SET     $14,$1
        PUSHJ   $12,EditDP
        ADD     $12,$12,1
        CMP     $255,$12,$11
        BNN     $255,4F
        SET     $11,$12

4H      % d3 = EditDP(i, j-1) + 1 (insert)
        SET     $13,$0
        SUB     $14,$1,1
        PUSHJ   $12,EditDP
        ADD     $12,$12,1
        CMP     $255,$12,$11
        BNN     $255,5F
        SET     $11,$12

5H      STO     $11,$2,$3       % Memo[i][j] = best
        SET     $0,$11
        PUT     rJ,$5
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
