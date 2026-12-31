% TAOCP Vol. 1 Fasc. 1, Section 1.4.3' Exercise 4 [28]
% Recursive-Descent Arithmetic Expression Parser & Evaluator (PUSHJ/POP Grammar):
%   Grammar:
%     Expr   := Term ( ('+' | '-') Term )*
%     Term   := Factor ( ('*' | '/') Factor )*
%     Factor := '(' Expr ')' | Integer
%   Evaluates "(3+4*5)*(10-2)/4+7" -> 23 * 8 / 4 + 7 = 53,
%   and "((2+3)*(6-1)+5)/3"        -> (5*5 + 5)/3   = 10!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.4.3'-4 [28] Expr Parser: e1=",0
Mid     BYTE    ", e2=",0
Minus   BYTE    "-",0
NL      BYTE    10,0
NumBuf  LOC     @+32
Expr1   BYTE    "(3+4*5)*(10-2)/4+7",0
Expr2   BYTE    "((2+3)*(6-1)+5)/3",0
        LOC     (@+7)&-8
CurPtr  OCTA    0

        LOC     #100
Main    LDA     $0,Expr1
        STO     $0,CurPtr
        PUSHJ   $1,ParseExpr    % $1 = 53

        LDA     $0,Expr2
        STO     $0,CurPtr
        PUSHJ   $2,ParseExpr    % $2 = 10

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $4,$1
        PUSHJ   $3,PrintSInt
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        SET     $4,$2
        PUSHJ   $3,PrintSInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% ParseExpr() -> $0 = value
ParseExpr GET   $0,rJ
        PUSHJ   $1,ParseTerm    % $1 = lhs
1H      LDOU    $2,CurPtr
        LDBU    $3,$2,0         % peek char
        CMP     $255,$3,'+'
        BZ      $255,DoAdd
        CMP     $255,$3,'-'
        BZ      $255,DoSub
        PUT     rJ,$0
        SET     $0,$1
        POP     1,0
DoAdd   ADDU    $2,$2,1
        STO     $2,CurPtr
        PUSHJ   $4,ParseTerm
        ADD     $1,$1,$4
        JMP     1B
DoSub   ADDU    $2,$2,1
        STO     $2,CurPtr
        PUSHJ   $4,ParseTerm
        SUB     $1,$1,$4
        JMP     1B

% ParseTerm() -> $0 = value
ParseTerm GET   $0,rJ
        PUSHJ   $1,ParseFactor  % $1 = lhs
1H      LDOU    $2,CurPtr
        LDBU    $3,$2,0
        CMP     $255,$3,'*'
        BZ      $255,DoMul
        CMP     $255,$3,'/'
        BZ      $255,DoDiv
        PUT     rJ,$0
        SET     $0,$1
        POP     1,0
DoMul   ADDU    $2,$2,1
        STO     $2,CurPtr
        PUSHJ   $4,ParseFactor
        MUL     $1,$1,$4
        JMP     1B
DoDiv   ADDU    $2,$2,1
        STO     $2,CurPtr
        PUSHJ   $4,ParseFactor
        DIV     $1,$1,$4
        JMP     1B

% ParseFactor() -> $0 = value
ParseFactor GET $0,rJ
        LDOU    $1,CurPtr
        LDBU    $2,$1,0
        CMP     $255,$2,'('
        BNZ     $255,ParseInt
        ADDU    $1,$1,1         % consume '('
        STO     $1,CurPtr
        PUSHJ   $3,ParseExpr
        LDOU    $1,CurPtr
        ADDU    $1,$1,1         % consume ')'
        STO     $1,CurPtr
        PUT     rJ,$0
        SET     $0,$3
        POP     1,0
ParseInt SET    $3,0            % val = 0
1H      LDBU    $2,$1,0
        CMP     $255,$2,'0'
        BN      $255,2F
        CMP     $255,$2,'9'
        BP      $255,2F
        SUB     $2,$2,'0'
        MUL     $3,$3,10
        ADD     $3,$3,$2
        ADDU    $1,$1,1
        JMP     1B
2H      STO     $1,CurPtr
        PUT     rJ,$0
        SET     $0,$3
        POP     1,0

PrintSInt BNN   $0,1F
        NEG     $0,0,$0
        LDA     $255,Minus
        TRAP    0,Fputs,StdOut
1H      PUT     rD,0
        LDA     $1,NumBuf+30
        SET     $2,0
        STBU    $2,$1,1
2H      DIVU    $0,$0,10
        GET     $3,rR
        ADDU    $3,$3,'0'
        STBU    $3,$1,0
        SUBU    $1,$1,1
        PBNZ    $0,2B
        ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
