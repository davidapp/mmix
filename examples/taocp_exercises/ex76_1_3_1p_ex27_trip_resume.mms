% TAOCP Vol. 1 Fasc. 1, Section 1.3.1' Exercise 27 [25]
% User-Defined TRIP Interrupt Handler & RESUME (ropcode=0):
%   Installs a custom TRIP vector at address #00 (JMP TripHdlr), executes `TRIP 3,7,9`,
%   inspects rX (trapping instruction), rY ($7), rZ ($9), writes result into rZ or memory,
%   and returns seamlessly to the next instruction via RESUME 0!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.1'-27 [25] TRIP/RESUME: trip_count=",0
M1      BYTE    ", captured_sum=",0
M2      BYTE    ", resumed_val=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
TripCnt OCTA    0
CapSum  OCTA    0
SaveR0  OCTA    0

        % Install TRIP vector at address #00!
        LOC     #00
        JMP     TripHdlr

        LOC     #100
Main    SET     $7,30
        SET     $9,12
        TRIP    3,7,9           % jumps to #00 with rY=$7(30), rZ=$9(12), rW=Main+12!
        ADD     $1,$7,$9        % resumes cleanly right here! $1 = 42
        ADD     $1,$1,100       % $1 = 142

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $3,TripCnt
        PUSHJ   $2,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        LDO     $3,CapSum
        PUSHJ   $2,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $3,$1
        PUSHJ   $2,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% TRIP handler: rB saves $255 automatically; save/restore $0 via SaveR0!
TripHdlr STO    $0,SaveR0
        LDO     $0,TripCnt
        ADD     $0,$0,1
        STO     $0,TripCnt
        GET     $0,rY           % $0 = 30 (from $7)
        GET     $255,rZ         % $255 = 12 (from $9)
        ADD     $0,$0,$255      % 42
        STO     $0,CapSum
        LDO     $0,SaveR0       % restore caller's $0 untouched!
        RESUME  0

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
