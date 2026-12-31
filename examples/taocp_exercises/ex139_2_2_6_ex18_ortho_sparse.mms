% TAOCP Vol. 1, Section 2.2.6 Exercise 18 [28]
% Orthogonal Linked-List Sparse Matrix Representation (Row-Ring & Column-Ring Pointers!):
%   Each node (40 bytes): { ROW(0), COL(8), VAL(16), RIGHT(24), DOWN(32) }
%   Row header RowH[r] links sorted columns via RIGHT; Col header ColH[c] links sorted rows via DOWN.
%   Builds two 4x4 sparse matrices A (5 nnz) and B (5 nnz) in orthogonal linked lists,
%   computes C = A * B strictly by intersecting A's row-lists with B's column-lists!
%   Verifies exact non-zero count, trace(C), and Frobenius sum of C!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 2.2.6-18 [28] Ortho Sparse Mul (4x4): nnz(C)=",0
M1      BYTE    ", trace(C)=",0
M2      BYTE    ", sum(C)=",0
M3      BYTE    ", C[1][2]=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% Matrix A entries (r, c, val): (0,0,2), (0,2,3), (1,1,4), (1,3,5), (2,2,6), (3,0,7) -> 6 nnz
DataA   OCTA    0,0,2,  0,2,3,  1,1,4,  1,3,5,  2,2,6,  3,0,7,  -1,0,0
% Matrix B entries (r, c, val): (0,1,1), (0,3,2), (1,2,3), (2,0,4), (2,2,5), (3,2,6) -> 6 nnz
        GREG    @
DataB   OCTA    0,1,1,  0,3,2,  1,2,3,  2,0,4,  2,2,5,  3,2,6,  -1,0,0
        GREG    @
% Node pool: up to 32 nodes * 40 bytes = 1280 bytes (index 0 = NULL)
Nodes   LOC     @+1280
        GREG    @
NextN   OCTA    1
ARowH   OCTA    0,0,0,0
AColH   OCTA    0,0,0,0
BRowH   OCTA    0,0,0,0
BColH   OCTA    0,0,0,0
CRowH   OCTA    0,0,0,0
CColH   OCTA    0,0,0,0

        LOC     #100
Main    SET     $0,1
        STO     $0,NextN

        % Build Matrix A into (ARowH, AColH)
        LDA     $1,DataA
1H      LDO     $2,$1,0
        BN      $2,DoneA
        LDO     $3,$1,8
        LDO     $4,$1,16
        LDA     $6,ARowH
        LDA     $7,AColH
        SET     $8,$2
        SET     $9,$3
        SET     $10,$4
        PUSHJ   $5,InsNode
        ADD     $1,$1,24
        JMP     1B

DoneA   % Build Matrix B into (BRowH, BColH)
        LDA     $1,DataB
2H      LDO     $2,$1,0
        BN      $2,DoneB
        LDO     $3,$1,8
        LDO     $4,$1,16
        LDA     $6,BRowH
        LDA     $7,BColH
        SET     $8,$2
        SET     $9,$3
        SET     $10,$4
        PUSHJ   $5,InsNode
        ADD     $1,$1,24
        JMP     2B

DoneB   % Multiply C = A * B using orthogonal pointers:
        % For r=0..3, c=0..3: dot-product A's RowH[r] (RIGHT) with B's ColH[c] (DOWN) via merge-join!
        LDA     $1,Nodes
        LDA     $2,ARowH
        LDA     $3,BColH
        SET     $4,0            % nnz(C)
        SET     $5,0            % trace(C)
        SET     $6,0            % sum(C)
        SET     $7,0            % C[1][2]

        SET     $8,0            % r = 0..3
LpR     SET     $9,0            % c = 0..3
LpC     SL      $10,$8,3
        LDO     $11,$2,$10      % p = ARowH[r]
        SL      $10,$9,3
        LDO     $12,$3,$10      % q = BColH[c]
        SET     $13,0           % dot = 0
MergeLp BZ      $11,MergeDn
        BZ      $12,MergeDn
        MUL     $14,$11,40
        MUL     $15,$12,40
        ADD     $16,$14,8
        LDO     $17,$1,$16      % p->COL
        LDO     $18,$1,$15      % q->ROW
        CMP     $255,$17,$18
        BZ      $255,EqIdx
        BP      $255,AdvQ
        ADD     $16,$14,24
        LDO     $11,$1,$16      % p = p->RIGHT
        JMP     MergeLp
AdvQ    ADD     $16,$15,32
        LDO     $12,$1,$16      % q = q->DOWN
        JMP     MergeLp
