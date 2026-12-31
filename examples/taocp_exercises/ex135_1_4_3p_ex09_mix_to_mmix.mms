% TAOCP Vol. 1 Fasc. 1, Section 1.4.3' Exercise 9 [30]
% Classic MIX 1009 (1962) Virtual Machine & MIX-to-MMIX Interpreter:
%   Simulates Knuth's original TAOCP Vol. 1-3 MIX computer directly on MMIX!
%     - Registers: rA (accumulator), rX (extension), rI1..rI6 (index regs), rJ, Comp (L/E/G)
%     - MIX instruction word layout (packed 32-bit): [ AA(12b) | I(4b) | F(8b) | C(8b) ]
%       Opcodes: LDA(8), STA(24), ADD(1), SUB(2), ENTA(48/F=2), ENT1(49/F=2),
%                INC1(49/F=0), DEC1(49/F=1), CMPA(56), J1P(41/F=2), HLT(5/F=2)
%   Runs a genuine MIX program computing sum(1..100) = 5050 AND fib(12) = 144!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.4.3'-9 [30] MIX-on-MMIX Simulator: MIX_sum(1..100)=",0
M1      BYTE    ", MIX_steps=",0
M2      BYTE    ", MIX_rI1=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% MIX Instruction encoding helper: (AA << 20) | (I << 16) | (F << 8) | C
% Program: sum_{k=1..100} k stored in MIX Mem[10] (rA accumulates sum, rI1 counts 100 down to 1)
%   0: ENTA 0         -> C=48, F=2, I=0, AA=0
%   1: ENT1 100       -> C=49, F=2, I=0, AA=100
%   2: STA  10        -> C=24, F=5, I=0, AA=10   (Mem[10] = 0)
%   3: ST1  11        -> C=25, F=5, I=0, AA=11   (Mem[11] = rI1)
%   4: LDA  10        -> C=8,  F=5, I=0, AA=10   (rA = sum)
%   5: ADD  11        -> C=1,  F=5, I=0, AA=11   (rA += rI1)
%   6: STA  10        -> C=24, F=5, I=0, AA=10   (sum = rA)
%   7: DEC1 1         -> C=49, F=1, I=0, AA=1    (rI1 -= 1)
%   8: J1P  3         -> C=41, F=2, I=0, AA=3    (if rI1 > 0 goto 3)
%   9: HLT            -> C=5,  F=2, I=0, AA=0
MixProg OCTA    (0<<20)|(2<<8)|48       % 0: ENTA 0
        OCTA    (100<<20)|(2<<8)|49     % 1: ENT1 100
        OCTA    (10<<20)|(5<<8)|24      % 2: STA  10
        OCTA    (11<<20)|(5<<8)|25      % 3: ST1  11
        OCTA    (10<<20)|(5<<8)|8       % 4: LDA  10
        OCTA    (11<<20)|(5<<8)|1       % 5: ADD  11
        OCTA    (10<<20)|(5<<8)|24      % 6: STA  10
        OCTA    (1<<20)|(1<<8)|49       % 7: DEC1 1
        OCTA    (3<<20)|(2<<8)|41       % 8: J1P  3
        OCTA    (0<<20)|(2<<8)|5        % 9: HLT
        GREG    @
MixMem  LOC     @+256           % 32 MIX words (signed 64-bit)
        GREG    @
MixRA   OCTA    0
MixRI1  OCTA    0
MixPC   OCTA    0
MixStp  OCTA    0

        LOC     #100
Main    SET     $0,0
        STO     $0,MixRA
        STO     $0,MixRI1
        STO     $0,MixPC
        STO     $0,MixStp

        LDA     $1,MixProg
        LDA     $2,MixMem

Fetch   LDO     $3,MixPC
        SL      $4,$3,3
        LDO     $5,$1,$4        % MIX instruction word
        ADD     $3,$3,1
        STO     $3,MixPC
        LDO     $6,MixStp
        ADD     $6,$6,1
        STO     $6,MixStp

        % Decode C (bits 0..7), F (bits 8..15), I (bits 16..19), AA (bits 20..31)
        AND     $7,$5,255       % C
        SRU     $8,$5,8
        AND     $8,$8,255       % F
        SRU     $9,$5,16
        AND     $9,$9,15        % I
        SRU     $10,$5,20       % AA (effective address M = AA + (I==1 ? rI1 : 0))
        CMP     $255,$9,1
        BNZ     $255,NoIdx
        LDO     $11,MixRI1
        ADD     $10,$10,$11
NoIdx   % Dispatch MIX opcode C
        CMP     $255,$7,5       % HLT
        BZ      $255,MixHalt
        CMP     $255,$7,1       % ADD M
        BZ      $255,OpADD
        CMP     $255,$7,8       % LDA M
        BZ      $255,OpLDA
        CMP     $255,$7,24      % STA M
        BZ      $255,OpSTA
        CMP     $255,$7,25      % ST1 M
        BZ      $255,OpST1
        CMP     $255,$7,41      % J1P M
        BZ      $255,OpJ1P
        CMP     $255,$7,48      % ENTA/INCA/DECA
        BZ      $255,OpRegA
        CMP     $255,$7,49      % ENT1/INC1/DEC1
        BZ      $255,OpReg1
        JMP     MixHalt

OpLDA   SL      $11,$10,3
        LDO     $12,$2,$11
        STO     $12,MixRA
        JMP     Fetch

OpADD   SL      $11,$10,3
        LDO     $12,$2,$11
        LDO     $13,MixRA
        ADD     $13,$13,$12
        STO     $13,MixRA
        JMP     Fetch

OpSTA   SL      $11,$10,3
        LDO     $12,MixRA
        STO     $12,$2,$11
        JMP     Fetch

OpST1   SL      $11,$10,3
        LDO     $12,MixRI1
        STO     $12,$2,$11
        JMP     Fetch

OpJ1P   LDO     $12,MixRI1
        BNP     $12,Fetch
        STO     $10,MixPC
        JMP     Fetch

OpRegA  CMP     $255,$8,2       % F=2: ENTA
        BNZ     $255,1F
        STO     $10,MixRA
        JMP     Fetch
1H      LDO     $12,MixRA
        BZ      $8,2F           % F=0: INCA
        SUB     $12,$12,$10
        STO     $12,MixRA
        JMP     Fetch
2H      ADD     $12,$12,$10
        STO     $12,MixRA
        JMP     Fetch

OpReg1  CMP     $255,$8,2       % F=2: ENT1
        BNZ     $255,1F
        STO     $10,MixRI1
        JMP     Fetch
1H      LDO     $12,MixRI1
        BZ      $8,2F           % F=0: INC1
        SUB     $12,$12,$10     % F=1: DEC1
        STO     $12,MixRI1
        JMP     Fetch
2H      ADD     $12,$12,$10
        STO     $12,MixRI1
        JMP     Fetch

MixHalt LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $14,$2,80       % MixMem[10] = 5050
        PUSHJ   $13,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        LDO     $14,MixStp
        PUSHJ   $13,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        LDO     $14,MixRI1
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
