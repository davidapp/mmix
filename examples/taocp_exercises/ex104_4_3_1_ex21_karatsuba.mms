% TAOCP Vol. 2, Section 4.3.3 Algorithm K / Exercise 4.3.1-21 [24]
% Karatsuba Divide-and-Conquer Multiplication (3 sub-products instead of 4!):
%   Splits two 64-bit unsigned numbers U = u1*B + u0, V = v1*B + v0 (B = 2^32):
%     z0 = u0*v0, z2 = u1*v1, z1 = (u0+u1)*(v0+v1) - z0 - z2
%     U * V = z2 * 2^64 + z1 * 2^32 + z0  (using ONLY 3 multiplies!)
%   Cross-checks exact 128-bit Karatsuba result against MMIX hardware 128-bit MULU (rH:lo)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 4.3.1-21 [24] Karatsuba 128b: #",0
Colon   BYTE    ":",0
Mid     BYTE    " (exact_match=",0
End     BYTE    ")",10,0
HexDig  BYTE    "0123456789ABCDEF"
HexBuf  LOC     @+24
NumBuf  LOC     @+16
        LOC     (@+7)&-8
InU     OCTA    #123456789ABCDEF0
InV     OCTA    #0FEDCBA9876543210
Mask32  OCTA    #00000000FFFFFFFF

        LOC     #100
Main    LDOU    $0,InU
        LDOU    $1,InV
        LDOU    $2,Mask32

        % Split U = u1*2^32 + u0, V = v1*2^32 + v0
        AND     $3,$0,$2        % u0
        SRU     $4,$0,32        % u1
        AND     $5,$1,$2        % v0
        SRU     $6,$1,32        % v1

        % 3 Karatsuba multiplications:
        MULU    $7,$3,$5        % z0 = u0 * v0 (64-bit exact)
        MULU    $8,$4,$6        % z2 = u1 * v1 (64-bit exact)
        ADDU    $9,$3,$4        % su = u0 + u1 (<= 33 bits)
        ADDU    $10,$5,$6       % sv = v0 + v1 (<= 33 bits)
        MULU    $11,$9,$10      % pLo = (su * sv) mod 2^64
        GET     $12,rH          % pHi = (su * sv) >> 64 (0..3)

        % z1 (128-bit in $12:$11) = p - z0 - z2
        CMPU    $13,$11,$7      % borrow1 if pLo < z0
        ZSN     $13,$13,1
        SUBU    $11,$11,$7
        SUBU    $12,$12,$13
        CMPU    $13,$11,$8      % borrow2 if pLo < z2
        ZSN     $13,$13,1
        SUBU    $11,$11,$8
        SUBU    $12,$12,$13     % now $12:$11 = z1 (exact <= 65 bits!)

        % Combine U*V = (z2 << 64) + (z1 << 32) + z0 into (HI=$14, LO=$15):
        SLU     $16,$11,32      % z1_lo << 32
        ADDU    $15,$7,$16      % LO = z0 + (z1 << 32)
        CMPU    $17,$15,$7      % carry from LO into HI
        ZSN     $17,$17,1
        SRU     $18,$11,32      % z1_lo >> 32
        SLU     $19,$12,32      % z1_hi << 32
        OR      $18,$18,$19     % z1 >> 32
        ADDU    $14,$8,$18
        ADDU    $14,$14,$17     % HI = z2 + (z1 >> 32) + carry

        % Cross-check against MMIX hardware 128-bit MULU!
        MULU    $20,$0,$1
        GET     $21,rH
        SET     $22,0
        CMPU    $255,$14,$21
        BNZ     $255,1F
        CMPU    $255,$15,$20
        BNZ     $255,1F
        SET     $22,1

1H      LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $24,$14
        SET     $25,16
        PUSHJ   $23,PrintHex
        LDA     $255,Colon
        TRAP    0,Fputs,StdOut
        SET     $24,$15
        SET     $25,16
        PUSHJ   $23,PrintHex
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        ADDU    $22,$22,'0'
        LDA     $23,NumBuf
        STBU    $22,$23,0
        SET     $24,0
        STBU    $24,$23,1
        SET     $255,$23
        TRAP    0,Fputs,StdOut
        LDA     $255,End
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

PrintHex LDA    $2,HexBuf
        ADDU    $2,$2,$1
        SET     $3,0
        STBU    $3,$2,0
        LDA     $4,HexDig
1H      SUBU    $2,$2,1
        AND     $5,$0,#F
        LDBU    $6,$4,$5
        STBU    $6,$2,0
        SRU     $0,$0,4
        SUB     $1,$1,1
        PBNZ    $1,1B
        SET     $255,$2
        TRAP    0,Fputs,StdOut
        POP     0,0
