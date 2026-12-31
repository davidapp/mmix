% TAOCP Vol. 1, Section 2.3.1 Exercise 23 [22]
% Binary Tree Structural & Label Equivalence Checker (recursive PUSHJ/POP).
% Compares Tree T1 against:
%   T2 (identical copy)           -> 1
%   T3 (swapped children of root) -> 0
%   T4 (same shape, leaf diff)    -> 0

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 2.3.1-23 [22] TreeEquiv: T1==T2:",0
Mid1    BYTE    ", T1==T3(swap):",0
Mid2    BYTE    ", T1==T4(val):",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% Node = { VAL(8B), L(8B), R(8B) }
T1A     OCTA    10,T1B,T1C
T1B     OCTA    20,T1D,0
T1C     OCTA    30,0,T1E
T1D     OCTA    40,0,0
T1E     OCTA    50,0,0

T2A     OCTA    10,T2B,T2C
T2B     OCTA    20,T2D,0
T2C     OCTA    30,0,T2E
T2D     OCTA    40,0,0
T2E     OCTA    50,0,0

        GREG    @
T3A     OCTA    10,T3C,T3B      % swapped children!
T3B     OCTA    20,T3D,0
T3C     OCTA    30,0,T3E
T3D     OCTA    40,0,0
T3E     OCTA    50,0,0

T4A     OCTA    10,T4B,T4C
T4B     OCTA    20,T4D,0
T4C     OCTA    30,0,T4E
T4D     OCTA    40,0,0
T4E     OCTA    99,0,0          % leaf differs (99 != 50)

        LOC     #100
Main    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDA     $1,T1A
        LDA     $2,T2A
        PUSHJ   $0,TreeEq
        SET     $1,$0
        PUSHJ   $0,PrintUInt

        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        LDA     $1,T1A
        LDA     $2,T3A
        PUSHJ   $0,TreeEq
        SET     $1,$0
        PUSHJ   $0,PrintUInt

        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        LDA     $1,T1A
        LDA     $2,T4A
        PUSHJ   $0,TreeEq
        SET     $1,$0
        PUSHJ   $0,PrintUInt

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% TreeEq($0 = p, $1 = q) -> $0 = 1 if identical else 0
TreeEq  GET     $2,rJ
        BNZ     $0,1F
        BNZ     $1,Ret0
        SET     $0,1            % both NULL -> equal
        PUT     rJ,$2
        POP     1,0
1H      BZ      $1,Ret0         % one NULL, one non-NULL -> unequal
        LDO     $3,$0,0
        LDO     $4,$1,0
        CMP     $255,$3,$4
        BNZ     $255,Ret0       % values differ
        % Recurse on left subtrees
        LDO     $4,$0,8
        LDO     $5,$1,8
        PUSHJ   $3,TreeEq
        BZ      $3,Ret0
        % Recurse on right subtrees
        LDO     $4,$0,16
        LDO     $5,$1,16
        PUSHJ   $3,TreeEq
        SET     $0,$3
        PUT     rJ,$2
        POP     1,0
Ret0    SET     $0,0
        PUT     rJ,$2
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
