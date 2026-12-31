% TAOCP Vol. 1 Fasc. 1, Section 1.3.2' Exercise 4 [18]
% Decimal <-> Octal Conversion & Round-Trip Table (using bit-shift masking & Horning):
%   Converts 0, 64, 511, 4096, 123456 to octal strings and parses them back to exact integers!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.2'-4 [18] Dec<->Oct:",0
Sp      BYTE    " ",0
Eq      BYTE    "=0",0
Arr     BYTE    "->",0
NL      BYTE    10,0
NumBuf  LOC     @+32
OctBuf  LOC     @+32
        LOC     (@+7)&-8
Vals    OCTA    0,64,511,4096,123456
NV      IS      5

        LOC     #100
Main    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDA     $0,Vals
        SET     $1,0
1H      SL      $2,$1,3
        LDO     $3,$0,$2
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $5,$3
        PUSHJ   $4,PrintUInt
        LDA     $255,Eq
        TRAP    0,Fputs,StdOut
        SET     $5,$3
        PUSHJ   $4,ToOct        % $4 = octal string ptr
        SET     $255,$4
        TRAP    0,Fputs,StdOut
        LDA     $255,Arr
        TRAP    0,Fputs,StdOut
        SET     $6,$4
        PUSHJ   $5,FromOct      % $5 = parsed back integer
        SET     $7,$5
        PUSHJ   $6,PrintUInt
        ADD     $1,$1,1
        CMP     $255,$1,NV
        BN      $255,1B

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

ToOct   LDA     $1,OctBuf+28
        SET     $2,0
        STBU    $2,$1,1
1H      AND     $3,$0,7
        ADDU    $3,$3,'0'
        STBU    $3,$1,0
        SUBU    $1,$1,1
        SRU     $0,$0,3
        PBNZ    $0,1B
        ADDU    $0,$1,1
        POP     1,0

FromOct SET     $1,0
1H      LDBU    $2,$0,0
        BZ      $2,2F
        SUB     $2,$2,'0'
        SLU     $1,$1,3
        OR      $1,$1,$2
        ADDU    $0,$0,1
        JMP     1B
2H      SET     $0,$1
        POP     1,0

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
