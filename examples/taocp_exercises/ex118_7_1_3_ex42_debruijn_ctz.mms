% TAOCP Vol. 4A, Section 7.1.3 Exercise 42 / Knuth's De Bruijn Ruler (Bit-Scan) [22]
% O(1) Branchless Trailing-Zero Count ctz(x) via 64-Bit De Bruijn Multiplication!
%   Knuth's magic 64-bit De Bruijn constant M = #03F79D71B4CB0A89:
%     isolate lowest 1-bit: lsb = x & -x
%     index = ((lsb * M) >> 58) & 63 -> Table[index] == exact bit position 0..63!
%   Verifies ALL 64 single-bit powers of two (2^0 .. 2^63) match exact index k (64/64)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.1.3-42 [22] De Bruijn ctz64: verified=",0
M1      BYTE    "/64, ctz(#0008000000000000)=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Magic   OCTA    #03F79D71B4CB0A89
Sample  OCTA    #0008000000000000   % bit 51!
        GREG    @
Tab     LOC     @+64            % 64-byte De Bruijn lookup table

        LOC     #100
Main    % Build 64-byte De Bruijn lookup table: Tab[((1ULL << k) * Magic) >> 58] = k
        LDA     $0,Tab
        LDOU    $1,Magic
        SET     $2,0            % k = 0..63
1H      SET     $3,1
        SLU     $3,$3,$2        % 1 << k
        MULU    $4,$3,$1
        SRU     $4,$4,58        % 6-bit hash in 0..63
        STBU    $2,$0,$4
        ADD     $2,$2,1
        CMP     $255,$2,64
        BN      $255,1B

        % Verify ctz(1 << k) == k for all k = 0..63 (proving 64-way bijection!)
        SET     $2,0            % okCount
        SET     $3,0            % k = 0..63
2H      SET     $4,1
        SLU     $4,$4,$3
        NEG     $5,0,$4
        AND     $5,$4,$5        % lsb = x & -x
        MULU    $5,$5,$1
        SRU     $5,$5,58
        LDBU    $6,$0,$5
        CMP     $255,$6,$3
        BNZ     $255,3F
        ADD     $2,$2,1
3H      ADD     $3,$3,1
        CMP     $255,$3,64
        BN      $255,2B

        % Also test Sample = #0008000000000000 (bit 51)
        LDOU    $4,Sample
        NEG     $5,0,$4
        AND     $5,$4,$5
        MULU    $5,$5,$1
        SRU     $5,$5,58
        LDBU    $3,$0,$5        % 51

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $5,$2
        PUSHJ   $4,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $5,$3
        PUSHJ   $4,PrintUInt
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
