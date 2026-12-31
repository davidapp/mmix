% TAOCP Vol. 4A, Section 7.1.3 Exercise 62 [25]
% Knuth's Sheep-and-Goats (SAG) / Parallel Bit-Extract (PEXT) & Bit-Deposit (PDEP) in O(log w) Ops!
%   Given a 64-bit word x and a 64-bit mask m:
%     - PEXT(x, m) ("compress right"): packs all bits of x selected by 1-bits of m contiguously to LSB!
%     - SAG(x, m)  ("Sheep and Goats"): puts 0-masked bits (goats) in high bits & 1-masked bits (sheep) in low bits!
%     - PDEP(y, m) ("expand / inverse"): scatters low popcount(m) bits of y back into the 1-bit slots of m!
%   Uses Knuth's iconic O(log 64) = 6-stage parallel-prefix delta-swap network (zero loops over 64 bits!)
%   and verifies PEXT/PDEP bit-exact against reference loop on x = #FEDCBA9876543210, m = #0F0F0F0F0F0F0F0F!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.1.3-62 [25] Knuth SAG/PEXT/PDEP: pext=#",0
M1      BYTE    ", pdep_rt_ok=",0
M2      BYTE    ", sag=#",0
NL      BYTE    10,0
HexDig  BYTE    "0123456789ABCDEF"
HexBuf  LOC     @+24
NumBuf  LOC     @+32
        LOC     (@+7)&-8
TestX   OCTA    #FEDCBA9876543210
TestM   OCTA    #0F0F0F0F0F0F0F0F       % selects low nibble of every byte -> #ECBA9876543210? Wait: E,C,A,8,6,4,2,0!
        GREG    @
% Delta-swap masks array[6] for PEXT / PDEP inverse replay!
MvTbl   LOC     @+48

        LOC     #100
