% TAOCP Vol. 1 Fasc. 1, Section 1.3.2' Exercise 8 [22]
% Bit-Packed Sieve of Eratosthenes up to N = 1000 (128 bytes = 1024 bits!):
%   Marks composite bits via bitmask OR; counts pi(1000) = 168 primes,
%   and finds largest prime <= 1000 (= 997) and sum of all primes <= 100 (= 1060)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.2'-8 [22] Bit-Sieve(1000): pi(1000)=",0
M1      BYTE    ", max_p=",0
M2      BYTE    ", sum(p<=100)=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Limit   OCTA    1000
        GREG    @
Comp    LOC     @+128           % 128 bytes = 1024 composite bits (0 = prime, 1 = composite)

        LOC     #100
Main    % Zero 16 octas of Comp
        LDA     $0,Comp
        SET     $1,0
        SET     $2,0
1H      STOU    $2,$0,$1
        ADD     $1,$1,8
        CMP     $255,$1,128
        BN      $255,1B

        % Sieve p = 2..31 (since 32^2 = 1024 > 1000)
        LDO     $1,Limit        % 1000
        SET     $2,2            % p = 2..31
SieveP  SRU     $3,$2,3         % byteIdx = p >> 3
        AND     $4,$2,7         % bitIdx = p & 7
        LDBU    $5,$0,$3
        SET     $6,1
        SLU     $6,$6,$4
        AND     $255,$5,$6
        BNZ     $255,NextP      % p already marked composite
        % Mark multiples m = p*p, p*p+p, ... <= 1000
        MUL     $7,$2,$2        % m = p*p
MarkM   CMP     $255,$7,$1
        BP      $255,NextP
        SRU     $8,$7,3
        AND     $9,$7,7
        LDBU    $10,$0,$8
        SET     $11,1
        SLU     $11,$11,$9
        OR      $10,$10,$11
        STBU    $10,$0,$8
        ADD     $7,$7,$2
        JMP     MarkM
NextP   ADD     $2,$2,1
        CMP     $255,$2,31
        BNP     $255,SieveP

        % Tally pi(1000), max_p, and sum(p <= 100)
        SET     $2,0            % pi
        SET     $3,0            % max_p
        SET     $4,0            % sum100
        SET     $5,2            % n = 2..1000
2H      SRU     $6,$5,3
        AND     $7,$5,7
        LDBU    $8,$0,$6
        SET     $9,1
        SLU     $9,$9,$7
        AND     $255,$8,$9
        BNZ     $255,3F
        ADD     $2,$2,1
        SET     $3,$5
        CMP     $255,$5,100
        BP      $255,3F
        ADD     $4,$4,$5
3H      ADD     $5,$5,1
        CMP     $255,$5,$1
        BNP     $255,2B

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $6,$2
        PUSHJ   $5,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $6,$3
        PUSHJ   $5,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $6,$4
        PUSHJ   $5,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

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
