% TAOCP Vol. 2, Section 4.1 Exercise 18 [20]
% Balanced Ternary Representation (digits T=-1, 0, 1) & Direct Trit-by-Trit Addition!
% Encodes 42 and -17 in balanced ternary, adds them directly with balanced-ternary
% carry rules (sum in -3..+3 -> trit & carry in {-1,0,+1}), and decodes back to 25!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 4.1-18 [20] BalTernary: 42=",0
Mid1    BYTE    ", -17=",0
Mid2    BYTE    ", sum=",0
Mid3    BYTE    " (=",0
End     BYTE    ")",10,0
Minus   BYTE    "-",0
NumBuf  LOC     @+32
StrBuf  LOC     @+64
        LOC     (@+7)&-8
        GREG    @
TrA     LOC     @+128           % 16 trits (LSB at index 0), values in {-1,0,1}
TrB     LOC     @+128
        GREG    @
TrS     LOC     @+128

        LOC     #100
Main    % Encode 42 -> TrA, -17 -> TrB
        SET     $1,42
        LDA     $2,TrA
        PUSHJ   $0,EncBT
        NEG     $1,0,17
        LDA     $2,TrB
        PUSHJ   $0,EncBT

        % Direct balanced-ternary addition: TrS = TrA + TrB
        LDA     $0,TrA
        LDA     $1,TrB
        LDA     $2,TrS
        SET     $3,0            % carry in {-1, 0, +1}
        SET     $4,0            % i = 0..15
1H      SL      $5,$4,3
        LDO     $6,$0,$5
        LDO     $7,$1,$5
        ADD     $6,$6,$7
        ADD     $6,$6,$3        % s in [-3..+3]
        SET     $3,0            % next carry = 0
        CMP     $255,$6,1
        BNP     $255,2F
        SUB     $6,$6,3         % s >= 2 -> digit = s-3, carry = +1
        SET     $3,1
        JMP     3F
2H      NEG     $8,0,1          % -1
        CMP     $255,$6,$8
        BNN     $255,3F
        ADD     $6,$6,3         % s <= -2 -> digit = s+3, carry = -1
        NEG     $3,0,1
3H      STO     $6,$2,$5
        ADD     $4,$4,1
        CMP     $255,$4,16
        BN      $255,1B

        % Print 42, -17, sum in balanced ternary, and decoded sum (=25)
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDA     $4,TrA
        PUSHJ   $3,PrintBT

        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        LDA     $4,TrB
        PUSHJ   $3,PrintBT

        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        LDA     $4,TrS
        PUSHJ   $3,PrintBT

        LDA     $255,Mid3
        TRAP    0,Fputs,StdOut
        LDA     $4,TrS
        PUSHJ   $3,DecBT
        SET     $4,$3
        PUSHJ   $3,PrintSInt

        LDA     $255,End
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% EncBT($0 = signed n, $1 = dst array of 16 octas)
EncBT   SET     $2,0
1H      % Remainder mod 3 mapped to {-1, 0, +1}:
        DIV     $3,$0,3
        GET     $4,rR           % in -2..+2
        CMP     $255,$4,2
        BNZ     $255,2F
        NEG     $4,0,1          % rem +2 -> digit -1, q += 1
        ADD     $3,$3,1
        JMP     3F
2H      NEG     $5,0,2
        CMP     $255,$4,$5
        BNZ     $255,3F
        SET     $4,1            % rem -2 -> digit +1, q -= 1
        SUB     $3,$3,1
3H      SL      $5,$2,3
        STO     $4,$1,$5
        SET     $0,$3
        ADD     $2,$2,1
        CMP     $255,$2,16
        BN      $255,1B
        POP     0,0

% PrintBT($0 = trit array of 16 octas, LSB at 0)
PrintBT SET     $1,15           % skip leading zeros
1H      BZ      $1,2F
        SL      $2,$1,3
        LDO     $3,$0,$2
        BNZ     $3,2F
        SUB     $1,$1,1
        JMP     1B
2H      LDA     $4,StrBuf
        SET     $5,0
3H      SL      $2,$1,3
        LDO     $3,$0,$2
        SET     $6,'0'
        BZ      $3,4F
        BP      $3,5F
        SET     $6,'T'          % -1 -> 'T'
        JMP     4F
5H      SET     $6,'1'          % +1 -> '1'
4H      STBU    $6,$4,$5
        ADD     $5,$5,1
        SUB     $1,$1,1
        BNN     $1,3B
        SET     $6,0
        STBU    $6,$4,$5
        SET     $255,$4
        TRAP    0,Fputs,StdOut
        POP     0,0

% DecBT($0 = trit array of 16 octas) -> $0 = signed integer
DecBT   SET     $1,0            % acc
        SET     $2,15
1H      SL      $3,$2,3
        LDO     $4,$0,$3
        MUL     $1,$1,3
        ADD     $1,$1,$4
        SUB     $2,$2,1
        BNN     $2,1B
        SET     $0,$1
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
