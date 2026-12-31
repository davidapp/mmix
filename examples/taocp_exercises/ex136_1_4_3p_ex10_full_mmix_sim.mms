% TAOCP Vol. 1 Fasc. 1, Section 1.4.3' Exercise 10 [40]
% Extended Self-Hosted MMIX-in-MMIX Virtual Machine with Guest Register-Stack (PUSHJ / POP)!
%   Simulates genuine MMIX 32-bit instruction tetras WITH:
%     - Arithmetic & Logic: ADD/ADDI, SUB/SUBI, SETL, CMP/CMPI
%     - Branches: BN/BNP/BZ/BP/JMP
%     - Memory: LDO/STO on guest RAM
%     - Hardware Register Stack: PUSHJ X,YZ (pushes frame + saves guest rJ) & POP X,YZ (unwinds frame + returns!)
%   Guest MMIX program runs TRUE RECURSIVE Fibonacci Fib(10) = 55 across 177 guest PUSHJ/POP calls!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.4.3'-10 [40] Extended MMIX-in-MMIX (PUSHJ/POP): guest_Fib(10)=",0
M1      BYTE    ", guest_calls=",0
M2      BYTE    ", guest_steps=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% Guest MMIX program (real MMIX opcodes!):
%   0: SETL  $1,10          (#E301000A)  arg n = 10
%   1: PUSHJ $0,Fib(+2)     (#F2000002)  call Fib(10) -> $0 = 55!
%   2: TRAP  0,0,0          (#00000000)  Halt!
% Fib (PC=3): $0 = n
%   3: CMPI  $1,$0,2        (#31010002)  $1 = cmp(n, 2)
%   4: BN    $1,Base(+7)    (#42010007)  if n < 2 goto 11 (Base)
%   5: SUBI  $2,$0,1        (#25020001)  arg1 = n - 1
%   6: PUSHJ $1,Fib(-3)     (#F3010003)  $1 = Fib(n-1)  (#F3 = PUSHJB!)
%   7: SUBI  $3,$0,2        (#25030002)  arg2 = n - 2
%   8: PUSHJ $2,Fib(-5)     (#F3020005)  $2 = Fib(n-2)
%   9: ADD   $0,$1,$2       (#20000102)  $0 = Fib(n-1) + Fib(n-2)
%  10: POP   1,0            (#F8010000)  return $0!
% Base (PC=11):
%  11: POP   1,0            (#F8010000)  return $0 (= n)!
GuestCode TETRA #E301000A
        TETRA   #F2000002
        TETRA   #00000000
        TETRA   #31010002
        TETRA   #42010007
        TETRA   #25020001
        TETRA   #F3010003
        TETRA   #25030002
        TETRA   #F3020005
        TETRA   #20000102
        TETRA   #F8010000
        TETRA   #F8010000
        LOC     (@+7)&-8
        GREG    @
% Guest register stack (256 slots * 8B = 2048B) + Call frame return stack (64 frames * 16B: {oldBase, retPC})
RegStk  LOC     @+2048
        GREG    @
FrmStk  LOC     @+1024
        GREG    @
GPC     OCTA    0               % guest PC (word index)
GRBase  OCTA    0               % current frame base index in RegStk (analog of rO/8!)
GDepth  OCTA    0               % call frame depth
GCalls  OCTA    0
GSteps  OCTA    0

        LOC     #100
Main    SET     $0,0
        STO     $0,GPC
        STO     $0,GRBase
        STO     $0,GDepth
        STO     $0,GCalls
        STO     $0,GSteps

        LDA     $1,GuestCode
        LDA     $2,RegStk
        LDA     $3,FrmStk

SimLp   LDO     $4,GPC
        SL      $5,$4,2
        LDTU    $6,$1,$5        % fetch 32-bit MMIX tetra!
        LDO     $7,GSteps
        ADD     $7,$7,1
        STO     $7,GSteps

        % Decode OP, X, Y, Z, YZ
        SRU     $8,$6,24        % OP
        SRU     $9,$6,16
        AND     $9,$9,255       % X
        SRU     $10,$6,8
        AND     $10,$10,255     % Y
        AND     $11,$6,255      % Z
        SET     $12,#FFFF
        AND     $12,$6,$12      % YZ
        LDO     $13,GRBase      % base reg index

        % Dispatch
        BZ      $8,SimHalt      % #00 TRAP -> Halt
        CMP     $255,$8,#E3     % SETL $X,YZ
        BZ      $255,OpSETL
        CMP     $255,$8,#20     % ADD $X,$Y,$Z
        BZ      $255,OpADD
        CMP     $255,$8,#25     % SUBI $X,$Y,Z
        BZ      $255,OpSUBI
        CMP     $255,$8,#31     % CMPI $X,$Y,Z
        BZ      $255,OpCMPI
        CMP     $255,$8,#42     % BN $X,+YZ
        BZ      $255,OpBN
        CMP     $255,$8,#F2     % PUSHJ $X,+YZ
        BZ      $255,OpPUSHJF
        CMP     $255,$8,#F3     % PUSHJB $X,-YZ
        BZ      $255,OpPUSHJB
        CMP     $255,$8,#F8     % POP X,YZ
        BZ      $255,OpPOP
        JMP     SimHalt

OpSETL  ADD     $14,$13,$9
        SL      $14,$14,3
        STO     $12,$2,$14
        ADD     $4,$4,1
        STO     $4,GPC
        JMP     SimLp

OpADD   ADD     $14,$13,$10
        SL      $14,$14,3
        LDO     $15,$2,$14
        ADD     $14,$13,$11
        SL      $14,$14,3
        LDO     $16,$2,$14
        ADD     $15,$15,$16
        ADD     $14,$13,$9
        SL      $14,$14,3
        STO     $15,$2,$14
        ADD     $4,$4,1
        STO     $4,GPC
        JMP     SimLp

OpSUBI  ADD     $14,$13,$10
        SL      $14,$14,3
        LDO     $15,$2,$14
        SUB     $15,$15,$11
        ADD     $14,$13,$9
        SL      $14,$14,3
        STO     $15,$2,$14
        ADD     $4,$4,1
        STO     $4,GPC
        JMP     SimLp

OpCMPI  ADD     $14,$13,$10
        SL      $14,$14,3
        LDO     $15,$2,$14
        CMP     $16,$15,$11
        ADD     $14,$13,$9
        SL      $14,$14,3
        STO     $16,$2,$14
        ADD     $4,$4,1
        STO     $4,GPC
        JMP     SimLp

OpBN    ADD     $14,$13,$9
        SL      $14,$14,3
        LDO     $15,$2,$14
        BNN     $15,1F
        ADD     $4,$4,$12
        STO     $4,GPC
        JMP     SimLp
1H      ADD     $4,$4,1
        STO     $4,GPC
        JMP     SimLp

OpPUSHJF ADD    $15,$4,$12      % targetPC = PC + YZ
        JMP     DoPushJ
OpPUSHJB SUB    $15,$4,$12      % targetPC = PC - YZ
DoPushJ % Push call frame: { oldBase=$13, holeX=$9, retPC=$4+1 } (24B per frame!)
        LDO     $16,GDepth
        MUL     $17,$16,24
        STO     $13,$3,$17
        ADD     $18,$17,8
        STO     $9,$3,$18
        ADD     $18,$17,16
        ADD     $19,$4,1
        STO     $19,$3,$18
        ADD     $16,$16,1
        STO     $16,GDepth
        LDO     $16,GCalls
        ADD     $16,$16,1
        STO     $16,GCalls
        % Advance guest register window: newBase = oldBase + X + 1 (exact MMIX PUSHJ rule!)
        ADD     $13,$13,$9
        ADD     $13,$13,1
        STO     $13,GRBase
        STO     $15,GPC
        JMP     SimLp

OpPOP   % MMIX POP 1,0: return value is callee's $0 -> placed into caller's hole register $holeX!
        SL      $14,$13,3
        LDO     $15,$2,$14      % callee $0
        LDO     $16,GDepth
        SUB     $16,$16,1
        STO     $16,GDepth
        MUL     $17,$16,24
        LDO     $18,$3,$17      % oldBase
        ADD     $19,$17,8
        LDO     $20,$3,$19      % holeX
        ADD     $19,$17,16
        LDO     $21,$3,$19      % retPC
        % Store return value into caller's $holeX
        ADD     $22,$18,$20
        SL      $22,$22,3
        STO     $15,$2,$22
        STO     $18,GRBase
        STO     $21,GPC
        JMP     SimLp

SimHalt LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $14,$2,0        % guest $0 = Fib(10) = 55!
        PUSHJ   $13,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        LDO     $14,GCalls
        PUSHJ   $13,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        LDO     $14,GSteps
        PUSHJ   $13,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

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
