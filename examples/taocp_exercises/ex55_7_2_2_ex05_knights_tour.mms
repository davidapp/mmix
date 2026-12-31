% TAOCP Vol. 4B, Section 7.2.2 Exercise 5 [26]
% Knight's Tour on a 5x5 Chessboard (Backtracking from corner (0,0) with Warnsdorff's Rule):
%   Visits all 25 squares exactly once via legal knight moves (+-1,+-2) / (+-2,+-1).
%   Independently verifies that all 25 cells are visited (steps 1..25) and every consecutive
%   step satisfies (dr^2 + dc^2 == 5)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2-5 [26] Knight's Tour 5x5: found=",0
Mid1    BYTE    ", visited=",0
Mid2    BYTE    ", valid_jumps=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
DR      OCTA    -2,-2,-1,-1, 1, 1, 2, 2
DC      OCTA    -1, 1,-2, 2,-2, 2,-1, 1
        GREG    @
Board   LOC     @+200           % 25 octas (0 = unvisited, 1..25 = step number)
PathR   LOC     @+208           % PathR[1..25]
        GREG    @
PathC   LOC     @+208           % PathC[1..25]

        LOC     #100
Main    % Clear Board[0..24]
        LDA     $0,Board
        SET     $1,0
        SET     $2,0
1H      SL      $3,$1,3
        STO     $2,$0,$3
        ADD     $1,$1,1
        CMP     $255,$1,25
        BN      $255,1B

        % Start at (0,0) as step 1
        SET     $2,1
        STO     $2,$0,0
        LDA     $1,PathR
        LDA     $2,PathC
        SET     $3,0
        STO     $3,$1,8         % PathR[1] = 0
        STO     $3,$2,8         % PathC[1] = 0

        SET     $4,0            % r = 0
        SET     $5,0            % c = 0
        SET     $6,1            % step = 1
        PUSHJ   $3,SolveKT      % $3 = 1 if found

        % Verify: count visited cells and valid jumps (dr^2 + dc^2 == 5)
        SET     $4,0            % visited count
        SET     $5,0
2H      SL      $6,$5,3
        LDO     $7,$0,$6
        BZ      $7,3F
        ADD     $4,$4,1
3H      ADD     $5,$5,1
        CMP     $255,$5,25
        BN      $255,2B

        SET     $5,0            % valid jump count (should be 24)
        SET     $6,1            % s = 1..24
4H      SL      $7,$6,3
        LDO     $8,$1,$7        % r1
        LDO     $9,$2,$7        % c1
        ADD     $7,$7,8
        LDO     $10,$1,$7       % r2
        LDO     $11,$2,$7       % c2
        SUB     $8,$10,$8
        MUL     $8,$8,$8
        SUB     $9,$11,$9
        MUL     $9,$9,$9
        ADD     $8,$8,$9
        CMP     $255,$8,5
        BNZ     $255,5F
        ADD     $5,$5,1
5H      ADD     $6,$6,1
        CMP     $255,$6,25
        BN      $255,4B

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $7,$3
        PUSHJ   $6,PrintUInt
        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        SET     $7,$4
        PUSHJ   $6,PrintUInt
        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        SET     $7,$5
        PUSHJ   $6,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% SolveKT($0 = r, $1 = c, $2 = step) -> $0 = 1 if tour complete else 0
SolveKT CMP     $255,$2,25
        BNZ     $255,KTCont
        SET     $0,1
        POP     1,0
KTCont  GET     $3,rJ
        LDA     $4,Board
        LDA     $5,DR
        LDA     $6,DC
        % Simple Warnsdorff selection: try moves ordered by onward degree (0..8)!
        % Try priority pass degWant = 0..8 so smallest-degree neighbor is explored first
        SET     $7,0            % degWant = 0..8
PassLp  CMP     $255,$7,8
        BP      $255,KTFail
        SET     $8,0            % d = 0..7
DirLp   SL      $9,$8,3
        LDO     $10,$5,$9       % dr
        LDO     $11,$6,$9       % dc
        ADD     $10,$0,$10      % nr = r + dr
        ADD     $11,$1,$11      % nc = c + dc
        BN      $10,NextDir
        CMP     $255,$10,5
        BNN     $255,NextDir
        BN      $11,NextDir
        CMP     $255,$11,5
        BNN     $255,NextDir
        MUL     $12,$10,5
        ADD     $12,$12,$11
        SL      $12,$12,3
        LDO     $13,$4,$12      % Board[nr][nc]
        BNZ     $13,NextDir

        % Count onward degree of (nr, nc)
        SET     $14,0           % deg = 0
        SET     $15,0           % k = 0..7
DegLp   SL      $16,$15,3
        LDO     $17,$5,$16
        LDO     $18,$6,$16
        ADD     $17,$10,$17
        ADD     $18,$11,$18
        BN      $17,NDeg
        CMP     $255,$17,5
        BNN     $255,NDeg
        BN      $18,NDeg
        CMP     $255,$18,5
        BNN     $255,NDeg
        MUL     $19,$17,5
        ADD     $19,$19,$18
        SL      $19,$19,3
        LDO     $20,$4,$19
        BNZ     $20,NDeg
        ADD     $14,$14,1
NDeg    ADD     $15,$15,1
        CMP     $255,$15,8
        BN      $255,DegLp

        CMP     $255,$14,$7     % onward deg == degWant?
        BNZ     $255,NextDir

        % Place step+1 at (nr, nc)
        ADD     $15,$2,1
        STO     $15,$4,$12
        LDA     $16,PathR
        LDA     $17,PathC
        SL      $18,$15,3
        STO     $10,$16,$18
        STO     $11,$17,$18

        SET     $20,$10
        SET     $21,$11
        SET     $22,$15
        PUSHJ   $19,SolveKT
        BZ      $19,UndoKT
        SET     $0,1
        PUT     rJ,$3
        POP     1,0
UndoKT  SET     $15,0
        STO     $15,$4,$12
NextDir ADD     $8,$8,1
        CMP     $255,$8,8
        BN      $255,DirLp
        ADD     $7,$7,1
        JMP     PassLp
KTFail  SET     $0,0
        PUT     rJ,$3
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