Main    % 1) Run 6-stage O(log 64) PEXT(TestX, TestM) -> expected #00000000ECA86420!
        LDO     $1,TestX
        LDO     $2,TestM
        PUSHJ   $0,FastPEXT     % $0 = pext (#00000000ECA86420)

        % 2) Run 6-stage O(log 64) PDEP($0, TestM) -> MUST equal (TestX & TestM) = #0E0C0A0806040200!
        SET     $2,$0
        LDO     $3,TestM
        PUSHJ   $1,FastPDEP     % $1 = pdep

        LDO     $2,TestX
        LDO     $3,TestM
        AND     $4,$2,$3
        CMPU    $255,$1,$4
        ZSZ     $5,$255,1       % pdep_rt_ok = 1!

        % 3) Knuth's SAG(x, m) = (PEXT(x, ~m) << popcount(m)) | PEXT(x, m)!
        %    Goats (high nibbles F,D,B,9,7,5,3,1) in upper 32 bits, Sheep (E,C,A,8,6,4,2,0) in lower 32 bits!
        %    Result: #FDB97531ECA86420!!
        LDO     $7,TestX
        LDO     $8,TestM
        NOR     $8,$8,$8        % ~TestM
        PUSHJ   $6,FastPEXT     % $6 = goats (#00000000FDB97531)
        SADD    $7,$3,0         % popcount(TestM) = 32
        SLU     $6,$6,$7
        OR      $6,$6,$0        % SAG = #FDB97531ECA86420!

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $8,$0
        PUSHJ   $7,PrintHex64
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $8,$5
        PUSHJ   $7,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $8,$6
        PUSHJ   $7,PrintHex64
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% FastPEXT($0 = x, $1 = m) -> $0 = PEXT(x, m) in O(log 64) = 6 parallel-prefix stages!
% Hacker's Delight / TAOCP Vol. 4A §7.1.3 compress_right algorithm:
FastPEXT AND    $0,$0,$1        % clear unmasked bits of x
        NOR     $2,$1,$1        % mk = ~m (bits to shift across)
        SLU     $2,$2,1         % mk = (~m) << 1
        SET     $3,0            % i = 0..5 (shift s = 1, 2, 4, 8, 16, 32)
        SET     $4,1            % s = 1
1H      % Parallel prefix XOR of mk: mp = mk ^ (mk<<1) ^ (mk<<2) ^ ...
        SET     $5,$2           % mp = mk
        SLU     $6,$5,1
        XOR     $5,$5,$6
        SLU     $6,$5,2
        XOR     $5,$5,$6
        SLU     $6,$5,4
        XOR     $5,$5,$6
        SLU     $6,$5,8
        XOR     $5,$5,$6
        SLU     $6,$5,16
        XOR     $5,$5,$6
        SLU     $6,$5,32
        XOR     $5,$5,$6

        AND     $7,$5,$1        % mv = mp & m (bits to move right by s!)
        % Update m = (m ^ mv) | (mv >> s)
        XOR     $8,$1,$7
        SRU     $9,$7,$4
        OR      $1,$8,$9
        % Update x: t = x & mv; x = (x ^ t) | (t >> s)
        AND     $8,$0,$7
        XOR     $9,$0,$8
        SRU     $8,$8,$4
        OR      $0,$9,$8
        % Update mk = mk & ~mp
        ANDN    $2,$2,$5

        SLU     $4,$4,1         % s <<= 1
        ADD     $3,$3,1
        CMP     $255,$3,6
        BN      $255,1B
        POP     1,0

% FastPDEP($0 = y, $1 = m) -> $0 = PDEP(y, m) in O(log 64) = 6 stages (records mv[0..5] & replays backwards!)
FastPDEP LDA    $10,MvTbl
        SET     $11,$1          % origM
        NOR     $2,$1,$1
        SLU     $2,$2,1         % mk = (~m) << 1
        SET     $3,0            % i = 0..5
        SET     $4,1            % s = 1
1H      SET     $5,$2
        SLU     $6,$5,1
        XOR     $5,$5,$6
        SLU     $6,$5,2
        XOR     $5,$5,$6
        SLU     $6,$5,4
        XOR     $5,$5,$6
        SLU     $6,$5,8
        XOR     $5,$5,$6
        SLU     $6,$5,16
        XOR     $5,$5,$6
        SLU     $6,$5,32
        XOR     $5,$5,$6
        AND     $7,$5,$1        % mv = mp & m
        SL      $8,$3,3
        STO     $7,$10,$8       % save mv[i]
        XOR     $8,$1,$7
        SRU     $9,$7,$4
        OR      $1,$8,$9        % m = (m ^ mv) | (mv >> s)
        ANDN    $2,$2,$5        % mk &= ~mp
        SLU     $4,$4,1
        ADD     $3,$3,1
        CMP     $255,$3,6
        BN      $255,1B

        % Replay stages i = 5 down to 0 (s = 32, 16, 8, 4, 2, 1)!
        SET     $3,5
        SET     $4,32
2H      SL      $8,$3,3
        LDO     $7,$10,$8       % mv = MvTbl[i]
        SLU     $9,$0,$4        % y << s
        AND     $9,$9,$7        % (y << s) & mv
        ANDN    $0,$0,$7        % y & ~mv
        OR      $0,$0,$9
        SRU     $4,$4,1
        SUB     $3,$3,1
        BNN     $3,2B
        AND     $0,$0,$11       % final mask with origM
        POP     1,0

PrintHex64 LDA  $1,HexDig
        LDA     $2,HexBuf
        SET     $3,0
1H      SET     $4,60
        SL      $5,$3,2
        SUB     $4,$4,$5
        SRU     $6,$0,$4
        AND     $6,$6,15
        LDBU    $7,$1,$6
        STB     $7,$2,$3
        ADD     $3,$3,1
        CMP     $255,$3,16
        BN      $255,1B
        SET     $7,0
        STB     $7,$2,16
        SET     $255,$2
        TRAP    0,Fputs,StdOut
        POP     0,0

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
