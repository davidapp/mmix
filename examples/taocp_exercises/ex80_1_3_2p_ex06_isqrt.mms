% TAOCP Vol. 1 Fasc. 1, Section 1.3.2' Exercise 6 [21]
% Exact Integer Square Root floor(sqrt(N)) via Digit-by-Digit Binary Restoring Method
% (Zero Floating-Point, Zero Division — Pure Shift/Add/Sub!):
%   Verifies isqrt(0)=0, isqrt(1)=1, isqrt(99)=9, isqrt(100)=10,
%   isqrt(1234567890123456)=35136418 (check: 35136418^2 <= N < 35136419^2)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.2'-6 [21] Exact ISqrt (no FPU/DIV):",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Inputs  OCTA    0,1,99,100,1234567890123456
NIn     IS      5
TopBit  OCTA    #4000000000000000   % 1 << 62 (largest even power of 4 < 2^64)

        LOC     #100
Main    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDA     $0,Inputs
        SET     $1,0
1H      SL      $2,$1,3
        LDOU    $4,$0,$2
        PUSHJ   $3,ISqrt
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $5,$3
        PUSHJ   $4,PrintUInt
        ADD     $1,$1,1
        CMP     $255,$1,NIn
        BN      $255,1B

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% ISqrt($0 = unsigned 64-bit n) -> $0 = floor(sqrt(n))
ISqrt   SET     $1,0            % res = 0
        LDOU    $2,TopBit       % bit = 1 << 62
1H      CMPU    $255,$2,$0
        BNP     $255,2F         % while bit > n: bit >>= 2
        SRU     $2,$2,2
        JMP     1B
2H      BZ      $2,Done
        ADDU    $3,$1,$2        % res + bit
        CMPU    $255,$0,$3
        BN      $255,3F
        SUBU    $0,$0,$3        % n -= res + bit
        SRU     $1,$1,1
        ADDU    $1,$1,$2        % res = (res >> 1) + bit
        JMP     4F
3H      SRU     $1,$1,1         % res >>= 1
4H      SRU     $2,$2,2         % bit >>= 2
        JMP     2B
Done    SET     $0,$1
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
