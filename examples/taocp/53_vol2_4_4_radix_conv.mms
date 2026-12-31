% TAOCP Vol. 2, Section 4.4 - Radix Conversion (Method 1a / 2a)
% Converts N = 123456789 into bases 2, 8, 16, and 36 ("21i3v9") via repeated
% division, then parses base-36 "21i3v9" back to decimal 123456789 via Horner!

        LOC     Data_Segment
        GREG    @
Val     OCTA    123456789
Digits  BYTE    "0123456789abcdefghijklmnopqrstuvwxyz",0
S2      BYTE    "4.4 Base-2  : ",0
S8      BYTE    "4.4 Base-8  : ",0
S16     BYTE    "4.4 Base-16 : ",0
S36     BYTE    "4.4 Base-36 : ",0
SRt     BYTE    "4.4 Parse36 : ",0
NL      BYTE    10,0
        GREG    @
Buf     LOC     @+80

        LOC     #100
Main    LDO     $0,Val          % 123456789

        LDA     $255,S2; TRAP 0,Fputs,StdOut
        SET     $2,$0; SET $3,2; PUSHJ $1,ToBase
        SET     $255,$1; TRAP 0,Fputs,StdOut
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        LDA     $255,S8; TRAP 0,Fputs,StdOut
        SET     $2,$0; SET $3,8; PUSHJ $1,ToBase
        SET     $255,$1; TRAP 0,Fputs,StdOut
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        LDA     $255,S16; TRAP 0,Fputs,StdOut
        SET     $2,$0; SET $3,16; PUSHJ $1,ToBase
        SET     $255,$1; TRAP 0,Fputs,StdOut
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        LDA     $255,S36; TRAP 0,Fputs,StdOut
        SET     $2,$0; SET $3,36; PUSHJ $1,ToBase   % $1 = ptr to "21i3v9"
        SET     $255,$1; TRAP 0,Fputs,StdOut
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        % Parse base-36 string back into 64-bit integer via Method 2a (Horner)
        SET     $3,$1; SET $4,36; PUSHJ $2,FromBase
        LDA     $255,SRt; TRAP 0,Fputs,StdOut
        SET     $4,$2; SET $5,10; PUSHJ $3,ToBase
        SET     $255,$3; TRAP 0,Fputs,StdOut
        LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% ToBase($0=val, $1=radix 2..36) -> returns pointer to NUL-terminated string in $0
ToBase  PUT     rD,0
        LDA     $2,Buf+76
        LDA     $3,Digits
        SET     $255,0; STBU $255,$2,1
1H      DIVU    $0,$0,$1
        GET     $4,rR
        LDBU    $5,$3,$4
        STBU    $5,$2,0
        SUBU    $2,$2,1
        PBNZ    $0,1B
        ADDU    $0,$2,1
        POP     1,0

% FromBase($0=strPtr, $1=radix) -> returns parsed unsigned integer in $0
FromBase SET    $2,0            % acc = 0
FBLp    LDBU    $3,$0,0
        BZ      $3,FBDone
        ADDU    $0,$0,1
        CMP     $255,$3,'9'
        BP      $255,FBAlpha
        SUBU    $4,$3,'0'
        JMP     FBAcc
FBAlpha SUBU    $4,$3,'a'
        ADDU    $4,$4,10
FBAcc   MUL     $2,$2,$1
        ADDU    $2,$2,$4
        JMP     FBLp
FBDone  SET     $0,$2
        POP     1,0