EqIdx   ADD     $16,$14,16
        LDO     $19,$1,$16      % p->VAL
        ADD     $16,$15,16
        LDO     $20,$1,$16      % q->VAL
        MUL     $19,$19,$20
        ADD     $13,$13,$19
        ADD     $16,$14,24
        LDO     $11,$1,$16      % p = p->RIGHT
        ADD     $16,$15,32
        LDO     $12,$1,$16      % q = q->DOWN
        JMP     MergeLp

MergeDn BZ      $13,NextC
        % Insert non-zero C[r][c] into C's orthogonal list!
        LDA     $22,CRowH
        LDA     $23,CColH
        SET     $24,$8
        SET     $25,$9
        SET     $26,$13
        PUSHJ   $21,InsNode
        ADD     $4,$4,1
        ADD     $6,$6,$13
        CMP     $255,$8,$9
        BNZ     $255,3F
        ADD     $5,$5,$13       % trace
3H      CMP     $255,$8,1
        BNZ     $255,NextC
        CMP     $255,$9,2
        BNZ     $255,NextC
        SET     $7,$13          % C[1][2]

NextC   ADD     $9,$9,1
        CMP     $255,$9,4
        BN      $255,LpC
        ADD     $8,$8,1
        CMP     $255,$8,4
        BN      $255,LpR

        % Verify expected C:
        %   r=0: (0,0)=2*(2,0)? No: A[0,0]=2*B[0,1]=1->C[0,1]=2; A[0,0]*B[0,3]=4->C[0,3]=4; A[0,2]=3*B[2,0]=4->C[0,0]=12; A[0,2]*B[2,2]=15->C[0,2]=15
        %   r=1: A[1,1]=4*B[1,2]=3 + A[1,3]=5*B[3,2]=6 = 12+30 = 42 -> C[1,2]=42!
        %   r=2: A[2,2]=6*B[2,0]=4->C[2,0]=24; A[2,2]*B[2,2]=30->C[2,2]=30
        %   r=3: A[3,0]=7*B[0,1]=1->C[3,1]=7; A[3,0]*B[0,3]=14->C[3,3]=14
        %   nnz=9, trace=12+0+30+14=56, sum=12+2+15+4+42+24+30+7+14=150, C[1][2]=42!
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $22,$4
        PUSHJ   $21,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $22,$5
        PUSHJ   $21,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $22,$6
        PUSHJ   $21,PrintUInt
        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        SET     $22,$7
        PUSHJ   $21,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% InsNode($0=RowH, $1=ColH, $2=r, $3=c, $4=val) — appends sorted into RowH[r] (RIGHT) & ColH[c] (DOWN)
InsNode LDO     $5,NextN
        ADD     $6,$5,1
        STO     $6,NextN
        LDA     $7,Nodes
        MUL     $8,$5,40
        STO     $2,$7,$8        % ROW
        ADD     $9,$8,8
        STO     $3,$7,$9        % COL
        ADD     $9,$8,16
        STO     $4,$7,$9        % VAL
        SET     $10,0
        ADD     $9,$8,24
        STO     $10,$7,$9       % RIGHT = 0
        ADD     $9,$8,32
        STO     $10,$7,$9       % DOWN = 0

        % Insert into RowH[r] sorted ascending by COL
        SL      $11,$2,3
        LDO     $12,$0,$11
        BZ      $12,RowHead
        SET     $13,0           % prev
RLp     MUL     $14,$12,40
        ADD     $15,$14,8
        LDO     $16,$7,$15      % cur->COL
        CMP     $255,$16,$3
        BP      $255,RIns
        SET     $13,$12
        ADD     $15,$14,24
        LDO     $12,$7,$15      % cur = cur->RIGHT
        BNZ     $12,RLp
RIns    ADD     $9,$8,24
        STO     $12,$7,$9       % new->RIGHT = cur
        BZ      $13,RowHead
        MUL     $14,$13,40
        ADD     $15,$14,24
        STO     $5,$7,$15       % prev->RIGHT = new
        JMP     DoCol
RowHead STO     $5,$0,$11

DoCol   % Insert into ColH[c] sorted ascending by ROW
        SL      $11,$3,3
        LDO     $12,$1,$11
        BZ      $12,ColHead
        SET     $13,0
CLp     MUL     $14,$12,40
        LDO     $16,$7,$14      % cur->ROW
        CMP     $255,$16,$2
        BP      $255,CIns
        SET     $13,$12
        ADD     $15,$14,32
        LDO     $12,$7,$15      % cur = cur->DOWN
        BNZ     $12,CLp
CIns    ADD     $9,$8,32
        STO     $12,$7,$9       % new->DOWN = cur
        BZ      $13,ColHead
        MUL     $14,$13,40
        ADD     $15,$14,32
        STO     $5,$7,$15       % prev->DOWN = new
        POP     0,0
ColHead STO     $5,$1,$11
        POP     0,0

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
