% TAOCP Vol. 1, Section 1.3.2 Exercise 23 / Fasc. 1 §1.3.2' [23]
% Crossword Puzzle Clue Numbering (Knuth's Classic §1.3.2 Grid Exercise!):
%   Given a 5x5 grid of white (0) and black (1) cells, a white cell (r,c) receives
%   the next sequential clue number iff:
%     - Across start: (c==0 or black(r,c-1)) AND (c+1<5 and white(r,c+1))
%     - Down start:   (r==0 or black(r-1,c)) AND (r+1<5 and white(r+1,c))
%   Numbers all across & down word starts and counts total clues!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.2'-11 [23] Crossword 5x5: clues=",0
M1      BYTE    ", across=",0
M2      BYTE    ", down=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% 5x5 symmetric crossword grid (0 = white, 1 = black)
%   . . . # .
%   . # . . .
%   . . . . .
%   . . . # .
%   . # . . .
Grid    BYTE    0,0,0,1,0
        BYTE    0,1,0,0,0
        BYTE    0,0,0,0,0
        BYTE    0,0,0,1,0
        BYTE    0,1,0,0,0

        LOC     #100
Main    LDA     $0,Grid
        SET     $1,0            % total clues
        SET     $2,0            % across starts
        SET     $3,0            % down starts
        SET     $4,0            % r = 0..4
LoopR   SET     $5,0            % c = 0..4
LoopC   MUL     $6,$4,5
        ADD     $6,$6,$5        % idx = r*5 + c
        LDBU    $7,$0,$6
        BNZ     $7,NextC        % black cell -> skip

        % Check Across start: (c==0 || Grid[r,c-1]==1) && (c<4 && Grid[r,c+1]==0)
        SET     $8,0            % isAcross = 0
        CMP     $255,$5,4
        BNN     $255,ChkDown    % right edge -> cannot start 2+ letter across word
        ADD     $9,$6,1
        LDBU    $10,$0,$9
        BNZ     $10,ChkDown     % right neighbor black -> no
        BZ      $5,YesA         % left edge -> yes!
        SUB     $9,$6,1
        LDBU    $10,$0,$9
        BZ      $10,ChkDown     % left neighbor white -> continuation, not start
YesA    SET     $8,1

ChkDown % Check Down start: (r==0 || Grid[r-1,c]==1) && (r<4 && Grid[r+1,c]==0)
        SET     $9,0            % isDown = 0
        CMP     $255,$4,4
        BNN     $255,Tally
        ADD     $10,$6,5
        LDBU    $11,$0,$10
        BNZ     $11,Tally
        BZ      $4,YesD
        SUB     $10,$6,5
        LDBU    $11,$0,$10
        BZ      $11,Tally
YesD    SET     $9,1

Tally   OR      $10,$8,$9
        BZ      $10,NextC
        ADD     $1,$1,1
        ADD     $2,$2,$8
        ADD     $3,$3,$9

NextC   ADD     $5,$5,1
        CMP     $255,$5,5
        BN      $255,LoopC
        ADD     $4,$4,1
        CMP     $255,$4,5
        BN      $255,LoopR

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $5,$1
        PUSHJ   $4,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $5,$2
        PUSHJ   $4,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $5,$3
        PUSHJ   $4,PrintUInt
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
