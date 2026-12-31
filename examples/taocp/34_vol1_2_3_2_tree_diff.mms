% TAOCP Vol. 1, Section 2.3.2 - Program D (Symbolic Differentiation of Trees)
% Represents expression tree f(x) = 3*x*x + 5*x + 7 as binary tree nodes
% {OP, VAL, LEFT, RIGHT} (32 bytes each):
%   OP: 0=CONST, 1=VAR(x), 2=ADD, 3=MUL
% Symbolically constructs derivative tree f'(x) via Knuth's rules:
%   D(c)=0, D(x)=1, D(u+v)=Du+Dv, D(u*v)=u*Dv + v*Du
% Evaluates both trees at x=4: f(4) = 75, f'(4) = 29 (and at x=10: f=357, f'=65).

OP      IS      0
VAL     IS      8
LEFT    IS      16
RIGHT   IS      24

        LOC     Data_Segment
        GREG    @
% Expression tree for f(x) = ((3 * (x * x)) + (5 * x)) + 7
NConst3 OCTA    0,3,0,0
NVarX1  OCTA    1,0,0,0
NVarX2  OCTA    1,0,0,0
NXSq    OCTA    3,0,NVarX1,NVarX2       % x * x
N3XSq   OCTA    3,0,NConst3,NXSq        % 3 * (x * x)
NConst5 OCTA    0,5,0,0
NVarX3  OCTA    1,0,0,0
N5X     OCTA    3,0,NConst5,NVarX3      % 5 * x
NLeft   OCTA    2,0,N3XSq,N5X           % 3*x*x + 5*x
        GREG    @
NConst7 OCTA    0,7,0,0
RootF   OCTA    2,0,NLeft,NConst7       % (3*x*x + 5*x) + 7
Avail   OCTA    Pool
S1      BYTE    "2.3.2D f(x)=3x^2+5x+7: f(4)=",0
S2      BYTE    ", f'(4)=",0
S3      BYTE    "; f(10)=",0
S4      BYTE    ", f'(10)=",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        GREG    @
Pool    LOC     @+1024          % pool for symbolically constructed derivative tree

        LOC     #100
Main    % Build symbolic derivative tree RootDF = Diff(RootF)
        LDA     $1,RootF
        PUSHJ   $0,Diff         % $0 <- RootDF

        LDA     $255,S1; TRAP 0,Fputs,StdOut
        LDA     $2,RootF; SET $3,4; PUSHJ $1,Eval
        SET     $3,$1; PUSHJ $2,PrintInt

        LDA     $255,S2; TRAP 0,Fputs,StdOut
        SET     $2,$0; SET $3,4; PUSHJ $1,Eval
        SET     $3,$1; PUSHJ $2,PrintInt

        LDA     $255,S3; TRAP 0,Fputs,StdOut
        LDA     $2,RootF; SET $3,10; PUSHJ $1,Eval
        SET     $3,$1; PUSHJ $2,PrintInt

        LDA     $255,S4; TRAP 0,Fputs,StdOut
        SET     $2,$0; SET $3,10; PUSHJ $1,Eval
        SET     $3,$1; PUSHJ $2,PrintInt

        LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% AllocNode($0=op, $1=val, $2=left, $3=right) -> nodePtr in $0
AllocNode LDO   $4,Avail
        ADDU    $5,$4,32; STO $5,Avail
        STO     $0,$4,OP
        STO     $1,$4,VAL
        STO     $2,$4,LEFT
        STO     $3,$4,RIGHT
        SET     $0,$4
        POP     1,0

% --- TAOCP Algorithm 2.3.2D: Diff($0 = exprNode) -> returns derivative tree in $0 ---
Diff    GET     $1,rJ
        LDO     $2,$0,OP
        BZ      $2,DConst       % OP == 0 -> D(c) = 0
        CMP     $255,$2,1
        BZ      $255,DVar       % OP == 1 -> D(x) = 1
        CMP     $255,$2,2
        BZ      $255,DAdd       % OP == 2 -> D(u+v) = Du + Dv
        % OP == 3 -> D(u*v) = (u * Dv) + (v * Du)
        LDO     $3,$0,LEFT      % u
        LDO     $4,$0,RIGHT     % v
        SET     $6,$3; PUSHJ $5,Diff   % $5 = Du
        SET     $7,$4; PUSHJ $6,Diff   % $6 = Dv
        % term1 = MUL(u, Dv)
        SET     $8,3; SET $9,0; SET $10,$3; SET $11,$6
        PUSHJ   $7,AllocNode    % $7 = u * Dv
        % term2 = MUL(v, Du)
        SET     $9,3; SET $10,0; SET $11,$4; SET $12,$5
        PUSHJ   $8,AllocNode    % $8 = v * Du
        % res = ADD(term1, term2)
        SET     $10,2; SET $11,0; SET $12,$7; SET $13,$8
        PUSHJ   $9,AllocNode
        SET     $0,$9
        PUT     rJ,$1
        POP     1,0

DAdd    LDO     $3,$0,LEFT
        LDO     $4,$0,RIGHT
        SET     $6,$3; PUSHJ $5,Diff   % $5 = Du
        SET     $7,$4; PUSHJ $6,Diff   % $6 = Dv
        SET     $8,2; SET $9,0; SET $10,$5; SET $11,$6
        PUSHJ   $7,AllocNode
        SET     $0,$7
        PUT     rJ,$1
        POP     1,0

DConst  SET     $4,0; SET $5,0; SET $6,0; SET $7,0
        PUSHJ   $3,AllocNode
        SET     $0,$3
        PUT     rJ,$1
        POP     1,0

DVar    SET     $4,0; SET $5,1; SET $6,0; SET $7,0
        PUSHJ   $3,AllocNode
        SET     $0,$3
        PUT     rJ,$1
        POP     1,0

% Eval($0 = exprNode, $1 = x) -> returns integer value in $0
Eval    GET     $2,rJ
        LDO     $3,$0,OP
        BZ      $3,EConst
        CMP     $255,$3,1
        BZ      $255,EVar
        LDO     $5,$0,LEFT; SET $6,$1; PUSHJ $4,Eval   % $4 = Eval(left)
        LDO     $6,$0,RIGHT; SET $7,$1; PUSHJ $5,Eval  % $5 = Eval(right)
        CMP     $255,$3,2
        BNZ     $255,EMul
        ADD     $0,$4,$5
        PUT     rJ,$2
        POP     1,0
EMul    MUL     $0,$4,$5
        PUT     rJ,$2
        POP     1,0
EConst  LDO     $0,$0,VAL
        PUT     rJ,$2
        POP     1,0
EVar    SET     $0,$1
        PUT     rJ,$2
        POP     1,0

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
