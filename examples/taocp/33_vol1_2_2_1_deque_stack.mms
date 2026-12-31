% TAOCP Vol. 1, Sections 2.2.1-2.2.2 - Sequential Stack & Circular Queue
% Demonstrates:
%   1) Circular Queue (ring buffer of capacity 6): enqueue/dequeue wrap-around
%   2) Sequential Stack: evaluates postfix RPN "(3 + 4) * (5 + 2) - 9" = 40

        LOC     Data_Segment
        GREG    @
QCAP    IS      6
QBuf    LOC     @+48            % 6 octas circular queue buffer
StkBuf  LOC     @+64            % 8 octas operand stack
% RPN program: positive = push value; -1=ADD, -2=SUB, -3=MUL, -9=END
RpnOps  OCTA    3,4,-1,5,2,-1,-3,9,-2,-9
        GREG    @
HdrQ    BYTE    "2.2.2 Circular Queue wrap-around: ",0
HdrS    BYTE    "2.2.1 Stack RPN (3+4)*(5+2)-9   = ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    % --- 1. Circular Queue wrap-around test (capacity 6) ---
        % Enqueue 10,20,30,40 -> Dequeue 2 (10,20) -> Enqueue 50,60,70 (wraps!) -> Drain all
        LDA     $0,QBuf         % base
        SET     $1,0            % front F = 0
        SET     $2,0            % rear  R = 0
        SET     $3,0            % count = 0

        % Enqueue 10, 20, 30, 40
        SET     $4,10
Enq1    SLU     $5,$2,3; STO $4,$0,$5
        ADDU    $2,$2,1; CMP $255,$2,QCAP; BN $255,1F; SET $2,0
1H      ADDU    $3,$3,1
        ADDU    $4,$4,10
        CMP     $255,$4,40
        BNP     $255,Enq1

        LDA     $255,HdrQ; TRAP 0,Fputs,StdOut
        % Dequeue first 2 items (10, 20)
        SET     $6,2
Deq1    SLU     $5,$1,3; LDO $8,$0,$5
        PUSHJ   $7,PrintInt
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
        ADDU    $1,$1,1; CMP $255,$1,QCAP; BN $255,1F; SET $1,0
1H      SUB     $3,$3,1
        SUB     $6,$6,1
        PBP     $6,Deq1

        % Enqueue 50, 60, 70 (causes rear R to wrap around past index 5 -> 0!)
        SET     $4,50
Enq2    SLU     $5,$2,3; STO $4,$0,$5
        ADDU    $2,$2,1; CMP $255,$2,QCAP; BN $255,1F; SET $2,0
1H      ADDU    $3,$3,1
        ADDU    $4,$4,10
        CMP     $255,$4,70
        BNP     $255,Enq2

        % Drain remaining 5 items (30 40 50 60 70)
Drain   BZ      $3,QDone
        SLU     $5,$1,3; LDO $8,$0,$5
        PUSHJ   $7,PrintInt
        ADDU    $1,$1,1; CMP $255,$1,QCAP; BN $255,1F; SET $1,0
1H      SUB     $3,$3,1
        BZ      $3,Drain
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
        JMP     Drain
QDone   LDA     $255,NL; TRAP 0,Fputs,StdOut

        % --- 2. Sequential Stack RPN Evaluator: (3 + 4) * (5 + 2) - 9 = 40 ---
        LDA     $0,RpnOps       % token cursor
        LDA     $1,StkBuf       % sp
RpnLp   LDO     $2,$0,0         % token
        ADDU    $0,$0,8
        ADDU    $5,$2,9
        BZ      $5,RpnDone
        BN      $2,RpnOp
        % Push immediate onto stack
        STO     $2,$1,0
        ADDU    $1,$1,8
        JMP     RpnLp
RpnOp   SUBU    $1,$1,16        % pop b ($4) and a ($3)
        LDO     $3,$1,0
        LDO     $4,$1,8
        ADDU    $5,$2,1
        BNZ     $5,1F
        ADD     $3,$3,$4        % a + b
        JMP     PushRes
1H      ADDU    $5,$2,2
        BNZ     $5,2F
        SUB     $3,$3,$4        % a - b
        JMP     PushRes
2H      MUL     $3,$3,$4        % a * b
PushRes STO     $3,$1,0
        ADDU    $1,$1,8
        JMP     RpnLp

RpnDone LDA     $255,HdrS; TRAP 0,Fputs,StdOut
        SUBU    $1,$1,8
        LDO     $8,$1,0
        PUSHJ   $7,PrintInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

PrintInt PUT    rD,0
        LDA     $1,NumBuf+30
        SET     $2,0; STBU $2,$1,1
        SET     $4,0
        PBNN    $0,1F
        SET     $4,1; NEG $0,0,$0
1H      DIVU    $0,$0,10
        GET     $3,rR; ADDU $3,$3,'0'
        STBU    $3,$1,0; SUBU $1,$1,1
        PBNZ    $0,1B
        BZ      $4,2F
        SET     $3,'-'; STBU $3,$1,0; SUBU $1,$1,1
2H      ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
