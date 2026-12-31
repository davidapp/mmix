% TAOCP Vol. 2, Section 4.5.3 Exercise 22 [M26]
% Fundamental Solution to Pell's Equation x^2 - D*y^2 = 1 via Periodic Continued Fractions (Lagrange)!
%   Expands sqrt(D) = [a_0; a_1, a_2, ...] with exact integer recurrence:
%     m_{k+1} = d_k * a_k - m_k
%     d_{k+1} = (D - m_{k+1}^2) / d_k
%     a_{k+1} = floor((a_0 + m_{k+1}) / d_{k+1})
%   Tracks convergents p_k/q_k until p_k^2 - D*q_k^2 == 1 (128-bit MULU check for D=61!):
%     - D = 13: (649, 180)                  (period = 5, odd -> 10th convergent!)
%     - D = 61: (1766319049, 226153980)     (Fermat's famous 1657 challenge to Wallis & Brouncker!)

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 4.5.3-22 [M26] Pell x^2-Dy^2=1: D=13 -> (",0
Com     BYTE    ",",0
M1      BYTE    ") | D=61 -> (",0
M2      BYTE    ") verify=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8

        LOC     #100
Main    % 1) D = 13 -> (649, 180)
        SET     $1,13
        PUSHJ   $0,SolvePell    % $0 = x, $1 = y
        SET     $2,$0
        SET     $3,$1

        % 2) D = 61 -> (1766319049, 226153980) (Fermat's 1657 challenge!)
        SET     $5,61
        PUSHJ   $4,SolvePell    % $4 = x61, $5 = y61

        % Verify x61^2 - 61*y61^2 == 1 using 128-bit MULU (rH:lo)!
        MULU    $6,$4,$4        % lo(x^2)
        GET     $7,rH           % hi(x^2)
        MULU    $8,$5,$5        % lo(y^2)
        GET     $9,rH           % hi(y^2)
        % Multiply 128-bit (rH=$9 : lo=$8) by 61:
        MULU    $10,$8,61       % lo(61*y^2)
        GET     $11,rH          % carry to hi
        MULU    $12,$9,61
        ADDU    $11,$11,$12     % hi(61*y^2)
        % Subtract 128-bit: (hi=$7, lo=$6) - (hi=$11, lo=$10) == (0, 1)?
        SUBU    $13,$6,$10      % diffLo
        CMPU    $14,$6,$10
        ZSN     $14,$14,1       % borrow = 1 if $6 < $10
        SUBU    $15,$7,$11
        SUBU    $15,$15,$14     % diffHi
        SET     $16,0
        BNZ     $15,1F
        CMP     $255,$13,1
        ZSZ     $16,$255,1      % verify = 1 iff diff == (0, 1)!

1H      LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $18,$2
        PUSHJ   $17,PrintUInt
        LDA     $255,Com
        TRAP    0,Fputs,StdOut
        SET     $18,$3
        PUSHJ   $17,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $18,$4
        PUSHJ   $17,PrintUInt
        LDA     $255,Com
        TRAP    0,Fputs,StdOut
        SET     $18,$5
        PUSHJ   $17,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $18,$16
        PUSHJ   $17,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% SolvePell($0 = D) -> POP 2,0: $1 = x (hole), $0 = y (hole+1)
SolvePell % Find a0 = floor(sqrt(D))
        SET     $1,1
1H      ADD     $2,$1,1
        MUL     $3,$2,$2
        CMP     $255,$3,$0
        BP      $255,2F
        SET     $1,$2
        JMP     1B
2H      % a0 = $1; init CF state: m=0, d=1, a=a0; convergents pPrev=1, pCur=a0, qPrev=0, qCur=1
        SET     $2,0            % m
        SET     $3,1            % d
        SET     $4,$1           % a
        SET     $5,1            % pPrev
        SET     $6,$1           % pCur
        SET     $7,0            % qPrev
        SET     $8,1            % qCur

PellLp  % Check 128-bit pCur^2 - D*qCur^2 == 1!
        MULU    $9,$6,$6
        GET     $10,rH
        MULU    $11,$8,$8
        GET     $12,rH
        MULU    $13,$11,$0
        GET     $14,rH
        MULU    $15,$12,$0
        ADDU    $14,$14,$15
        SUBU    $16,$9,$13
        CMPU    $17,$9,$13
        ZSN     $17,$17,1
        SUBU    $18,$10,$14
        SUBU    $18,$18,$17
        BNZ     $18,StepCF
        CMP     $255,$16,1
        BZ      $255,PellDone

StepCF  % m = d*a - m; d = (D - m*m)/d; a = (a0 + m)/d
        MUL     $19,$3,$4
        SUB     $2,$19,$2       % new m
        MUL     $19,$2,$2
        SUB     $19,$0,$19
        DIV     $3,$19,$3       % new d
        ADD     $19,$1,$2
        DIV     $4,$19,$3       % new a

        % pNext = a*pCur + pPrev; qNext = a*qCur + qPrev
        MUL     $19,$4,$6
        ADD     $19,$19,$5
        SET     $5,$6
        SET     $6,$19
        MUL     $19,$4,$8
        ADD     $19,$19,$7
        SET     $7,$8
        SET     $8,$19
        JMP     PellLp

PellDone SET    $1,$6           % x -> hole
        SET     $0,$8           % y -> hole+1
        POP     2,0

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
