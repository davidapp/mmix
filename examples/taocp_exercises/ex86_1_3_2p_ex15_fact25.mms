% TAOCP Vol. 1 Fasc. 1, Section 1.3.2' Exercise 15 [25]
% Exact Big-Integer Factorial 25! in Base 10000 (26 decimal digits, overflows 64-bit!):
%   25! = 15511210043330985984000000
%   Uses an array of base-10000 limbs, multiplying by k = 2..25 with carry propagation!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.2'-15 [25] BigInt 25! = ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Base    OCTA    10000
Limbs   OCTA    1,0,0,0,0,0,0,0,0,0     % up to 10 limbs = 40 decimal digits

        LOC     #100
Main    LDA     $0,Limbs
        LDO     $1,Base         % 10000
        SET     $2,1            % len = 1 limb (value = 1)
        SET     $3,2            % k = 2..25

LoopK   SET     $4,0            % carry = 0
        SET     $5,0            % i = 0..len-1
LoopI   SL      $6,$5,3
        LDO     $7,$0,$6
        MUL     $7,$7,$3
        ADD     $7,$7,$4
        PUT     rD,0
        DIVU    $4,$7,$1        % carry = prod / 10000
        GET     $7,rR           % limb  = prod mod 10000
        STO     $7,$0,$6
        ADD     $5,$5,1
        CMP     $255,$5,$2
        BN      $255,LoopI
CarryL  BZ      $4,NextK
        PUT     rD,0
        DIVU    $7,$4,$1
        GET     $8,rR
        SL      $6,$2,3
        STO     $8,$0,$6
        ADD     $2,$2,1
        SET     $4,$7
        JMP     CarryL
NextK   ADD     $3,$3,1
        CMP     $255,$3,25
        BNP     $255,LoopK

        % Print top limb without leading zeros, then remaining limbs zero-padded to 4 digits
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SUB     $3,$2,1         % top index
        SL      $4,$3,3
        LDO     $6,$0,$4
        PUSHJ   $5,PrintUInt
        SUB     $3,$3,1
1H      BN      $3,Done
        SL      $4,$3,3
        LDO     $6,$0,$4
        PUSHJ   $5,PrintPad4
        SUB     $3,$3,1
        JMP     1B

Done    LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

PrintPad4 PUT   rD,0
        LDA     $1,NumBuf+10
        SET     $2,0
        STBU    $2,$1,1
        SET     $3,4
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
