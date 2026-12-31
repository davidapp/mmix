% TAOCP Vol. 4B, Section 7.2.2 Exercise 12 / Vol. 4A §7 [25]
% Langford Pairing L(2, n) Backtracking Solver:
%   Arrange {1,1,2,2,...,n,n} in 2n slots so that between the two k's there are exactly k slots.
%   Computes exact total solutions (including reversals):
%     n=3 -> 2 solutions (first: 2 3 1 2 1 3)
%     n=4 -> 2 solutions (first: 2 3 4 2 1 3 1 4)

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2-12 [25] Langford: L(2,3) sols=",0
Mid1    BYTE    " [",0
Mid2    BYTE    "] | L(2,4) sols=",0
End     BYTE    "]",10,0
Sp      BYTE    " ",0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
        GREG    @
Slots   LOC     @+128           % Slots[0..15]
First   LOC     @+128           % saved first solution
        GREG    @
CurN    OCTA    0
SolCnt  OCTA    0

        LOC     #100
Main    % Solve L(2, 3)
        SET     $1,3
        PUSHJ   $0,RunLang
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $1,SolCnt
        PUSHJ   $0,PrintUInt
        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        SET     $1,6
        PUSHJ   $0,PrintFirst

        % Solve L(2, 4)
        SET     $1,4
        PUSHJ   $0,RunLang
        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        LDO     $1,SolCnt
        PUSHJ   $0,PrintUInt
        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        SET     $1,8
        PUSHJ   $0,PrintFirst

        LDA     $255,End
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% RunLang($0 = n)
RunLang GET     $1,rJ
        STO     $0,CurN
        SET     $2,0
        STO     $2,SolCnt
        LDA     $3,Slots
        SET     $4,0
1H      SL      $5,$4,3
        STO     $2,$3,$5
        ADD     $4,$4,1
        CMP     $255,$4,16
        BN      $255,1B
        % Place k = n down to 1 (largest gap first prunes fastest!)
        SET     $5,$0
        PUSHJ   $4,PlaceK
        PUT     rJ,$1
        POP     0,0

% PlaceK($0 = k from n down to 1)
PlaceK  BNZ     $0,PKTry
        % Solution found! Increment SolCnt; if first, copy Slots -> First
        LDO     $1,SolCnt
        ADD     $2,$1,1
        STO     $2,SolCnt
        BNZ     $1,PKRet
        LDA     $3,Slots
        LDA     $4,First
        SET     $5,0
1H      SL      $6,$5,3
        LDO     $7,$3,$6
        STO     $7,$4,$6
        ADD     $5,$5,1
        CMP     $255,$5,16
        BN      $255,1B
PKRet   POP     0,0

PKTry   GET     $1,rJ
        LDA     $2,Slots
        LDO     $3,CurN
        SL      $4,$3,1         % 2*n
        SUB     $5,$4,$0
        SUB     $5,$5,1         % max i = 2*n - k - 2 (since second pos is i + k + 1 < 2n)
        SET     $6,0            % i = 0..maxI
2H      CMP     $255,$6,$5
        BNN     $255,PKDone
        SL      $7,$6,3
        LDO     $8,$2,$7
        BNZ     $8,PKNext
        ADD     $9,$6,$0
        ADD     $9,$9,1         % j = i + k + 1
        SL      $10,$9,3
        LDO     $11,$2,$10
        BNZ     $11,PKNext
        % Place k at i and j
        STO     $0,$2,$7
        STO     $0,$2,$10
        SUB     $13,$0,1
        PUSHJ   $12,PlaceK
        % Unplace
        SET     $12,0
        STO     $12,$2,$7
        STO     $12,$2,$10
PKNext  ADD     $6,$6,1
        JMP     2B
PKDone  PUT     rJ,$1
        POP     0,0

% PrintFirst($0 = 2*n)
PrintFirst GET  $1,rJ
        LDA     $2,First
        SET     $3,0
1H      BZ      $3,2F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
2H      SL      $4,$3,3
        LDO     $6,$2,$4
        PUSHJ   $5,PrintUInt
        ADD     $3,$3,1
        CMP     $255,$3,$0
        BN      $255,1B
        PUT     rJ,$1
        POP     0,0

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
