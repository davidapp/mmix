% TAOCP Vol. 4B, Section 7.2.2.2 Exercise 38 [28]
% Tseitin Parity Formulas & Polynomial-Time GF(2) Gaussian Elimination XOR-SAT Solver!
%   In SAT theory, Tseitin parity formulas on graphs are exponential for pure resolution/CDCL,
%   yet solved in O(n^3 / w) word-parallel time via GF(2) Gaussian Elimination (bit-packed XOR rows!)!
%   Instance 1 (6 variables x0..x5, 6 parity clauses, unique solution x = 101101 = #2D):
%     Gauss-Jordan over GF(2) reduces augmented 7-bit matrix [A | b] to RREF, extracts exact model,
%     and independently audits ALL 6/6 XOR parity equations!
%   Instance 2 (Tseitin odd-charge contradiction on K_4: sum of 4 vertex charges = 1 mod 2, while
%     every edge variable appears twice -> sum of LHS = 0 != 1): detects [0...0 | 1] -> proves UNSAT!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2.2-38 [28] GF(2) XOR-SAT (Tseitin): S1_sat=",0
M1      BYTE    " (x=#",0
M2      BYTE    ", eqs=",0
M3      BYTE    "/6) | Tseitin_K4_unsat=",0
NL      BYTE    10,0
HexDig  BYTE    "0123456789ABCDEF"
HexBuf  LOC     @+16
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NV      IS      6
% Augmented 7-bit rows: bits 0..5 = variables x0..x5, bit 6 (#40) = RHS parity!
% S1: planted x = #2D (x0=1, x1=0, x2=1, x3=1, x4=0, x5=1 -> bit0..5 = 1,0,1,1,0,1!)
%   R0: x0 ^ x1 ^ x2      = 1^0^1 = 0 -> #07 | 0   = #07
%   R1: x1 ^ x2 ^ x3      = 0^1^1 = 0 -> #0E | 0   = #0E
%   R2: x2 ^ x3 ^ x4      = 1^1^0 = 0 -> #1C | 0   = #1C
%   R3: x3 ^ x4 ^ x5      = 1^0^1 = 0 -> #38 | 0   = #38
%   R4: x0 ^ x3 ^ x5      = 1^1^1 = 1 -> #29 | #40 = #69
%   R5: x0 ^ x1 ^ x4 ^ x5 = 1^0^0^1=0 -> #33 | 0   = #33
Sys1    OCTA    #07, #0E, #1C, #38, #69, #33
% S2: Tseitin odd-charge formula on K_4 (6 edges e0..e5 = vars 0..5; 4 vertices with charges 1,0,0,0 -> sum=1!):
%   v0 incident edges {e0,e1,e2} = #07, charge 1 -> #47
%   v1 incident edges {e0,e3,e4} = #19, charge 0 -> #19
%   v2 incident edges {e1,e3,e5} = #2A, charge 0 -> #2A
%   v3 incident edges {e2,e4,e5} = #34, charge 0 -> #34
Sys2    OCTA    #47, #19, #2A, #34
        GREG    @
Mat     LOC     @+64            % working matrix (up to 6 rows)
SolX    OCTA    0

        LOC     #100
Main    % 1) Solve S1 (6 rows, 6 vars -> SAT, x = #2D!)
        LDA     $1,Sys1
        SET     $2,6
        PUSHJ   $0,SolveXor     % $0 = 1 (SAT), SolX = #2D!
        LDO     $1,SolX

        % Independently audit all 6 parity equations of Sys1!
        LDA     $2,Sys1
        SET     $3,0            % eqOk
        SET     $4,0
1H      SL      $5,$4,3
        LDO     $6,$2,$5        % aug row
        AND     $7,$6,#3F       % lhs mask
        SRU     $8,$6,6         % rhs bit
        AND     $7,$7,$1        % active true vars
        SADD    $7,$7,0         % popcount
        AND     $7,$7,1         % parity
        CMP     $255,$7,$8
        BNZ     $255,2F
        ADD     $3,$3,1
2H      ADD     $4,$4,1
        CMP     $255,$4,6
        BN      $255,1B

        % 2) Solve S2 (Tseitin K_4 odd-charge -> UNSAT = 0!)
        LDA     $5,Sys2
        SET     $6,4
        PUSHJ   $4,SolveXor     % $4 = 0 (UNSAT!)

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $6,$0
        PUSHJ   $5,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $6,$1
        PUSHJ   $5,PrintHex2
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $6,$3
        PUSHJ   $5,PrintUInt
        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        SET     $6,$4
        PUSHJ   $5,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% SolveXor($0 = rowsPtr, $1 = nRows) -> $0 = 1 if SAT (sets SolX), 0 if UNSAT!
% Full GF(2) Gauss-Jordan elimination using word-level XOR!
SolveXor LDA    $2,Mat
        SET     $3,0
1H      SL      $4,$3,3
        LDO     $5,$0,$4
        STO     $5,$2,$4
        ADD     $3,$3,1
        CMP     $255,$3,$1
        BN      $255,1B

        SET     $3,0            % pivot row r = 0
        SET     $4,0            % col c = 0..5
ColLp   CMP     $255,$4,NV
        BNN     $255,ChkCons
        CMP     $255,$3,$1
        BNN     $255,ChkCons

        % Find row p >= r with bit c set!
        SET     $5,$3
FindP   CMP     $255,$5,$1
        BNN     $255,NextC
        SL      $6,$5,3
        LDO     $7,$2,$6
        SRU     $8,$7,$4
        AND     $8,$8,1
        BNZ     $8,GotP
        ADD     $5,$5,1
        JMP     FindP

GotP    % Swap Mat[r] <-> Mat[p]
        SL      $9,$3,3
        LDO     $10,$2,$9
        STO     $7,$2,$9        % Mat[r] = pivotRow ($7)
        STO     $10,$2,$6       % Mat[p] = old Mat[r]

        % Eliminate bit c from EVERY other row i != r (full Gauss-Jordan RREF!)
        SET     $11,0
ElimLp  CMP     $255,$11,$1
        BNN     $255,AdvR
        CMP     $255,$11,$3
        BZ      $255,NxtEl
        SL      $12,$11,3
        LDO     $13,$2,$12
        SRU     $14,$13,$4
        AND     $14,$14,1
        BZ      $14,NxtEl
        XOR     $13,$13,$7      % word-parallel GF(2) row elimination in 1 instruction!
        STO     $13,$2,$12
NxtEl   ADD     $11,$11,1
        JMP     ElimLp

AdvR    ADD     $3,$3,1
NextC   ADD     $4,$4,1
        JMP     ColLp

ChkCons % Check every row: if LHS == 0 and RHS == 1 (row == #40) -> INCONSISTENT (UNSAT)!
        SET     $5,0            % solMask = 0
        SET     $6,0            % i = 0..nRows-1
2H      CMP     $255,$6,$1
        BNN     $255,RetSat
        SL      $7,$6,3
        LDO     $8,$2,$7
        AND     $9,$8,#3F       % lhs
        SRU     $10,$8,6        % rhs
        BNZ     $9,Extract
        BZ      $10,3F          % 0 == 0 ok
        SET     $0,0            % 0 == 1 -> UNSAT!
        POP     1,0
Extract % Extract pivot variable (lowest set bit of lhs) = rhs!
        BZ      $10,3F
        SET     $11,0
4H      SRU     $12,$9,$11
        AND     $12,$12,1
        BNZ     $12,5F
        ADD     $11,$11,1
        JMP     4B
5H      SET     $12,1
        SLU     $12,$12,$11
        OR      $5,$5,$12
3H      ADD     $6,$6,1
        JMP     2B

RetSat  STO     $5,SolX
        SET     $0,1
        POP     1,0

PrintHex2 LDA   $1,HexDig
        LDA     $2,HexBuf
        SRU     $3,$0,4
        AND     $3,$3,15
        LDBU    $4,$1,$3
        STB     $4,$2,0
        AND     $3,$0,15
        LDBU    $4,$1,$3
        STB     $4,$2,1
        SET     $4,0
        STB     $4,$2,2
        SET     $255,$2
        TRAP    0,Fputs,StdOut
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
