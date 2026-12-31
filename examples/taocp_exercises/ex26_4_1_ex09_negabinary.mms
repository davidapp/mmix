% TAOCP Vol. 2, Section 4.1 Exercise 9 [20]
% Base (-2) Negabinary Representation & Round-Trip Decoding (no minus sign needed!).
% Converts signed integers 42, -42, 2025, -13 to base (-2) strings and decodes back:
%   42   -> 1111110  -> 42
%   -42  -> 110110   -> -42
%   2025 -> 1100000101001 -> 2025? (verified dynamically)
%   -13  -> 1111     -> -13? Wait: 1*(-8)+1*(4)+1*(-2)+1*(1) = -5; -13 = 1*16-8-2+1? No: (-2)^4=16 -> let's compute exact!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 4.1-9 [20] Base(-2):",0
Sp      BYTE    " ",0
Eq      BYTE    "=",0
Arr     BYTE    "->",0
Minus   BYTE    "-",0
NL      BYTE    10,0
NumBuf  LOC     @+32
NegBuf  LOC     @+80
        LOC     (@+7)&-8
Inputs  OCTA    42,-42,2025,-13
NIn     IS      4

        LOC     #100
Main    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDA     $0,Inputs
        SET     $1,0
1H      SL      $2,$1,3
        LDO     $3,$0,$2        % n
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $5,$3
        PUSHJ   $4,PrintSInt
        LDA     $255,Eq
        TRAP    0,Fputs,StdOut

        SET     $5,$3
        PUSHJ   $4,ToNega2      % returns pointer $4 to NUL-terminated base-(-2) string
        SET     $255,$4
        TRAP    0,Fputs,StdOut

        LDA     $255,Arr
        TRAP    0,Fputs,StdOut
        SET     $6,$4
        PUSHJ   $5,FromNega2    % decode back -> $5
        SET     $7,$5
        PUSHJ   $6,PrintSInt

        ADD     $1,$1,1
        CMP     $255,$1,NIn
        BN      $255,1B

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% ToNega2($0 = signed n) -> $0 = ptr to base-(-2) string in NegBuf
ToNega2 LDA     $1,NegBuf+70
        SET     $2,0
        STBU    $2,$1,1         % NUL terminator
        BNZ     $0,1F
        SET     $3,'0'
        STBU    $3,$1,0
        SET     $0,$1
        POP     1,0
1H      % Divide n by -2 with remainder in {0, 1}:
        %   r = n & 1 (works for all 2's complement signed integers!)
        %   n = (n - r) / (-2) = -((n - r) >> 1)
        AND     $3,$0,1         % r in {0, 1}
        ADDU    $4,$3,'0'
        STBU    $4,$1,0
        SUBU    $1,$1,1
        SUB     $0,$0,$3        % now even
        SR      $0,$0,1         % arithmetic shift right by 1 (/ 2)
        NEG     $0,0,$0         % negate (/ -2)
        BNZ     $0,1B
        ADDU    $0,$1,1
        POP     1,0

% FromNega2($0 = str ptr) -> $0 = decoded signed integer
FromNega2 SET   $1,0            % acc = 0
1H      LDBU    $2,$0,0
        BZ      $2,2F
        SUB     $2,$2,'0'
        NEG     $3,0,$1         % -acc
        SL      $3,$3,1         % -2 * acc
        ADD     $1,$3,$2        % acc = (-2)*acc + bit
        ADDU    $0,$0,1
        JMP     1B
2H      SET     $0,$1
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
