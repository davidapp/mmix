% TAOCP Vol. 4A, Section 7.2.1.1 Exercise 8 [25]
% De Bruijn Cycle B(2, 4) Generator (Martin's Prefer-1 Greedy Algorithm):
%   Starts with 0000; repeatedly appends 1 if the resulting 4-bit suffix hasn't
%   been seen, otherwise appends 0. Produces the exact cyclic 16-bit sequence
%   0000111101100101 and verifies all 16 cyclic 4-bit windows are distinct!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.1.1-8 [25] De Bruijn B(2,4): ",0
Mid     BYTE    " (unique_4bit=",0
End     BYTE    ")",10,0
NumBuf  LOC     @+32
SeqStr  LOC     @+24
        LOC     (@+7)&-8
        GREG    @
Seen    LOC     @+128           % Seen[0..15]
Bits    LOC     @+128           % Bits[0..15]

        LOC     #100
Main    % Clear Seen[0..15]
        LDA     $0,Seen
        LDA     $1,Bits
        SET     $2,0
        SET     $3,0
1H      SL      $4,$2,3
        STO     $3,$0,$4
        ADD     $2,$2,1
        CMP     $255,$2,16
        BN      $255,1B

        % First 4 bits = 0,0,0,0 -> window 0000 is seen
        STO     $3,$1,0
        STO     $3,$1,8
        STO     $3,$1,16
        STO     $3,$1,24
        SET     $4,1
        STO     $4,$0,0         % Seen[0] = 1

        % Generate remaining 12 bits (positions 4..15) via Martin's prefer-1 rule
        SET     $2,0            % curWindow = 0
        SET     $3,4            % pos = 4..15
2H      SLU     $4,$2,1
        AND     $4,$4,#F        % shifted = (cur << 1) & 15
        OR      $5,$4,1         % cand1 = shifted | 1
        SL      $6,$5,3
        LDO     $7,$0,$6        % Seen[cand1]
        BNZ     $7,Pick0
        % Append 1
        SET     $8,1
        SET     $2,$5
        JMP     StoreB
Pick0   SET     $8,0
        SET     $2,$4
StoreB  SL      $6,$2,3
        SET     $9,1
        STO     $9,$0,$6        % Seen[nextWindow] = 1
        SL      $6,$3,3
        STO     $8,$1,$6        % Bits[pos] = bit
        ADD     $3,$3,1
        CMP     $255,$3,16
        BN      $255,2B

        % Independently verify all 16 cyclic 4-bit windows using a 16-bit mask!
        SET     $2,0            % bitmask of observed 4-bit windows
        SET     $3,0            % start i = 0..15
3H      SET     $4,0            % val = 0
        SET     $5,0            % k = 0..3
4H      ADD     $6,$3,$5
        AND     $6,$6,15        % (i + k) mod 16
        SL      $7,$6,3
        LDO     $8,$1,$7
        SLU     $4,$4,1
        OR      $4,$4,$8
        ADD     $5,$5,1
        CMP     $255,$5,4
        BN      $255,4B
        SET     $9,1
        SLU     $9,$9,$4
        OR      $2,$2,$9
        ADD     $3,$3,1
        CMP     $255,$3,16
        BN      $255,3B
        SADD    $2,$2,0         % unique count (must be 16!)

        % Format Bits[0..15] into SeqStr
        LDA     $3,SeqStr
        SET     $4,0
5H      SL      $5,$4,3
        LDO     $6,$1,$5
        ADDU    $6,$6,'0'
        STBU    $6,$3,$4
        ADD     $4,$4,1
        CMP     $255,$4,16
        BN      $255,5B
        SET     $6,0
        STBU    $6,$3,16

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $255,$3
        TRAP    0,Fputs,StdOut
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        SET     $5,$2
        PUSHJ   $4,PrintUInt
        LDA     $255,End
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
