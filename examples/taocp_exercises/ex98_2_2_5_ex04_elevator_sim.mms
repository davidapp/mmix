% TAOCP Vol. 1, Section 2.2.5 Exercise 4 [26]
% Discrete-Event Elevator Simulation (Mini-Model of Knuth's Famous Caltech Elevator!):
%   5-floor building (floors 0..4), elevator starts at floor 2 at time t=0.
%   4 passenger calls arrive at (tArr, fromFloor, toFloor):
%     P1: (t=0,  0 -> 4), P2: (t=5, 3 -> 1), P3: (t=12, 4 -> 0), P4: (t=20, 1 -> 3)
%   Travel time = 3 ticks/floor, door stop = 2 ticks.
%   Maintains discrete event clock & FIFO service queue; reports total ticks, floors traveled,
%   and exact passenger wait sum!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 2.2.5-4 [26] Elevator Sim (4 calls): finish_t=",0
M1      BYTE    ", floors=",0
M2      BYTE    ", total_wait=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% Passenger calls: { tArr(0), from(8), to(16) } = 24 bytes each
Calls   OCTA    0,0,4,  5,3,1,  12,4,0,  20,1,3
NCalls  IS      4

        LOC     #100
Main    LDA     $0,Calls
        SET     $1,2            % curFloor = 2
        SET     $2,0            % clock t = 0
        SET     $3,0            % totalFloors = 0
        SET     $4,0            % totalWait = 0
        SET     $5,0            % i = 0..3

Loop    MUL     $6,$5,24
        LDO     $7,$0,$6        % tArr
        ADD     $255,$6,8
        LDO     $8,$0,$255      % fromF
        ADD     $255,$6,16
        LDO     $9,$0,$255      % toF

        % If elevator is idle before passenger arrives, jump clock to tArr
        CMP     $255,$2,$7
        BNN     $255,1F
        SET     $2,$7
1H      % Travel from curFloor to fromF: dist1 = |fromF - curFloor|
        SUB     $10,$8,$1
        BNN     $10,2F
        NEG     $10,0,$10
2H      ADD     $3,$3,$10       % totalFloors += dist1
        MUL     $11,$10,3       % 3 ticks/floor
        ADD     $2,$2,$11       % arrive at pickup
        SUB     $12,$2,$7       % wait = pickupTime - tArr
        ADD     $4,$4,$12       % totalWait += wait
        ADD     $2,$2,2         % door open/close (+2 ticks)

        % Travel from fromF to toF: dist2 = |toF - fromF|
        SUB     $10,$9,$8
        BNN     $10,3F
        NEG     $10,0,$10
3H      ADD     $3,$3,$10
        MUL     $11,$10,3
        ADD     $2,$2,$11
        ADD     $2,$2,2         % exit door (+2 ticks)
        SET     $1,$9           % curFloor = toF

        ADD     $5,$5,1
        CMP     $255,$5,NCalls
        BN      $255,Loop

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $7,$2
        PUSHJ   $6,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $7,$3
        PUSHJ   $6,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $7,$4
        PUSHJ   $6,PrintUInt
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
