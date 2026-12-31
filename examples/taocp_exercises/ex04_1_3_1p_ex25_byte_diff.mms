% TAOCP Vol. 1 Fasc. 1, Section 1.3.1' Exercise 25 [20]
% Saturating Byte Difference (BDIF) & Parallel SWAR ASCII Uppercase Transformation.
% Demonstrates Knuth's MMIX BDIF: (1) saturating vector subtract, (2) 8-bytes-at-once
% lowercase 'a'..'z' detection & conversion to uppercase without branches!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.1'-25 [20] BDIF upper='",0
Mid     BYTE    "', sat=[",0
End     BYTE    "]",10,0
Comma   BYTE    ",",0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Text    BYTE    "Knuth-MMIX-2005!",0,0,0,0,0,0,0,0
VecA    OCTA    #6414FA0500000000   % [100, 20, 250, 5, ...]
VecB    OCTA    #3250640A00000000   % [ 50, 80, 100,10, ...] -> BDIF = [50, 0, 150, 0]
LoA     OCTA    #6060606060606060   % 'a' - 1 repeated 8x
HiZ     OCTA    #7A7A7A7A7A7A7A7A   % 'z' repeated 8x
CaseBit OCTA    #2020202020202020   % 0x20 bit to clear for lowercase -> uppercase
Ones    OCTA    #0101010101010101

        LOC     #100
Main    % Convert 16 bytes of Text in-place using two 8-byte BDIF SWAR blocks
        LDA     $0,Text
        LDOU    $1,LoA
        LDOU    $2,HiZ
        LDOU    $3,CaseBit
        LDOU    $4,Ones
        SET     $5,0
1H      LDOU    $6,$0,$5
        % Byte is in 'a'..'z' iff BDIF(x, 'a'-1) > 0 AND BDIF(x, 'z') == 0
        BDIF    $7,$6,$1        % >0 where c >= 'a'
        BDIF    $8,$6,$2        % ==0 where c <= 'z'
        % Map nonzero bytes in $7 to #01: BDIF(1, BDIF(1, $7))
        BDIF    $9,$4,$7        % 0 where c >= 'a', 1 otherwise
        BDIF    $9,$4,$9        % 1 where c >= 'a', 0 otherwise
        % Map zero bytes in $8 to #01: BDIF(1, $8)
        BDIF    $10,$4,$8       % 1 where c <= 'z', 0 otherwise
        AND     $9,$9,$10       % 1 where 'a' <= c <= 'z'
        SLU     $9,$9,5         % #20 where lowercase
        SUBU    $6,$6,$9        % clear bit 5 -> uppercase!
        STOU    $6,$0,$5
        ADD     $5,$5,8
        CMP     $255,$5,16
        BN      $255,1B

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDA     $255,Text
        TRAP    0,Fputs,StdOut
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut

        % Saturating difference VecA BDIF VecB -> print top 4 bytes [50,0,150,0]
        LDOU    $0,VecA
        LDOU    $1,VecB
        BDIF    $2,$0,$1        % #32009600_00000000
        SET     $3,56           % shift amount: 56, 48, 40, 32
2H      SRU     $5,$2,$3
        AND     $5,$5,#FF
        PUSHJ   $4,PrintUInt
        CMP     $255,$3,32
        BZ      $255,3F
        LDA     $255,Comma
        TRAP    0,Fputs,StdOut
        SUB     $3,$3,8
        JMP     2B

3H      LDA     $255,End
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
