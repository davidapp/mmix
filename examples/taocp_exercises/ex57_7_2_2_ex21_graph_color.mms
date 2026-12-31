% TAOCP Vol. 4B, Section 7.2.2 Exercise 21 [24]
% Graph k-Coloring Backtracking Solver on the Famous Petersen Graph (10 vertices, 15 edges):
%   Outer 5-cycle: 0-1-2-3-4-0
%   Inner 5-star:  5-7-9-6-8-5
%   Spokes:        0-5, 1-6, 2-7, 3-8, 4-9
%   Proves chromatic number chi(Petersen) = 3:
%     2-colorable = 0 (contains odd 5-cycles), 3-colorable = 1 (0 conflicts across all 15 edges)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2-21 [24] Petersen Coloring: 2col=",0
Mid1    BYTE    ", 3col=",0
Mid2    BYTE    ", conflicts=",0
Mid3    BYTE    ", colors=",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NV      IS      10
NE      IS      15
Edges   OCTA    0,1, 1,2, 2,3, 3,4, 4,0
        OCTA    5,7, 7,9, 9,6, 6,8, 8,5
        OCTA    0,5, 1,6, 2,7, 3,8, 4,9
        GREG    @
Color   LOC     @+96            % Color[0..9] in 1..k
MaxK    OCTA    0

        LOC     #100
Main    % Test k = 2 (expect 0)
        SET     $1,2
        PUSHJ   $0,TryK         % $0 = 0

        % Test k = 3 (expect 1)
        SET     $2,3
        PUSHJ   $1,TryK         % $1 = 1

        % Verify 0 conflicting edges across all 15 edges of Petersen graph
        LDA     $2,Edges
        LDA     $3,Color
        SET     $4,0            % conflicts = 0
        SET     $5,0            % e = 0..14
1H      SL      $6,$5,4
        LDO     $7,$2,$6        % u
        ADD     $6,$6,8
        LDO     $8,$2,$6        % v
        SL      $7,$7,3
        LDO     $7,$3,$7        % Color[u]
        SL      $8,$8,3
        LDO     $8,$3,$8        % Color[v]
        CMP     $255,$7,$8
        BNZ     $255,2F
        ADD     $4,$4,1
2H      ADD     $5,$5,1
        CMP     $255,$5,NE
        BN      $255,1B

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $6,$0
        PUSHJ   $5,PrintUInt
        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        SET     $6,$1
        PUSHJ   $5,PrintUInt
        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        SET     $6,$4
        PUSHJ   $5,PrintUInt
        LDA     $255,Mid3
        TRAP    0,Fputs,StdOut
        SET     $5,0
3H      LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SL      $6,$5,3
        LDO     $8,$3,$6
        PUSHJ   $7,PrintUInt
        ADD     $5,$5,1
        CMP     $255,$5,NV
        BN      $255,3B
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% TryK($0 = k) -> $0 = 1 if k-colorable else 0
TryK    GET     $1,rJ
        STO     $0,MaxK
        LDA     $2,Color
        SET     $3,0
        SET     $4,0
1H      SL      $5,$3,3
        STO     $4,$2,$5
        ADD     $3,$3,1
        CMP     $255,$3,NV
        BN      $255,1B
        SET     $5,0            % start at vertex 0
        PUSHJ   $4,ColBT
        SET     $0,$4
        PUT     rJ,$1
        POP     1,0

% ColBT($0 = v) -> $0 = 1 if vertices v..NV-1 can be colored
ColBT   CMP     $255,$0,NV
        BNZ     $255,CBTCont
        SET     $0,1
        POP     1,0
CBTCont GET     $1,rJ
        LDA     $2,Color
        LDA     $3,Edges
        LDO     $4,MaxK
        SET     $5,1            % try color c = 1..MaxK
TryC    CMP     $255,$5,$4
        BP      $255,CBTFail
        % Check all edges incident to v against already-colored neighbors
        SET     $6,0            % e = 0..NE-1
        SET     $7,1            % ok = 1
ChkE    SL      $8,$6,4
        LDO     $9,$3,$8        % u
        ADD     $8,$8,8
        LDO     $10,$3,$8       % w
        CMP     $255,$9,$0
        BZ      $255,CheckW
        CMP     $255,$10,$0
        BZ      $255,CheckU
        JMP     NextE
CheckW  SL      $11,$10,3
        LDO     $12,$2,$11
        CMP     $255,$12,$5
        BNZ     $255,NextE
        SET     $7,0
        JMP     AfterChk
CheckU  SL      $11,$9,3
        LDO     $12,$2,$11
        CMP     $255,$12,$5
        BNZ     $255,NextE
        SET     $7,0
        JMP     AfterChk
NextE   ADD     $6,$6,1
        CMP     $255,$6,NE
        BN      $255,ChkE
AfterChk BZ     $7,NextC
        SL      $8,$0,3
        STO     $5,$2,$8        % Color[v] = c
        ADD     $10,$0,1
        PUSHJ   $9,ColBT
        BZ      $9,UndoC
        SET     $0,1
        PUT     rJ,$1
        POP     1,0
UndoC   SET     $9,0
        STO     $9,$2,$8
NextC   ADD     $5,$5,1
        JMP     TryC
CBTFail SET     $0,0
        PUT     rJ,$1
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
