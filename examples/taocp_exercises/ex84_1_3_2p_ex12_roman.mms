% TAOCP Vol. 1 Fasc. 1, Section 1.3.2' Exercise 12 [24]
% Subtractive Roman Numeral Encoder & Decoder Round-Trip:
%   Encodes 444, 1999, 2026, 3888 into canonical Roman numerals (CDXLIV, MCMXCIX,
%   MMXXVI, MMMDCCCLXXXVIII) and parses each string back into exact integers!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.2'-12 [24] Roman:",0
Sp      BYTE    " ",0
Eq      BYTE    "=",0
Arr     BYTE    "->",0
NL      BYTE    10,0
NumBuf  LOC     @+32
RomBuf  LOC     @+32
        LOC     (@+7)&-8
Inputs  OCTA    444,1999,2026,3888
NIn     IS      4
% 13 canonical Roman tokens: { value(8B), ch1(8B), ch2(8B, 0 if single) }
        GREG    @
RomTab  OCTA    1000,'M',0,  900,'C','M', 500,'D',0,  400,'C','D'
        OCTA    100,'C',0,   90,'X','C',  50,'L',0,   40,'X','L'
        OCTA    10,'X',0,    9,'I','X',   5,'V',0,    4,'I','V'
        OCTA    1,'I',0
NTok    IS      13

        LOC     #100
Main    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDA     $0,Inputs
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
        PUSHJ   $4,ToRoman
        LDA     $255,RomBuf
        TRAP    0,Fputs,StdOut
        LDA     $255,Arr
        TRAP    0,Fputs,StdOut
        LDA     $5,RomBuf
        PUSHJ   $4,FromRoman
        SET     $5,$4
        PUSHJ   $4,PrintUInt
        ADD     $1,$1,1
        CMP     $255,$1,NIn
        BN      $255,1B

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% ToRoman($0 = n) -> writes NUL-terminated Roman numeral into RomBuf
ToRoman LDA     $1,RomTab
        LDA     $2,RomBuf
        SET     $3,0            % outPos
        SET     $4,0            % tokIdx = 0..12
1H      MUL     $5,$4,24
        LDO     $6,$1,$5        % val
2H      CMP     $255,$0,$6
        BN      $255,3F
        SUB     $0,$0,$6
        ADD     $7,$5,8
        LDO     $8,$1,$7        % ch1
        STBU    $8,$2,$3
        ADD     $3,$3,1
        ADD     $7,$5,16
        LDO     $8,$1,$7        % ch2
        BZ      $8,2B
        STBU    $8,$2,$3
        ADD     $3,$3,1
        JMP     2B
3H      ADD     $4,$4,1
        CMP     $255,$4,NTok
        BN      $255,1B
        SET     $8,0
        STBU    $8,$2,$3
        POP     0,0

% RomCharVal($0 = ASCII char) -> $0 = integer value (0 if NUL)
RomVal  SET     $1,0
        CMP     $255,$0,'I'
        BNZ     $255,1F
        SET     $1,1
        JMP     RVEnd
1H      CMP     $255,$0,'V'
        BNZ     $255,2F
        SET     $1,5
        JMP     RVEnd
2H      CMP     $255,$0,'X'
        BNZ     $255,3F
        SET     $1,10
        JMP     RVEnd
3H      CMP     $255,$0,'L'
        BNZ     $255,4F
        SET     $1,50
        JMP     RVEnd
4H      CMP     $255,$0,'C'
        BNZ     $255,5F
        SET     $1,100
        JMP     RVEnd
5H      CMP     $255,$0,'D'
        BNZ     $255,6F
        SET     $1,500
        JMP     RVEnd
6H      CMP     $255,$0,'M'
        BNZ     $255,RVEnd
        SET     $1,1000
RVEnd   SET     $0,$1
        POP     1,0

% FromRoman($0 = ptr) -> $0 = decoded integer
FromRoman GET   $1,rJ
        SET     $2,0            % sum = 0
1H      LDBU    $3,$0,0
        BZ      $3,2F
        SET     $5,$3
        PUSHJ   $4,RomVal       % $4 = curVal
        LDBU    $5,$0,1
        SET     $6,$5
        PUSHJ   $5,RomVal       % $5 = nextVal
        CMP     $255,$4,$5
        BN      $255,SubV
        ADD     $2,$2,$4
        JMP     3F
SubV    SUB     $2,$2,$4
3H      ADDU    $0,$0,1
        JMP     1B
2H      SET     $0,$2
        PUT     rJ,$1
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
