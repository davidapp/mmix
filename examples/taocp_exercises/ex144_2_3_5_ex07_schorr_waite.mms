% TAOCP Vol. 1, Section 2.3.5 Exercise 7 [32]
% Schorr-Waite Stackless Graph-Marking Garbage Collector (Pointer-Reversal O(1)-Space GC!):
%   Zero recursion & zero auxiliary stack! Uses only 2 bits per node (MARK & TAG) and 2 pointers (P, T)
%   by temporarily reversing LEFT/RIGHT links on the way down and restoring them identically on the way up!
%   10-node heap graph (nodes 1..10, 0=NULL) with shared DAG edges & cycles:
%     Root = 1; Reachable = {1, 2, 3, 4, 5} (5 live, with cycle 5->1 & shared node 4);
%     Unreachable island = {6, 7, 8, 9, 10} (5 garbage, with cycle 7->8->7)!
%   Verifies live=5, swept=5, AND proves ALL 20 LEFT/RIGHT pointers restored bit-for-bit identically!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 2.3.5-7 [32] Schorr-Waite Stackless GC: live=",0
M1      BYTE    ", swept=",0
M2      BYTE    ", links_restored=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NNodes  IS      10
% Heap node arrays (index 0 = NULL, 1..10 = objects)
%   1:(L=2, R=3), 2:(L=4, R=5), 3:(L=4, R=0), 4:(L=2, R=0) [cycle 2<->4], 5:(L=1, R=0) [cycle 1->2->5->1]
%   Garbage: 6:(L=7, R=8), 7:(L=8, R=9), 8:(L=7, R=10), 9:(L=0, R=0), 10:(L=6, R=0)
Left    OCTA    0,  2,4,4,2,1,  7,8,7,0,6
Right   OCTA    0,  3,5,0,0,0,  8,9,10,0,0
        GREG    @
OrigL   OCTA    0,  2,4,4,2,1,  7,8,7,0,6
OrigR   OCTA    0,  3,5,0,0,0,  8,9,10,0,0
        GREG    @
Mark    OCTA    0,  0,0,0,0,0,  0,0,0,0,0
Tag     OCTA    0,  0,0,0,0,0,  0,0,0,0,0   % 0 = returning from LEFT, 1 = returning from RIGHT

        LOC     #100
Main    LDA     $0,Left
        LDA     $1,Right
        LDA     $2,Mark
        LDA     $3,Tag

        % --- Knuth Vol. 1 §2.3.5 Algorithm E (Schorr-Waite Pointer Reversal!) ---
        SET     $4,1            % P = root (1)
        SET     $5,0            % T = parent trail (0 = NULL)

SWMark  % Mark P if non-null
        SL      $6,$4,3
        SET     $7,1
        STO     $7,$2,$6        % Mark[P] = 1

        % Step 1: Try descending into Q = Left[P]
        LDO     $8,$0,$6        % Q = Left[P]
        BZ      $8,TryRight
        SL      $9,$8,3
        LDO     $10,$2,$9       % Mark[Q]
        BNZ     $10,TryRight    % already marked!
        % Reverse Left[P] -> T, Tag[P] = 0, T = P, P = Q!
        STO     $5,$0,$6        % Left[P] = T
        SET     $7,0
        STO     $7,$3,$6        % Tag[P] = 0
        SET     $5,$4           % T = P
        SET     $4,$8           % P = Q
        JMP     SWMark

TryRight % Step 2: Try descending into Q = Right[P]
        SL      $6,$4,3
        LDO     $8,$1,$6        % Q = Right[P]
        BZ      $8,Ascend
        SL      $9,$8,3
        LDO     $10,$2,$9       % Mark[Q]
        BNZ     $10,Ascend
        % Reverse Right[P] -> T, Tag[P] = 1, T = P, P = Q!
        STO     $5,$1,$6        % Right[P] = T
        SET     $7,1
        STO     $7,$3,$6        % Tag[P] = 1
        SET     $5,$4           % T = P
        SET     $4,$8           % P = Q
        JMP     SWMark

Ascend  % Step 3: Retreat up reversed trail T!
        BZ      $5,SWDone       % T == 0 -> traversal complete!
        SET     $8,$5           % Q = T
        SL      $9,$8,3
        LDO     $10,$3,$9       % Tag[Q]
        BNZ     $10,RetRight

        % Tag[Q] == 0: returning from LEFT child! Restore Left[Q] = P, T = old Left[Q], P = Q, then TryRight!
        LDO     $5,$0,$9        % T = Left[Q] (saved grandparent!)
        STO     $4,$0,$9        % Left[Q] = P (restored!)
        SET     $4,$8           % P = Q
        JMP     TryRight

RetRight % Tag[Q] == 1: returning from RIGHT child! Restore Right[Q] = P, T = old Right[Q], P = Q, keep ascending!
        LDO     $5,$1,$9        % T = Right[Q] (saved grandparent!)
        STO     $4,$1,$9        % Right[Q] = P (restored!)
        SET     $7,0
        STO     $7,$3,$9        % Tag[Q] = 0
        SET     $4,$8           % P = Q
        JMP     Ascend

SWDone  % Sweep phase: count live (Mark==1) & swept (Mark==0), and verify ALL Left/Right pointers restored!
        LDA     $11,OrigL
        LDA     $12,OrigR
        SET     $13,0           % live
        SET     $14,0           % swept
        SET     $15,1           % linksOk
        SET     $16,1
1H      SL      $17,$16,3
        LDO     $18,$2,$17
        BZ      $18,2F
        ADD     $13,$13,1
        JMP     3F
2H      ADD     $14,$14,1
3H      LDO     $19,$0,$17
        LDO     $20,$11,$17
        CMP     $255,$19,$20
        BZ      $255,4F
        SET     $15,0
4H      LDO     $19,$1,$17
        LDO     $20,$12,$17
        CMP     $255,$19,$20
        BZ      $255,5F
        SET     $15,0
5H      ADD     $16,$16,1
        CMP     $255,$16,NNodes
        BNP     $255,1B

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $18,$13
        PUSHJ   $17,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $18,$14
        PUSHJ   $17,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $18,$15
        PUSHJ   $17,PrintUInt
        LDA     $255,NL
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
