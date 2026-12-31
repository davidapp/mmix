% TAOCP Vol. 1 Fasc. 1, Section 1.3.1' Exercise 16 [18]
% Fast memory zeroing Zero(addr, len): unaligned byte head + aligned octa STO + byte tail.
% Fills 80-byte buffer with #AA, zeros middle 73 bytes [3..75], verifies guards intact & 73 zeros.

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.1'-16 [18] FastZero(73B unaligned): guards=",0
Mid     BYTE    "/",0
Mid2    BYTE    ", cleared=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Buf     LOC     @+80

        LOC     #100
Main    LDA     $0,Buf
        SET     $1,#AA
        SET     $2,0
1H      STBU    $1,$0,$2
        ADD     $2,$2,1
        CMP     $255,$2,80
        BN      $255,1B
        SET     $1,#55
        STBU    $1,$0,76        % right guard = #55

        % Zero 73 bytes starting at Buf+3 (indices 3..75)
        ADDU    $2,$0,3
        SET     $3,73
        PUSHJ   $1,FastZero

        % Count zero bytes in [3..75] and verify guards [2]=#AA, [76]=#55
        SET     $1,0            % zero count
        SET     $2,3
2H      LDBU    $3,$0,$2
        BNZ     $3,3F
        ADD     $1,$1,1
3H      ADD     $2,$2,1
        CMP     $255,$2,76
        BN      $255,2B

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDBU    $3,$0,2
        PUSHJ   $2,PrintUInt
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        LDBU    $3,$0,76
        PUSHJ   $2,PrintUInt
        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        SET     $3,$1
        PUSHJ   $2,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% FastZero($0 = ptr, $1 = n)
FastZero SET    $2,0
        BZ      $1,FZDone
        % Head unaligned bytes until (ptr & 7) == 0
1H      AND     $3,$0,7
        BZ      $3,2F
        STBU    $2,$0,0
        ADDU    $0,$0,1
        SUB     $1,$1,1
        PBNZ    $1,1B
        POP     0,0
        % Bulk aligned 8-byte octas
2H      CMP     $255,$1,8
        BN      $255,3F
        STOU    $2,$0,0
        ADDU    $0,$0,8
        SUB     $1,$1,8
        JMP     2B
        % Tail bytes
3H      BZ      $1,FZDone
        STBU    $2,$0,0
        ADDU    $0,$0,1
        SUB     $1,$1,1
        PBNZ    $1,3B
FZDone  POP     0,0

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
