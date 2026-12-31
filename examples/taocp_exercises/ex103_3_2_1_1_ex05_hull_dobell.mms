% TAOCP Vol. 2, Section 3.2.1.1 Theorem A / Exercise 5 [M22]
% Hull-Dobell Full-Period LCG Verification (m = 2^12 = 4096):
%   Theorem A: X_{n+1} = (a*X_n + c) mod 2^k has full period 2^k iff c is odd and a = 1 (mod 4).
%   Tests:
%     1) Good LCG: a = 129 (1 mod 4), c = 263 (odd) -> exact period = 4096!
%     2) Bad  LCG: a = 131 (3 mod 4), c = 263 (odd) -> fails 4|(a-1) -> short period = 2048!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 3.2.1.1-5 [M22] Hull-Dobell (m=4096): good_period=",0
Mid     BYTE    ", bad_period=",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    SET     $1,129          % a = 129 == 1 (mod 4)
        SET     $2,263          % c = 263 (odd)
        PUSHJ   $0,LcgPeriod    % $0 = 4096

        SET     $2,131          % a = 131 == 3 (mod 4) -> breaks Hull-Dobell!
        SET     $3,263
        PUSHJ   $1,LcgPeriod    % $1 = 2048

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $3,$0
        PUSHJ   $2,PrintUInt
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        SET     $3,$1
        PUSHJ   $2,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% LcgPeriod($0 = a, $1 = c) -> $0 = cycle length mod 4096 starting at x = 0
LcgPeriod SET   $2,0            % x = 0
        SET     $3,0            % steps = 0
        SETL    $4,#0FFF        % mask = 4095
1H      MUL     $2,$2,$0
        ADD     $2,$2,$1
        AND     $2,$2,$4        % mod 4096
        ADD     $3,$3,1
        PBNZ    $2,1B
        SET     $0,$3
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
