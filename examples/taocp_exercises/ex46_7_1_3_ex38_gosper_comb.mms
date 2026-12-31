% TAOCP Vol. 4A, Section 7.1.3 Exercise 38 [21]
% Gosper's Hack — Branchless Next Bitmask of Equal Popcount (HAKMEM 175):
%   c = x & -x; r = x + c; next = (((r ^ x) >> 2) / c) | r
% Enumerates all C(5,3) = 10 3-bit subsets of {0..4} in increasing numeric order:
%   7 11 13 14 19 21 22 25 26 28 (count = 10).

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.1.3-38 [21] Gosper C(5,3):",0
Sp      BYTE    " ",0
End1    BYTE    " (n=",0
End2    BYTE    ")",10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $0,7            % initial mask = 0b00111 = 7
        SET     $1,32           % limit = 1 << 5
        SET     $2,0            % count = 0

1H      CMP     $255,$0,$1
        BNN     $255,Done
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $4,$0
        PUSHJ   $3,PrintUInt
        ADD     $2,$2,1

        % Gosper's step:
        NEG     $3,0,$0         % -x
        AND     $3,$0,$3        % c = x & -x (lowest set bit)
        ADDU    $4,$0,$3        % r = x + c
        XOR     $5,$4,$0        % r ^ x
        SRU     $5,$5,2         % (r ^ x) >> 2
        PUT     rD,0
        DIVU    $5,$5,$3        % ((r ^ x) >> 2) / c
        OR      $0,$5,$4        % next = (((r ^ x) >> 2) / c) | r
        JMP     1B

Done    LDA     $255,End1
        TRAP    0,Fputs,StdOut
        SET     $4,$2
        PUSHJ   $3,PrintUInt
        LDA     $255,End2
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
