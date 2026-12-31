% TAOCP Vol. 4A, Section 7.1.2 / 7.1.1 Exercise 15 [25]
% Algebraic Normal Form (Zhegalkin Polynomial) via Fast Mobius Transform over GF(2)!
%   Truth table of 4-variable majority-3+ function f(x0,x1,x2,x3) = [x0+x1+x2+x3 >= 3]
%   (true for popcount >= 3: indices 7, 11, 13, 14, 15 -> 16-bit mask #E880).
%   Applies 4-stage butterfly Mobius transform in GF(2): a[m | 2^k] ^= a[m]!
%   Exact ANF = x0*x1*x2 ^ x0*x1*x3 ^ x0*x2*x3 ^ x1*x2*x3 ^ x0*x1*x2*x3 (5 terms, deg = 4!)
%   and applying Mobius transform a SECOND time (involution!) recovers exact truth table #E880!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.1.2-15 [25] ANF Mobius (maj3/4): terms=",0
M1      BYTE    ", alg_deg=",0
M2      BYTE    ", inv_ok=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
TTOrig  OCTA    0,0,0,0, 0,0,0,1, 0,0,0,1, 0,1,1,1
        GREG    @
ANF     OCTA    0,0,0,0, 0,0,0,1, 0,0,0,1, 0,1,1,1

        LOC     #100
Main    % 1) Forward Fast Mobius Transform on ANF[0..15]
        LDA     $1,ANF
        PUSHJ   $0,Mobius16

        % Count nonzero monomials & maximum algebraic degree popcount(mask)
        LDA     $0,ANF
        SET     $1,0            % terms
        SET     $2,0            % maxDeg
        SET     $3,0            % mask = 0..15
1H      SL      $4,$3,3
        LDO     $5,$0,$4
        BZ      $5,2F
        ADD     $1,$1,1
        SADD    $6,$3,0         % degree of monomial
        CMP     $255,$6,$2
        BNP     $255,2F
        SET     $2,$6
2H      ADD     $3,$3,1
        CMP     $255,$3,16
        BN      $255,1B

        % 2) Apply Mobius transform a second time -> must equal TTOrig!
        LDA     $4,ANF
        PUSHJ   $3,Mobius16
        LDA     $3,TTOrig
        SET     $4,1            % inv_ok = 1
        SET     $5,0
3H      SL      $6,$5,3
        LDO     $7,$0,$6
        LDO     $8,$3,$6
        CMP     $255,$7,$8
        BZ      $255,4F
        SET     $4,0
4H      ADD     $5,$5,1
        CMP     $255,$5,16
        BN      $255,3B

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $6,$1
        PUSHJ   $5,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $6,$2
        PUSHJ   $5,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $6,$4
        PUSHJ   $5,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% Mobius16($0 = ptr to 16 octas): in-place GF(2) Fast Mobius Transform
Mobius16 SET    $1,1            % bit = 1, 2, 4, 8
1H      CMP     $255,$1,16
        BNN     $255,MDone
        SET     $2,0            % m = 0..15
2H      AND     $255,$2,$1
        BNZ     $255,3F         % only update when bit is 0 in m
        OR      $3,$2,$1        % m | bit
        SL      $4,$2,3
        LDO     $5,$0,$4
        SL      $6,$3,3
        LDO     $7,$0,$6
        XOR     $7,$7,$5
        STO     $7,$0,$6
3H      ADD     $2,$2,1
        CMP     $255,$2,16
        BN      $255,2B
        SL      $1,$1,1
        JMP     1B
MDone   POP     0,0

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
