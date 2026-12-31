% TAOCP Vol. 1 Fasc. 1, Section 1.4.2' Exercise 3 [24]
% Coroutine Same-Fringe Binary Tree Equality via Symmetric MMIX GO!
%   Classic Lisp/TAOCP coroutine benchmark: compares the leaf sequences of two
%   differently shaped trees in O(h) space by alternating two GO coroutines!
%     T1: ((1, 2), (3, 4))  vs  T2: (1, (2, (3, 4))) -> same fringe = 1!
%     T1: ((1, 2), (3, 4))  vs  T3: (1, (2, (4, 3))) -> same fringe = 0!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.4.2'-3 [24] Coro Same-Fringe: T1==T2:",0
Mid     BYTE    ", T1==T3:",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% Node = { VAL(8B, 0 if internal, >0 if leaf), L(8B), R(8B) }
% T1: ((1,2),(3,4))
T1R     OCTA    0,T1A,T1B
T1A     OCTA    0,T1L1,T1L2
T1B     OCTA    0,T1L3,T1L4
T1L1    OCTA    1,0,0
T1L2    OCTA    2,0,0
T1L3    OCTA    3,0,0
T1L4    OCTA    4,0,0
        GREG    @
% T2: (1,(2,(3,4))) — completely different shape, SAME fringe [1,2,3,4]!
T2R     OCTA    0,T2L1,T2A
T2A     OCTA    0,T2L2,T2B
T2B     OCTA    0,T2L3,T2L4
T2L1    OCTA    1,0,0
T2L2    OCTA    2,0,0
T2L3    OCTA    3,0,0
T2L4    OCTA    4,0,0
        GREG    @
% T3: (1,(2,(4,3))) — DIFFERENT fringe [1,2,4,3]!
T3R     OCTA    0,T3L1,T3A
T3A     OCTA    0,T3L2,T3B
T3B     OCTA    0,T3L4,T3L3
T3L1    OCTA    1,0,0
T3L2    OCTA    2,0,0
T3L4    OCTA    4,0,0
T3L3    OCTA    3,0,0
        GREG    @
Stk1    LOC     @+128
Stk2    LOC     @+128

        LOC     #100
Main    LDA     $1,T1R
        LDA     $2,T2R
        PUSHJ   $0,SameFringe   % $0 = 1

        LDA     $2,T1R
        LDA     $3,T3R
        PUSHJ   $1,SameFringe   % $1 = 0

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $3,$0
        PUSHJ   $2,PrintUInt
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        SET     $3,$1
        PUSHJ   $2,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% SameFringe($0 = rootA, $1 = rootB) -> $0 = 1 if identical leaf streams else 0
% Runs two symmetric GO coroutines Walk1 and Walk2 in lockstep!
%   $2 = MainPC, $3 = W1PC, $4 = W2PC
%   $5 = Stk1, $6 = sp1, $7 = leaf1 (0=EOF)
%   $8 = Stk2, $9 = sp2, $10 = leaf2 (0=EOF)
SameFringe LDA  $5,Stk1
        STO     $0,$5,0         % push rootA
        SET     $6,1            % sp1 = 1
        LDA     $8,Stk2
        STO     $1,$8,0         % push rootB
        SET     $9,1            % sp2 = 1
        GETA    $3,Walk1
        GETA    $4,Walk2

SFMain  GO      $2,$3,0         % yield to Walk1 -> sets $7 = next leaf or 0
        GO      $2,$4,0         % yield to Walk2 -> sets $10 = next leaf or 0
        CMP     $255,$7,$10
        BNZ     $255,SFNo       % mismatch!
        BNZ     $7,SFMain       % both non-EOF and equal -> pull next pair
        SET     $0,1            % both reached EOF together -> SAME FRINGE!
        POP     1,0
SFNo    SET     $0,0
        POP     1,0

% Coroutine Walk1: DFS left-to-right over Stk1, yielding each leaf in $7 (0 = EOF)
Walk1   BZ      $6,W1EOF
        SUB     $6,$6,1
        SL      $11,$6,3
        LDO     $12,$5,$11      % pop node
        LDO     $13,$12,0       % val
        BZ      $13,W1Int
        SET     $7,$13          % leaf found!
        GO      $3,$2,0         % yield to SFMain
        JMP     Walk1
W1Int   % Push right then left
        LDO     $14,$12,16
        BZ      $14,W1L
        SL      $11,$6,3
        STO     $14,$5,$11
        ADD     $6,$6,1
W1L     LDO     $14,$12,8
        BZ      $14,Walk1
        SL      $11,$6,3
        STO     $14,$5,$11
        ADD     $6,$6,1
        JMP     Walk1
W1EOF   SET     $7,0
        GO      $3,$2,0
        JMP     W1EOF

% Coroutine Walk2: DFS left-to-right over Stk2, yielding each leaf in $10 (0 = EOF)
Walk2   BZ      $9,W2EOF
        SUB     $9,$9,1
        SL      $11,$9,3
        LDO     $12,$8,$11
        LDO     $13,$12,0
        BZ      $13,W2Int
        SET     $10,$13
        GO      $4,$2,0
        JMP     Walk2
W2Int   LDO     $14,$12,16
        BZ      $14,W2L
        SL      $11,$9,3
        STO     $14,$8,$11
        ADD     $9,$9,1
W2L     LDO     $14,$12,8
        BZ      $14,Walk2
        SL      $11,$9,3
        STO     $14,$8,$11
        ADD     $9,$9,1
        JMP     Walk2
W2EOF   SET     $10,0
        GO      $4,$2,0
        JMP     W2EOF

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
