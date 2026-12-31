% TAOCP Vol. 2, Section 4.3.1 Exercise 16 [21]
% Multi-Precision Short Division by a Single-Word Divisor (base b = 10^9):
%   Divides 27-digit integer U = 123456789_987654321_555555555 by v = 97,
%   computing exact 3-limb quotient Q and remainder r, then checks Q*v + r == U!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 4.3.1-16 [21] BigDiv/97: Q=",0
Mid1    BYTE    ", rem=",0
Mid2    BYTE    ", check=",0
ZeroCh  BYTE    "0",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Base    OCTA    1000000000      % b = 10^9
Divisor OCTA    97
% U[0]=high limb, U[1]=mid limb, U[2]=low limb
ULimb   OCTA    123456789,987654321,555555555
QLimb   OCTA    0,0,0

        LOC     #100
Main    LDA     $0,ULimb
        LDA     $1,QLimb
        LDO     $2,Base
        LDO     $3,Divisor
        SET     $4,0            % r = 0
        SET     $5,0            % j = 0, 1, 2 (MSB to LSB)
1H      SL      $6,$5,3
        LDO     $7,$0,$6        % u_j
        MUL     $8,$4,$2        % r * b
        ADD     $8,$8,$7        % r * b + u_j
        PUT     rD,0
        DIVU    $9,$8,$3        % q_j = (r*b + u_j) / v
        GET     $4,rR           % r   = (r*b + u_j) mod v
        STO     $9,$1,$6        % Q[j] = q_j
        ADD     $5,$5,1
        CMP     $255,$5,3
        BN      $255,1B

        % Verify Q * v + r == U limb by limb from LSB (j=2..0)
        SET     $5,2
        SET     $6,$4           % carry = r
        SET     $7,1            % ok = 1
2H      SL      $8,$5,3
        LDO     $9,$1,$8        % q_j
        MUL     $9,$9,$3        % q_j * v
        ADD     $9,$9,$6        % + carry
        PUT     rD,0
        DIVU    $6,$9,$2        % new carry = prod / b
        GET     $10,rR          % digit = prod mod b
        LDO     $11,$0,$8       % expected u_j
        CMP     $255,$10,$11
        BZ      $255,3F
        SET     $7,0
3H      SUB     $5,$5,1
        BNN     $5,2B
        BZ      $6,4F
        SET     $7,0

4H      LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        % Print Q[0] (no leading zeros), then Q[1], Q[2] zero-padded to 9 digits
        LDO     $9,$1,0
        PUSHJ   $8,PrintUInt
        LDO     $9,$1,8
        PUSHJ   $8,PrintPad9
        LDO     $9,$1,16
        PUSHJ   $8,PrintPad9

        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        SET     $9,$4
        PUSHJ   $8,PrintUInt

        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        SET     $9,$7
        PUSHJ   $8,PrintUInt

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% PrintPad9($0 = value < 10^9) -> always prints 9 decimal digits
PrintPad9 PUT   rD,0
        LDA     $1,NumBuf+20
        SET     $2,0
        STBU    $2,$1,1
        SET     $3,9
1H      DIVU    $0,$0,10
        GET     $4,rR
        ADDU    $4,$4,'0'
        STBU    $4,$1,0
        SUBU    $1,$1,1
        SUB     $3,$3,1
        PBNZ    $3,1B
        ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0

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
