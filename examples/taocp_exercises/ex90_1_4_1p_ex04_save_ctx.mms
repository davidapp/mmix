% TAOCP Vol. 1 Fasc. 1, Section 1.4.1' Exercise 4 [22]
% Hardware Context Snapshot & Restore via MMIX SAVE and UNSAVE!
%   Inside a nested subroutine call, saves the entire active register stack, global
%   registers, rG, rA, rB, rD, rE, rH, rJ, rM, rR into the register stack segment via
%   `SAVE $g,0`, clobbers local/special registers, then restores the exact hardware
%   machine context via `UNSAVE 0,$g` and proves all local values & call chain survive!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.4.1'-4 [22] SAVE/UNSAVE: before=",0
M1      BYTE    ", after_unsave=",0
M2      BYTE    ", caller_ok=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
CtxPtr  OCTA    0

        LOC     #100
Main    SET     $0,1111         % caller local $0
        SET     $1,2222         % caller local $1
        SET     $3,777
        PUSHJ   $2,WorkSub      % returns 777 + 333 = 1110 after full SAVE/UNSAVE!

        % Verify caller locals $0=1111, $1=2222 are completely intact!
        SET     $3,0
        SET     $4,1111
        CMP     $255,$0,$4
        BNZ     $255,1F
        SET     $4,2222
        CMP     $255,$1,$4
        BNZ     $255,1F
        SET     $3,1

1H      LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $5,777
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

% WorkSub($0 = 777): saves full context via SAVE $255,0, clobbers locals, then UNSAVE restores!
WorkSub SET     $1,333          % local $1 = 333
        SAVE    $255,0          % push all locals + stacked frames + special regs; $255 = context ptr
        STO     $255,CtxPtr     % persist context ptr in memory
        % Clobber locals & rJ deliberately!
        SET     $0,9999
        SET     $1,8888
        PUT     rJ,0
        % Restore complete hardware context from CtxPtr!
        LDOU    $255,CtxPtr
        UNSAVE  0,$255          % restores $0=777, $1=333, rJ=caller return, and stacked caller frame!
        ADD     $0,$0,$1        % 777 + 333 = 1110!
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
