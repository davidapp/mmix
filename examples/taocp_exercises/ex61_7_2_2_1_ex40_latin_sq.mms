% TAOCP Vol. 4B, Section 7.2.2.1 Exercise 40 / Vol. 4A §7 [27]
% Reduced 4x4 Latin Squares Enumeration via Bitmask Backtracking:
%   First row fixed as [1, 2, 3, 4], first column fixed as [1, 2, 3, 4]^T.
%   Counts all reduced Latin squares of order 4 (= 4, giving 4 * 4! * 3! = 576 total 4x4 Latin squares)
%   and prints the lexicographically first reduced 4x4 Latin square!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2.1-40 [27] Reduced 4x4 Latin Squares: count=",0
Mid     BYTE    ", total_4x4=",0
FirstL  BYTE    ", first=[",0
Slash   BYTE    "/",0
End     BYTE    "]",10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
        GREG    @
Grid    OCTA    1,2,3,4, 2,0,0,0, 3,0,0,0, 4,0,0,0
        GREG    @
First   LOC     @+128
RowM    OCTA    #1E,#04,#08,#10 % bitmasks of used digits {1..4}: row0={1,2,3,4}, row1={2}, row2={3}, row3={4}
ColM    OCTA    #1E,#04,#08,#10 % col0={1,2,3,4}, col1={2}, col2={3}, col3={4}
Cnt     OCTA    0

        LOC     #100
Main    SET     $0,0
        STO     $0,Cnt
        % Search 9 interior cells (idx = 0..8 -> r = 1 + idx/3, c = 1 + idx%3)
        SET     $1,0
        PUSHJ   $0,SolveLS

        LDO     $0,Cnt          % reduced count = 4
        MUL     $1,$0,144       % total = reduced * 4! * 3! = 4 * 24 * 6 = 576

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $3,$0
        PUSHJ   $2,PrintUInt
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        SET     $3,$1
        PUSHJ   $2,PrintUInt
        LDA     $255,FirstL
        TRAP    0,Fputs,StdOut

        LDA     $2,First
        SET     $3,0            % r = 0..3
1H      BZ      $3,2F
        LDA     $255,Slash
        TRAP    0,Fputs,StdOut
2H      SET     $4,0            % c = 0..3
3H      SL      $5,$3,2
        ADD     $5,$5,$4
        SL      $5,$5,3
        LDO     $7,$2,$5
        PUSHJ   $6,PrintUInt
        ADD     $4,$4,1
        CMP     $255,$4,4
        BN      $255,3B
        ADD     $3,$3,1
        CMP     $255,$3,4
        BN      $255,1B

        LDA     $255,End
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% SolveLS($0 = interior index 0..8)
SolveLS CMP     $255,$0,9
        BNZ     $255,LSCont
        LDO     $1,Cnt
        ADD     $2,$1,1
        STO     $2,Cnt
        BNZ     $1,LSRet
        LDA     $3,Grid
        LDA     $4,First
        SET     $5,0
1H      SL      $6,$5,3
        LDO     $7,$3,$6
        STO     $7,$4,$6
        ADD     $5,$5,1
        CMP     $255,$5,16
        BN      $255,1B
LSRet   POP     0,0

LSCont  GET     $1,rJ
        PUT     rD,0
        DIVU    $2,$0,3         % r - 1
        GET     $3,rR           % c - 1
        ADD     $2,$2,1         % r in 1..3
        ADD     $3,$3,1         % c in 1..3
        LDA     $4,Grid
        LDA     $5,RowM
        LDA     $6,ColM
        SL      $7,$2,3         % &RowM[r]
        SL      $8,$3,3         % &ColM[c]
        LDO     $9,$5,$7        % rm
        LDO     $10,$6,$8       % cm
        OR      $11,$9,$10      % used = rm | cm
        SL      $12,$2,2
        ADD     $12,$12,$3
        SL      $12,$12,3       % &Grid[r*4 + c]

        SET     $13,1           % digit d = 1..4
TryD    SET     $14,1
        SLU     $14,$14,$13     % bit = 1 << d
        AND     $255,$11,$14
        BNZ     $255,NextD
        % Place d
        STO     $13,$4,$12
        OR      $15,$9,$14
        STO     $15,$5,$7
        OR      $15,$10,$14
        STO     $15,$6,$8
        ADD     $17,$0,1
        PUSHJ   $16,SolveLS
        % Restore masks
        STO     $9,$5,$7
        STO     $10,$6,$8
NextD   ADD     $13,$13,1
        CMP     $255,$13,4
        BNP     $255,TryD
        PUT     rJ,$1
        POP     0,0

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
