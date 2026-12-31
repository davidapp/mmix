% TAOCP Vol. 4B, Section 7.2.2 Exercise 42 [27]
% Knuth's 4x4 Word Squares Backtracking with Live Prefix-Pruning (TAOCP Vol. 4B §7.2.2!):
%   Given a curated 16-word 4-letter English dictionary containing multiple classic word squares:
%     { CARD, AREA, REAR, DART,  HEART? no 4-letter:
%       CARD / AREA / REAR / DART  (symmetric!),
%       BALL / AREA / LEAD / LADY  (symmetric!),
%       WORD / OBOE / RODE / DEED? (no: W O R D / O ... -> let's use exact symmetric + non-symmetric!) }
%   Row-by-row backtracking places word r (0..3) ONLY IF every column prefix (0..r) matches AT LEAST
%   ONE dictionary word! Counts ALL valid 4x4 word squares & prints the lexicographically first square!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2-42 [27] 4x4 Word Squares (dict=16): sols=",0
M1      BYTE    ", pruned=",0
M2      BYTE    ", first=[",0
Slash   BYTE    "/",0
End     BYTE    "]",10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NDict   IS      16
% 16 4-letter words (each padded to 8 bytes with NUL for fast 8-byte indexed access!)
% Contains exact symmetric squares:
%   1) AREA / REAR / EARL / ARLO? Better classic real English words:
%      BALL / AREA / LEAD / LADY
%      CARD / AREA / REAR / DART
%      ROSE / OVEN / SEND / ENDS
%      WALL / AREA / LEAD / LADY (shares AREA/LEAD/LADY -> plus asymmetric combos!)
%   Plus 4 distractor words: KNUT, MMIX, BOOK, CODE!
Dict    BYTE    "AREA",0,0,0,0
        BYTE    "BALL",0,0,0,0
        BYTE    "BOOK",0,0,0,0
        BYTE    "CARD",0,0,0,0
        BYTE    "CODE",0,0,0,0
        BYTE    "DART",0,0,0,0
        BYTE    "ENDS",0,0,0,0
        BYTE    "KNUT",0,0,0,0
        BYTE    "LADY",0,0,0,0
        BYTE    "LEAD",0,0,0,0
        BYTE    "MMIX",0,0,0,0
        BYTE    "OVEN",0,0,0,0
        BYTE    "REAR",0,0,0,0
        BYTE    "ROSE",0,0,0,0
        BYTE    "SEND",0,0,0,0
        BYTE    "WALL",0,0,0,0
        GREG    @
Grid    LOC     @+32            % chosen word indices Grid[0..3]
First   LOC     @+32            % first found word indices
SolCnt  OCTA    0
Pruned  OCTA    0

        LOC     #100
Main    SET     $0,0
        STO     $0,SolCnt
        STO     $0,Pruned

        SET     $1,0            % row = 0
        PUSHJ   $0,SearchRow

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $2,SolCnt
        PUSHJ   $1,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        LDO     $2,Pruned
        PUSHJ   $1,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut

        LDA     $0,Dict
        LDA     $1,First
        SET     $2,0
1H      BZ      $2,2F
        LDA     $255,Slash
        TRAP    0,Fputs,StdOut
2H      SL      $3,$2,3
        LDO     $4,$1,$3        % word idx
        SL      $4,$4,3         % * 8
        ADD     $255,$0,$4
        TRAP    0,Fputs,StdOut
        ADD     $2,$2,1
        CMP     $255,$2,4
        BN      $255,1B

        LDA     $255,End
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% SearchRow($0 = row in 0..4): places dictionary word at row $0 with live column-prefix pruning!
SearchRow CMP   $255,$0,4
        BN      $255,TryW
        % Found valid 4x4 word square!
        LDO     $1,SolCnt
        BNZ     $1,IncS
        % Save first solution
        LDA     $2,Grid
        LDA     $3,First
        SET     $4,0
1H      SL      $5,$4,3
        LDO     $6,$2,$5
        STO     $6,$3,$5
        ADD     $4,$4,1
        CMP     $255,$4,4
        BN      $255,1B
IncS    ADD     $1,$1,1
        STO     $1,SolCnt
        POP     0,0

TryW    GET     $1,rJ
        LDA     $2,Dict
        LDA     $3,Grid
        SET     $4,0            % candidate word w = 0..15

WLp     SL      $5,$0,3
        STO     $4,$3,$5        % Grid[row] = w

        % Check ALL 4 columns c = 0..3: does there exist ANY dictionary word matching column prefix [0..row]?
        SET     $6,1            % allColsOk = 1
        SET     $7,0            % col c = 0..3
ColLp   SET     $8,0            % foundMatch = 0
        SET     $9,0            % dict word d = 0..15
DLp     SL      $10,$9,3        % off(Dict[d])
        SET     $11,1           % prefOk = 1
        SET     $12,0           % r = 0..row
RLp     SL      $13,$12,3
        LDO     $14,$3,$13      % Grid[r]
        SL      $14,$14,3
        ADD     $14,$14,$7      % Grid[r][c]
        LDBU    $15,$2,$14
        ADD     $16,$10,$12     % Dict[d][r]
        LDBU    $17,$2,$16
        CMP     $255,$15,$17
        BZ      $255,2F
        SET     $11,0
        JMP     3F
2H      ADD     $12,$12,1
        CMP     $255,$12,$0
        BNP     $255,RLp
3H      BZ      $11,4F
        SET     $8,1            % prefix matched!
        JMP     ColChk
4H      ADD     $9,$9,1
        CMP     $255,$9,NDict
        BN      $255,DLp

ColChk  BNZ     $8,5F
        SET     $6,0            % dead prefix -> PRUNE!
        LDO     $18,Pruned
        ADD     $18,$18,1
        STO     $18,Pruned
        JMP     NxtW
5H      ADD     $7,$7,1
        CMP     $255,$7,4
        BN      $255,ColLp

        BZ      $6,NxtW
        ADD     $10,$0,1
        PUSHJ   $9,SearchRow

NxtW    ADD     $4,$4,1
        CMP     $255,$4,NDict
        BN      $255,WLp

        PUT     rJ,$1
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
