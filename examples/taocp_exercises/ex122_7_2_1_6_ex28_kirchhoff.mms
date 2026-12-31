% TAOCP Vol. 4A, Section 7.2.1.6 Exercise 28 / Vol. 1 §2.3.4.4 [27]
% Kirchhoff's Matrix-Tree Theorem via Exact Bareiss Fraction-Free Integer Determinant!
%   Computes exact number of spanning trees tau(G) = det(Laplacian cofactor L_{0,0}):
%     1) Complete graph K_4 (3x3 cofactor [[3,-1,-1],[-1,3,-1],[-1,-1,3]]) -> tau(K_4) = 16 (= 4^2)
%     2) Wheel graph W_5 (hub + 4-cycle, 4x4 cofactor [[3,-1,0,-1],[-1,3,-1,0],[0,-1,3,-1],[-1,0,-1,3]])
%        -> tau(W_5) = 45!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.1.6-28 [27] Kirchhoff Matrix-Tree: tau(K_4)=",0
Mid     BYTE    ", tau(W_5)=",0
Minus   BYTE    "-",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% 3x3 cofactor of K_4 Laplacian
LapK4   OCTA    3,-1,-1
        OCTA    -1,3,-1
        OCTA    -1,-1,3
% 4x4 cofactor of Wheel W_5 Laplacian (delete hub vertex 0 -> remaining 4 cycle vertices each deg 3)
        GREG    @
LapW5   OCTA    3,-1,0,-1
        OCTA    -1,3,-1,0
        OCTA    0,-1,3,-1
        OCTA    -1,0,-1,3

        LOC     #100
Main    LDA     $1,LapK4
        SET     $2,3
        PUSHJ   $0,BareissDet   % $0 = 16

        LDA     $2,LapW5
        SET     $3,4
        PUSHJ   $1,BareissDet   % $1 = 45

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $3,$0
        PUSHJ   $2,PrintSInt
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        SET     $3,$1
        PUSHJ   $2,PrintSInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% BareissDet($0 = matPtr, $1 = n) -> $0 = exact integer determinant (fraction-free elimination!)
%   prevPivot = 1
%   for k = 0..n-2:
%     for i = k+1..n-1:
%       for j = k+1..n-1:
%         M[i,j] = (M[k,k]*M[i,j] - M[i,k]*M[k,j]) / prevPivot
%     prevPivot = M[k,k]
%   return M[n-1, n-1]
BareissDet SET  $2,1            % prevPivot = 1
        SET     $3,0            % k = 0..n-2
LoopK   SUB     $4,$1,1         % n - 1
        CMP     $255,$3,$4
        BNN     $255,BDone
        MUL     $5,$3,$1
        ADD     $5,$5,$3
        SL      $5,$5,3
        LDO     $6,$0,$5        % piv = M[k,k]

        ADD     $7,$3,1         % i = k+1..n-1
LoopI   CMP     $255,$7,$1
        BNN     $255,NextK
        MUL     $8,$7,$1
        ADD     $9,$8,$3
        SL      $9,$9,3
        LDO     $10,$0,$9       % mik = M[i,k]

        ADD     $11,$3,1        % j = k+1..n-1
LoopJ   CMP     $255,$11,$1
        BNN     $255,NextI
        ADD     $12,$8,$11
        SL      $12,$12,3
        LDO     $13,$0,$12      % mij = M[i,j]
        MUL     $14,$3,$1
        ADD     $14,$14,$11
        SL      $14,$14,3
        LDO     $15,$0,$14      % mkj = M[k,j]
        MUL     $16,$6,$13      % piv * mij
        MUL     $17,$10,$15     % mik * mkj
        SUB     $16,$16,$17
        DIV     $16,$16,$2      % exact division by prevPivot!
        STO     $16,$0,$12      % M[i,j] = new value
        ADD     $11,$11,1
        JMP     LoopJ
NextI   ADD     $7,$7,1
        JMP     LoopI
NextK   SET     $2,$6           % prevPivot = piv
        ADD     $3,$3,1
        JMP     LoopK

BDone   SUB     $4,$1,1
        MUL     $5,$4,$1
        ADD     $5,$5,$4
        SL      $5,$5,3
        LDO     $0,$0,$5        % M[n-1, n-1]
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
