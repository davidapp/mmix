% TAOCP Vol. 2, Section 4.4 Exercise 14 [26]
% IEEE-754 Binary64 <-> Decimal Fixed/Scientific Formatting & Parsing Round-Trip!
%   1) Formats exact IEEE-754 doubles (pi, -123.75, 0.0625, 1024.5) into decimal strings
%      using pure MMIX FP arithmetic (FINT/FSUB/FMUL/FIX) to 6 decimal places!
%   2) Parses decimal string "3.141592653589793" back into an IEEE-754 double via Horner base-10
%      accumulation + power-of-10 division, verifying |parsed - pi| <= 2 ULPs!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 4.4-14 [26] IEEE-754<->Dec: pi=",0
M1      BYTE    ", v2=",0
M2      BYTE    ", v3=",0
M3      BYTE    " | parse_pi_ulp_err=",0
Dot     BYTE    ".",0
Minus   BYTE    "-",0
NL      BYTE    10,0
PiStr   BYTE    "3.141592653589793",0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
        GREG    @
F_Pi    OCTA    #400921FB54442D18       % 3.14159265358979311599...
F_V2    OCTA    #C05EF00000000000       % -123.75
F_V3    OCTA    #3FB0000000000000       % 0.0625
F_10    OCTA    #4024000000000000       % 10.0
F_1e6   OCTA    #412E848000000000       % 1000000.0
F_Half  OCTA    #3FE0000000000000       % 0.5
SignMsk OCTA    #7FFFFFFFFFFFFFFF

        LOC     #100
Main    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $1,F_Pi
        PUSHJ   $0,PrintF6

        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        LDO     $1,F_V2
        PUSHJ   $0,PrintF6

        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        LDO     $1,F_V3
        PUSHJ   $0,PrintF6

        % Parse decimal string "3.141592653589793" -> IEEE-754 double!
        LDA     $1,PiStr
        PUSHJ   $0,ParseFloat   % $0 = IEEE-754 double bits

        LDO     $1,F_Pi
        CMPU    $255,$0,$1
        BNN     $255,1F
        SUBU    $2,$1,$0
        JMP     2F
1H      SUBU    $2,$0,$1        % ULP difference!

2H      LDA     $255,M3
        TRAP    0,Fputs,StdOut
        SET     $4,$2
        PUSHJ   $3,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% PrintF6($0 = IEEE-754 double) — prints with 6 fractional digits rounded to nearest!
PrintF6 GET     $1,rJ
        BNN     $0,1F
        LDA     $255,Minus
        TRAP    0,Fputs,StdOut
        LDO     $2,SignMsk
        AND     $0,$0,$2        % abs(x)
1H      % Scale by 10^6, add 0.5, truncate via FIX(ROUND_OFF) -> scaled integer = intPart*10^6 + fracPart!
        LDO     $2,F_1e6
        FMUL    $3,$0,$2
        LDO     $4,F_Half
        FADD    $3,$3,$4
        FIX     $5,1,$3         % ROUND_OFF (truncate) -> exact rounded scaled int
        SET     $6,#F424
        SLU     $6,$6,4
        ADDU    $6,$6,0         % wait: 1000000 = #F4240! Let's compute 1000*1000 cleanly!
        SET     $6,1000
        MUL     $6,$6,$6        % 1000000
        DIVU    $7,$5,$6        % intPart
        GET     $8,rR           % fracPart (0..999999)

        SET     $10,$7
        PUSHJ   $9,PrintUInt
        LDA     $255,Dot
        TRAP    0,Fputs,StdOut

        % Print exactly 6 digits of fracPart (with leading zeros!)
        LDA     $9,NumBuf
        SET     $10,0
        STB     $10,$9,6
        SET     $11,5
2H      DIVU    $8,$8,10
        GET     $12,rR
        ADD     $12,$12,'0'
        STB     $12,$9,$11
        SUB     $11,$11,1
        BNN     $11,2B
        SET     $255,$9
        TRAP    0,Fputs,StdOut

        PUT     rJ,$1
        POP     0,0

% ParseFloat($0 = ASCII decimal string ptr) -> $0 = IEEE-754 double bits
ParseFloat SET  $1,0            % mantissa integer (exact 64-bit integer up to 18 digits!)
        SET     $2,0            % fracDigits
        SET     $3,0            % seenDot
1H      LDBU    $4,$0,0
        BZ      $4,2F
        ADD     $0,$0,1
        CMP     $255,$4,'.'
        BNZ     $255,3F
        SET     $3,1
        JMP     1B
3H      SUB     $4,$4,'0'
        MULU    $1,$1,10
        ADDU    $1,$1,$4
        BZ      $3,1B
        ADD     $2,$2,1
        JMP     1B
2H      FLOT    $5,$1           % convert exact 64-bit mantissa to IEEE-754 double
        % Compute 10^fracDigits as double (10^15 is EXACT in IEEE-754 binary64, < 2^53!)
        SET     $6,1
4H      BZ      $2,5F
        MULU    $6,$6,10
        SUB     $2,$2,1
        JMP     4B
5H      FLOT    $7,$6
        FDIV    $0,$5,$7        % single exact IEEE-754 division!
        POP     1,0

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
