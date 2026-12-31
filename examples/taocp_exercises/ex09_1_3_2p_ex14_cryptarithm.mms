% TAOCP Vol. 1 Fasc. 1, Section 1.3.2' Exercise 14 / Vol. 4B [25]
% Cryptarithm / Alphametic Backtracking Solver: SEND + MORE = MONEY.
% Uses column-by-column carry propagation & bitmask digit pruning (D,E,Y,N,R,O,S,M):
%   Unique solution: 9567 + 1085 = 10652.

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.2'-14 [25] SEND+MORE=MONEY: ",0
Plus    BYTE    " + ",0
Eq      BYTE    " = ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    % Column-pruned search: M=1 (leading carry from 4-digit sum), S in {8,9}
        % Register plan:
        % $0=M(1), $1=S, $2=E, $3=N, $4=D, $5=O, $6=R, $7=Y
        % $8=usedMask, $9=c1, $10=c2, $11=c3
        SET     $0,1            % M = 1 (mandatory carry into 5th digit)
        SET     $1,8            % S starts at 8 (S + 1 + c3 >= 10)
LoopS   CMP     $255,$1,9
        BP      $255,Done
        % usedMask after M=1, S: bit 1 | (1<<S)
        SET     $8,2            % 1<<1
        SET     $12,1
        SLU     $12,$12,$1
        OR      $8,$8,$12       % mask after M, S

        SET     $5,0            % O = 0..9
LoopO   CMP     $255,$5,9
        BP      $255,NextS
        SET     $12,1
        SLU     $12,$12,$5
        AND     $255,$8,$12
        BNZ     $255,NextO
        % Check top columns: S + M + c3 == 10*M + O => c3 = 10 + O - S - 1 in {0,1}
        ADD     $11,$5,9
        SUB     $11,$11,$1      % c3 = 9 + O - S
        BN      $11,NextO
        CMP     $255,$11,1
        BP      $255,NextO
        OR      $13,$8,$12      % mask after M,S,O

        SET     $2,0            % E = 0..9
LoopE   CMP     $255,$2,9
        BP      $255,NextO
        SET     $12,1
        SLU     $12,$12,$2
        AND     $255,$13,$12
        BNZ     $255,NextE
        OR      $14,$13,$12     % mask after M,S,O,E

        SET     $3,0            % N = 0..9
LoopN   CMP     $255,$3,9
        BP      $255,NextE
        SET     $12,1
        SLU     $12,$12,$3
        AND     $255,$14,$12
        BNZ     $255,NextN
        % Hundreds column: E + O + c2 == 10*c3 + N => c2 = 10*c3 + N - E - O in {0,1}
        MUL     $10,$11,10
        ADD     $10,$10,$3
        SUB     $10,$10,$2
        SUB     $10,$10,$5
        BN      $10,NextN
        CMP     $255,$10,1
        BP      $255,NextN
        OR      $15,$14,$12     % mask after M,S,O,E,N

        SET     $6,0            % R = 0..9
LoopR   CMP     $255,$6,9
        BP      $255,NextN
        SET     $12,1
        SLU     $12,$12,$6
        AND     $255,$15,$12
        BNZ     $255,NextR
        % Tens column: N + R + c1 == 10*c2 + E => c1 = 10*c2 + E - N - R in {0,1}
        MUL     $9,$10,10
        ADD     $9,$9,$2
        SUB     $9,$9,$3
        SUB     $9,$9,$6
        BN      $9,NextR
        CMP     $255,$9,1
        BP      $255,NextR
        OR      $16,$15,$12     % mask after M,S,O,E,N,R

        SET     $4,0            % D = 0..9
LoopD   CMP     $255,$4,9
        BP      $255,NextR
        SET     $12,1
        SLU     $12,$12,$4
        AND     $255,$16,$12
        BNZ     $255,NextD
        % Units column: D + E == 10*c1 + Y => Y = D + E - 10*c1 in 0..9
        MUL     $17,$9,10
        ADD     $7,$4,$2
        SUB     $7,$7,$17       % Y
        BN      $7,NextD
        CMP     $255,$7,9
        BP      $255,NextD
        OR      $18,$16,$12     % mask with D
        SET     $12,1
        SLU     $12,$12,$7
        AND     $255,$18,$12
        BNZ     $255,NextD

        % Found unique solution! Compute SEND, MORE, MONEY
        SET     $22,1000
        MUL     $19,$1,$22
        MUL     $20,$2,100
        ADD     $19,$19,$20
        MUL     $20,$3,10
        ADD     $19,$19,$20
        ADD     $19,$19,$4      % SEND = 9567

        MUL     $20,$0,$22
        MUL     $21,$5,100
        ADD     $20,$20,$21
        MUL     $21,$6,10
        ADD     $20,$20,$21
        ADD     $20,$20,$2      % MORE = 1085

        ADD     $21,$19,$20     % MONEY = 10652

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $23,$19
        PUSHJ   $22,PrintUInt
        LDA     $255,Plus
        TRAP    0,Fputs,StdOut
        SET     $23,$20
        PUSHJ   $22,PrintUInt
        LDA     $255,Eq
        TRAP    0,Fputs,StdOut
        SET     $23,$21
        PUSHJ   $22,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        JMP     Done

NextD   ADD     $4,$4,1
        JMP     LoopD
NextR   ADD     $6,$6,1
        JMP     LoopR
NextN   ADD     $3,$3,1
        JMP     LoopN
NextE   ADD     $2,$2,1
        JMP     LoopE
NextO   ADD     $5,$5,1
        JMP     LoopO
NextS   ADD     $1,$1,1
        JMP     LoopS

Done    SET     $255,0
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
