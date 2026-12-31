% TAOCP Vol. 1 Fasc. 1, Section 1.4.2' Exercise 10 [27]
% 3-Coroutine Double-Buffered Streaming Pipeline using Symmetric MMIX GO Jumps:
%   Coroutines:
%     1) Producer (P): fills active 4-word buffer from 16-item stream & swaps buffer index (0 <-> 1)
%     2) Transform (T): receives full buffer, squares each item & adds 1 (x -> x^2 + 1) in-place
%     3) Consumer (C): drains transformed buffer, accumulates total sum & count of buffer swaps
%   Verifies sum_{k=1..16} (k^2 + 1) = 1496 + 16 = 1512 across 4 double-buffer handoffs!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.4.2'-10 [27] 3-Coro Double-Buf Pipeline: blocks=",0
M1      BYTE    ", items=",0
M2      BYTE    ", sum=",0
M3      BYTE    " (exact=",0
End     BYTE    ")",10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Stream  OCTA    1,2,3,4, 5,6,7,8, 9,10,11,12, 13,14,15,16
NItems  IS      16
BlkSz   IS      4
        GREG    @
% Double buffers: Buf0 (4 octas), Buf1 (4 octas)
Buf0    LOC     @+32
Buf1    LOC     @+32
% Shared coroutine linkage & state
RetP    OCTA    0               % Producer resume address
RetT    OCTA    0               % Transform resume address
RetC    OCTA    0               % Consumer resume address
CurBuf  OCTA    0               % active buffer ptr passed along pipeline
CurCnt  OCTA    0               % item count in CurBuf (0 = EOF)
DoneSum OCTA    0
DoneBlk OCTA    0
DoneItm OCTA    0

        LOC     #100
Main    % Initialize coroutine continuation registers ($60=P, $61=T, $62=C) — Knuth §1.4.2' 1-instruction GO swap!
        GETA    $60,CoroP
        GETA    $61,CoroT
        GETA    $62,CoroC

        SET     $0,0
        STO     $0,DoneSum
        STO     $0,DoneBlk
        STO     $0,DoneItm

        % Launch pipeline at Consumer (saves MainDone in $63!)
        GO      $63,$62,0

MainDone LDO    $2,DoneBlk      % 4
        LDO     $3,DoneItm      % 16
        LDO     $4,DoneSum      % 1512
        SET     $5,1512
        CMP     $255,$4,$5
        ZSZ     $6,$255,1       % exact = 1

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $8,$2
        PUSHJ   $7,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $8,$3
        PUSHJ   $7,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $8,$4
        PUSHJ   $7,PrintUInt
        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        SET     $8,$6
        PUSHJ   $7,PrintUInt
        LDA     $255,End
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% --- Coroutine P (Producer): fills Buf0 / Buf1 alternatingly, yields to T via GO $60,$61,0 ---
CoroP   LDA     $20,Stream
        SET     $21,0           % stream pos
        SET     $22,0           % double-buffer toggle 0/1
PLoop   CMP     $255,$21,NItems
        BNN     $255,PEof
        LDA     $23,Buf0
        BZ      $22,1F
        LDA     $23,Buf1
1H      XOR     $22,$22,1       % swap double-buffer slot!
        SET     $24,0
2H      SL      $25,$21,3
        LDO     $26,$20,$25
        SL      $27,$24,3
        STO     $26,$23,$27
        ADD     $21,$21,1
        ADD     $24,$24,1
        CMP     $255,$24,BlkSz
        BN      $255,2B
        STO     $23,CurBuf
        STO     $24,CurCnt
        GO      $60,$61,0       % suspend P (save PC -> $60), resume T ($61)!
        JMP     PLoop
PEof    SET     $24,0
        STO     $24,CurCnt
        GO      $60,$61,0

% --- Coroutine T (Transform): pulls block from P, maps x -> x^2 + 1, yields to C ---
CoroT   GO      $61,$60,0       % suspend T ($61), resume P ($60)
        LDO     $32,CurCnt
        BZ      $32,TEof
        LDO     $33,CurBuf
        SET     $34,0
1H      SL      $35,$34,3
        LDO     $36,$33,$35
        MUL     $36,$36,$36
        ADD     $36,$36,1       % x^2 + 1
        STO     $36,$33,$35
        ADD     $34,$34,1
        CMP     $255,$34,$32
        BN      $255,1B
        GO      $61,$62,0       % suspend T ($61), resume C ($62)
        JMP     CoroT
TEof    GO      $61,$62,0

% --- Coroutine C (Consumer): pulls blocks from T until CurCnt == 0 ---
CoroC   GO      $62,$61,0       % suspend C ($62), resume T ($61)
        LDO     $43,CurCnt
        BZ      $43,CDone
        LDO     $44,CurBuf
        LDO     $45,DoneBlk
        ADD     $45,$45,1
        STO     $45,DoneBlk
        LDO     $46,DoneSum
        LDO     $47,DoneItm
        SET     $48,0
1H      SL      $49,$48,3
        LDO     $50,$44,$49
        ADD     $46,$46,$50
        ADD     $47,$47,1
        ADD     $48,$48,1
        CMP     $255,$48,$43
        BN      $255,1B
        STO     $46,DoneSum
        STO     $47,DoneItm
        JMP     CoroC
CDone   GO      $255,$63,0      % return to MainDone!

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
