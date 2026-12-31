% TAOCP Vol. 3, Section 5.4.1 Exercise 5 [25]
% 4-Way Tournament Tree of Losers Merge (Knuth's External Multiway Merge Engine):
%   Merges 4 pre-sorted runs of 4 keys each (= Knuth's 16 TAOCP keys) using a
%   4-leaf Loser Tree (only log2(4) = 2 comparisons per output key!).
%   Outputs all 16 keys in exact ascending order: 61 87 154 ... 897 908.

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 5.4.1-5 [25] 4-Way Loser Tree Merge:",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
INF     OCTA    999999
% 4 sorted runs of 4 elements + sentinel INF each (5 octas per run = 40 bytes)
Run0    OCTA    61,87,503,512,999999
Run1    OCTA    170,275,897,908,999999
Run2    OCTA    154,426,509,653,999999
Run3    OCTA    612,677,703,765,999999
        GREG    @
RunBase OCTA    Run0,Run1,Run2,Run3
Pos     OCTA    0,0,0,0         % current index in each run (0..4)
CurKey  OCTA    0,0,0,0         % current head key of run r
Loser   OCTA    0,0,0,0         % Loser[0]=overall winner, Loser[1..3]=internal loser indices

        LOC     #100
Main    % Load initial head keys CurKey[r] = Run[r][0]
        LDA     $0,RunBase
        LDA     $1,Pos
        LDA     $2,CurKey
        LDA     $3,Loser
        SET     $4,0
1H      SL      $5,$4,3
        LDO     $6,$0,$5        % &Run[r][0]
        LDO     $7,$6,0
        STO     $7,$2,$5        % CurKey[r] = Run[r][0]
        ADD     $4,$4,1
        CMP     $255,$4,4
        BN      $255,1B

        % Build initial 4-leaf Loser Tree:
        %   Match (0 vs 1) -> loser in Loser[2], winner wL
        %   Match (2 vs 3) -> loser in Loser[3], winner wR
        %   Match (wL vs wR) -> loser in Loser[1], overall winner in Loser[0]
        LDO     $4,$2,0         % k0
        LDO     $5,$2,8         % k1
        CMP     $255,$4,$5
        BP      $255,L01
        SET     $6,0            % wL = 0
        SET     $7,1            % loser = 1
        JMP     M23
L01     SET     $6,1
        SET     $7,0
M23     STO     $7,$3,16        % Loser[2]
        LDO     $4,$2,16        % k2
        LDO     $5,$2,24        % k3
        CMP     $255,$4,$5
        BP      $255,L23
        SET     $8,2            % wR = 2
        SET     $9,3            % loser = 3
        JMP     MTop
L23     SET     $8,3
        SET     $9,2
MTop    STO     $9,$3,24        % Loser[3]
        SL      $10,$6,3
        LDO     $4,$2,$10       % CurKey[wL]
        SL      $10,$8,3
        LDO     $5,$2,$10       % CurKey[wR]
        CMP     $255,$4,$5
        BP      $255,LTop
        STO     $6,$3,0         % Loser[0] = overall winner = wL
        STO     $8,$3,8         % Loser[1] = loser = wR
        JMP     Emit
LTop    STO     $8,$3,0
        STO     $6,$3,8

Emit    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $4,0            % emitted = 0..15
OutLp   LDO     $5,$3,0         % w = Loser[0] (winning run)
        SL      $6,$5,3
        LDO     $7,$2,$6        % key = CurKey[w]
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $9,$7
        PUSHJ   $8,PrintUInt

        % Advance run w and load next key
        LDO     $8,$1,$6        % Pos[w]
        ADD     $8,$8,1
        STO     $8,$1,$6
        LDO     $9,$0,$6        % RunBase[w]
        SL      $10,$8,3
        LDO     $11,$9,$10      % next key (or INF)
        STO     $11,$2,$6       % CurKey[w] = next key

        % Replay tournament bottom-up from leaf (w + 4) to root node 1!
        ADD     $8,$5,4
        SR      $8,$8,1         % t = (w + 4) / 2 in {2, 3}
Replay  BZ      $8,RepDone
        SL      $9,$8,3
        LDO     $10,$3,$9       % opp = Loser[t]
        SL      $11,$5,3
        LDO     $12,$2,$11      % CurKey[w]
        SL      $11,$10,3
        LDO     $13,$2,$11      % CurKey[opp]
        CMP     $255,$12,$13
        BNP     $255,KeepW      % w <= opp -> w keeps winning!
        % Swap w and Loser[t]
        STO     $5,$3,$9        % Loser[t] = w
        SET     $5,$10          % w = opp
KeepW   SR      $8,$8,1         % t = t / 2
        JMP     Replay
RepDone STO     $5,$3,0         % Loser[0] = new overall winner

        ADD     $4,$4,1
        CMP     $255,$4,16
        BN      $255,OutLp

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
