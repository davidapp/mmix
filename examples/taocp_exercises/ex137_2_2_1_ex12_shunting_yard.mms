% TAOCP Vol. 1, Section 2.2.1 Exercise 12 [24]
% Dijkstra's Shunting-Yard Algorithm (Infix -> RPN Postfix) + RPN Stack Evaluation:
%   Input infix string: "(3+4)*5-6/2+8*(9-7)"
%   1) Converts infix to postfix RPN string via operator stack with precedence & parentheses!
%      Expected RPN: "34+5*62/-897-*+"
%   2) Evaluates the generated RPN string on an operand stack:
%      (7)*5 - 3 + 8*(2) = 35 - 3 + 16 = 48!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 2.2.1-12 [24] Shunting-Yard: RPN='",0
M1      BYTE    "', eval=",0
NL      BYTE    10,0
Expr    BYTE    "(3+4)*5-6/2+8*(9-7)",0
        GREG    @
RpnBuf  LOC     @+64
OpStk   LOC     @+64
ValStk  LOC     @+128
        GREG    @
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $0,Expr
        LDA     $1,RpnBuf
        LDA     $2,OpStk
        SET     $3,0            % opSp
        SET     $4,0            % rpnLen

Scan    LDBU    $5,$0,0
        BZ      $5,FlushOps
        ADD     $0,$0,1

        % Digit '0'..'9' -> emit directly to RPN
        CMP     $255,$5,'0'
        BN      $255,NotDig
        CMP     $255,$5,'9'
        BP      $255,NotDig
        STB     $5,$1,$4
        ADD     $4,$4,1
        JMP     Scan

NotDig  CMP     $255,$5,'('
        BNZ     $255,NotLP
        STB     $5,$2,$3
        ADD     $3,$3,1
        JMP     Scan

NotLP   CMP     $255,$5,')'
        BNZ     $255,IsOp
        % Pop operators until '('
PopRP   BZ      $3,Scan
        SUB     $3,$3,1
        LDBU    $6,$2,$3
        CMP     $255,$6,'('
        BZ      $255,Scan
        STB     $6,$1,$4
        ADD     $4,$4,1
        JMP     PopRP

IsOp    % Precedence of $5: '+'/'-' -> 1, '*'/'/' -> 2
        SET     $7,1
        CMP     $255,$5,'*'
        BZ      $255,1F
        CMP     $255,$5,'/'
        BNZ     $255,2F
1H      SET     $7,2
2H      % While top of OpStk has prec >= $7 (and != '('), pop to RPN
PopOp   BZ      $3,PushOp
        SUB     $8,$3,1
        LDBU    $6,$2,$8
        CMP     $255,$6,'('
        BZ      $255,PushOp
        SET     $9,1
        CMP     $255,$6,'*'
        BZ      $255,3F
        CMP     $255,$6,'/'
        BNZ     $255,4F
3H      SET     $9,2
4H      CMP     $255,$9,$7
        BN      $255,PushOp
        SET     $3,$8
        STB     $6,$1,$4
        ADD     $4,$4,1
        JMP     PopOp
PushOp  STB     $5,$2,$3
        ADD     $3,$3,1
        JMP     Scan

FlushOps BZ     $3,RpnDone
        SUB     $3,$3,1
        LDBU    $6,$2,$3
        STB     $6,$1,$4
        ADD     $4,$4,1
        JMP     FlushOps

RpnDone SET     $6,0
        STB     $6,$1,$4

        % Evaluate RpnBuf on ValStk!
        LDA     $2,ValStk
        SET     $3,0            % valSp
        SET     $5,0            % idx
EvalLp  CMP     $255,$5,$4
        BNN     $255,EvalEnd
        LDBU    $6,$1,$5
        ADD     $5,$5,1
        CMP     $255,$6,'0'
        BN      $255,EvalOp
        CMP     $255,$6,'9'
        BP      $255,EvalOp
        SUB     $7,$6,'0'
        SL      $8,$3,3
        STO     $7,$2,$8
        ADD     $3,$3,1
        JMP     EvalLp

EvalOp  SUB     $3,$3,1
        SL      $8,$3,3
        LDO     $9,$2,$8        % rhs
        SUB     $3,$3,1
        SL      $8,$3,3
        LDO     $10,$2,$8       % lhs
        CMP     $255,$6,'+'
        BNZ     $255,1F
        ADD     $10,$10,$9
        JMP     PushV
1H      CMP     $255,$6,'-'
        BNZ     $255,2F
        SUB     $10,$10,$9
        JMP     PushV
2H      CMP     $255,$6,'*'
        BNZ     $255,3F
        MUL     $10,$10,$9
        JMP     PushV
3H      DIV     $10,$10,$9
PushV   SL      $8,$3,3
        STO     $10,$2,$8
        ADD     $3,$3,1
        JMP     EvalLp

EvalEnd LDO     $11,$2,0        % final result = 48

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDA     $255,RpnBuf
        TRAP    0,Fputs,StdOut
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $13,$11
        PUSHJ   $12,PrintUInt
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
