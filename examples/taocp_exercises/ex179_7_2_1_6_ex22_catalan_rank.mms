% TAOCP Vol. 4A, Section 7.2.1.6 Exercise 22 [26]
% Catalan Dyck-Path / Balanced Parentheses Ranking & Unranking Bijection (C_4 = 14)!
%   Builds exact ballot DP table B[x][y] = # valid paths from (x, y) to (2N, 0) staying at y >= 0
%   (where '(' is (+1,+1) and ')' is (+1,-1), N = 4 -> B[0][0] = C_4 = 14!).
%   1) Unrank(r) maps every rank r in 0..13 to its unique lexicographic 8-char Dyck word ('(' < ')')!
%   2) Rank(w) maps that Dyck word w back to an integer r' in 0..13!
%   Verifies bijective identity Rank(Unrank(r)) == r for ALL 14/14 ranks and prints r=0, r=7, r=13!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.1.6-22 [26] Catalan Rank/Unrank (C4=14): bij_ok=",0
M1      BYTE    "/14 | r0=",0
M2      BYTE    ", r7=",0
M3      BYTE    ", r13=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
N       IS      4
Len     IS      8
        GREG    @
% Ballot DP table B[x][y] for x=0..8, y=0..4 (9 rows * 6 cols = 54 octas = 432B; stride 6 octas = 48B)
DP      LOC     @+448
        GREG    @
Word    LOC     @+16
Save0   LOC     @+16
Save7   LOC     @+16
Save13  LOC     @+16

        LOC     #100
Main    % 1) Build Ballot DP table: B[8][0] = 1, others 0;
        %    For x = 7 down to 0, y = 0..4: B[x][y] = (y+1<=4 ? B[x+1][y+1] : 0) + (y>0 ? B[x+1][y-1] : 0)!
        LDA     $0,DP
        SET     $1,0
        SET     $2,0
1H      SL      $3,$1,3
        STO     $2,$0,$3
        ADD     $1,$1,1
        CMP     $255,$1,54
        BN      $255,1B

        % B[8][0] = 1 (offset = 8*48 + 0 = 384)
        SET     $1,1
        SET     $2,384
        STO     $1,$0,$2

        SET     $3,7            % x = 7 down to 0
DpX     SET     $4,0            % y = 0..4
DpY     SET     $5,0            % sum = 0
        ADD     $6,$3,1
        MUL     $6,$6,48        % row (x+1) offset
        % Up move '(' -> y+1 (valid if y+1 <= 4)
        CMP     $255,$4,4
        BNN     $255,NoUp
        ADD     $7,$4,1
        SL      $7,$7,3
        ADD     $7,$6,$7
        LDO     $8,$0,$7
        ADD     $5,$5,$8
NoUp    % Down move ')' -> y-1 (valid if y > 0)
        BZ      $4,NoDn
        SUB     $7,$4,1
        SL      $7,$7,3
        ADD     $7,$6,$7
        LDO     $8,$0,$7
        ADD     $5,$5,$8
NoDn    MUL     $9,$3,48
        SL      $10,$4,3
        ADD     $9,$9,$10
        STO     $5,$0,$9
        ADD     $4,$4,1
        CMP     $255,$4,5
        BN      $255,DpY
        SUB     $3,$3,1
        BNN     $3,DpX

        LDO     $1,$0,0         % B[0][0] = C_4 = 14!

        % 2) Test bijective identity Rank(Unrank(r)) == r for ALL r = 0..13!
        SET     $2,0            % bijOk = 0
        SET     $3,0            % r = 0..13
TestLp  SET     $5,$3
        PUSHJ   $4,UnrankDyck   % writes Word[0..7]
        PUSHJ   $4,RankDyck     % $4 = computed rank r'
        CMP     $255,$4,$3
        BNZ     $255,2F
        ADD     $2,$2,1
2H      % Save r=0, r=7, r=13 for display
        BNZ     $3,Chk7
        LDA     $5,Save0
        PUSHJ   $4,CopyWord
Chk7    CMP     $255,$3,7
        BNZ     $255,Chk13
        LDA     $5,Save7
        PUSHJ   $4,CopyWord
Chk13   CMP     $255,$3,13
        BNZ     $255,NxtR
        LDA     $5,Save13
        PUSHJ   $4,CopyWord
NxtR    ADD     $3,$3,1
        CMP     $255,$3,$1
        BN      $255,TestLp

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $5,$2
        PUSHJ   $4,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        LDA     $255,Save0
        TRAP    0,Fputs,StdOut
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        LDA     $255,Save7
        TRAP    0,Fputs,StdOut
        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        LDA     $255,Save13
        TRAP    0,Fputs,StdOut
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% UnrankDyck($0 = rank r in 0..13): fills Word[0..7] ('(' < ')' lexicographically!)
UnrankDyck LDA  $1,DP
        LDA     $2,Word
        SET     $3,0            % y = 0
        SET     $4,0            % x = 0..7
1H      % Count completions starting with '(' -> B[x+1][y+1] (0 if y==4)
        SET     $5,0
        CMP     $255,$3,4
        BNN     $255,2F
        ADD     $6,$4,1
        MUL     $6,$6,48
        ADD     $7,$3,1
        SL      $7,$7,3
        ADD     $6,$6,$7
        LDO     $5,$1,$6        % cntOpen = B[x+1][y+1]
2H      CMP     $255,$0,$5
        BNN     $255,PickCl
        % Emit '(' and y++
        SET     $8,'('
        STB     $8,$2,$4
        ADD     $3,$3,1
        JMP     3F
PickCl  % Subtract cntOpen from rank, emit ')' and y--
        SUB     $0,$0,$5
        SET     $8,')'
        STB     $8,$2,$4
        SUB     $3,$3,1
3H      ADD     $4,$4,1
        CMP     $255,$4,Len
        BN      $255,1B
        SET     $8,0
        STB     $8,$2,Len
        POP     0,0

% RankDyck() -> $0 = lexicographic rank of Word[0..7] in 0..13
RankDyck LDA    $1,DP
        LDA     $2,Word
        SET     $0,0            % rank = 0
        SET     $3,0            % y = 0
        SET     $4,0            % x = 0..7
1H      LDBU    $5,$2,$4
        CMP     $255,$5,'('
        BNZ     $255,IsCl
        ADD     $3,$3,1
        JMP     2F
IsCl    % Add B[x+1][y+1] (if y < 4) for skipped '(' branch!
        CMP     $255,$3,4
        BNN     $255,3F
        ADD     $6,$4,1
        MUL     $6,$6,48
        ADD     $7,$3,1
        SL      $7,$7,3
        ADD     $6,$6,$7
        LDO     $8,$1,$6
        ADD     $0,$0,$8
3H      SUB     $3,$3,1
2H      ADD     $4,$4,1
        CMP     $255,$4,Len
        BN      $255,1B
        POP     1,0

% CopyWord($0 = dst)
CopyWord LDA    $1,Word
        SET     $2,0
1H      LDBU    $3,$1,$2
        STB     $3,$0,$2
        ADD     $2,$2,1
        CMP     $255,$2,9
        BN      $255,1B
        POP     0,0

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
