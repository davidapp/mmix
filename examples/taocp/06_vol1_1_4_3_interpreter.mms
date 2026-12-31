% TAOCP Vol. 1 Fasc. 1, Section 1.4.3' - Interpretive Routine (Bytecode VM)
% Demonstrates Knuth's jump-table dispatch pattern (GO) for writing an interpreter
% in MMIX: decodes 32-bit virtual instructions [OP:8 | R:8 | S:8 | IMM:8] and runs
% two guest programs inside MMIX memory: sum(1..10)=55 and factorial(6)=720.

        LOC     Data_Segment
        GREG    @
Lbl1    BYTE    "VM Prog1 sum(1..10) = ",0
Lbl2    BYTE    "VM Prog2 fact(6)    = ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
VRegs   LOC     @+64            % 8 guest 64-bit registers R0..R7

% Bytecode ISA:
%   0 = HALT  (stop guest VM)
%   1 = LOADI (R <- IMM)
%   2 = ADD   (R <- R + S)
%   3 = SUBI  (R <- R - IMM)
%   4 = MUL   (R <- R * S)
%   5 = JNZ   (if R != 0 then pc <- IMM)
%   6 = PRINT (print R to StdOut)

% Guest Program 1: R0=0, R1=10; loop: R0+=R1, R1-=1, if R1!=0 goto 2; print R0; halt
Prog1   BYTE    1,0,0,0         % 0: LOADI R0, 0
        BYTE    1,1,0,10        % 1: LOADI R1, 10
        BYTE    2,0,1,0         % 2: ADD   R0, R1
        BYTE    3,1,0,1         % 3: SUBI  R1, 1
        BYTE    5,1,0,2         % 4: JNZ   R1, 2
        BYTE    6,0,0,0         % 5: PRINT R0
        BYTE    0,0,0,0         % 6: HALT

% Guest Program 2: R0=1, R1=6; loop: R0*=R1, R1-=1, if R1!=0 goto 2; print R0; halt
Prog2   BYTE    1,0,0,1         % 0: LOADI R0, 1
        BYTE    1,1,0,6         % 1: LOADI R1, 6
        BYTE    4,0,1,0         % 2: MUL   R0, R1
        BYTE    3,1,0,1         % 3: SUBI  R1, 1
        BYTE    5,1,0,2         % 4: JNZ   R1, 2
        BYTE    6,0,0,0         % 5: PRINT R0
        BYTE    0,0,0,0         % 6: HALT

        LOC     #100
Main    LDA     $255,Lbl1; TRAP 0,Fputs,StdOut
        LDA     $1,Prog1
        PUSHJ   $0,RunVM
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        LDA     $255,Lbl2; TRAP 0,Fputs,StdOut
        LDA     $1,Prog2
        PUSHJ   $0,RunVM
        LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% --- Interpretive Routine RunVM($0 = bytecode base address) ---
RunVM   GET     $1,rJ           % save return address
        SET     $2,0            % guest PC (instruction index)
        LDA     $3,VRegs        % guest register file base
        GETA    $4,OpTab        % jump table base

Fetch   SLU     $5,$2,2         % byte offset = 4 * guestPC
        ADDU    $5,$0,$5
        LDBU    $6,$5,0         % op
        LDBU    $7,$5,1         % reg R (0..7)
        LDBU    $8,$5,2         % reg S (0..7)
        LDBU    $9,$5,3         % imm (0..255)
        ADDU    $2,$2,1         % advance guest PC
        SLU     $7,$7,3         % byte offset R*8
        SLU     $8,$8,3         % byte offset S*8
        CMP     $255,$6,7
        BNN     $255,OpHalt
        SLU     $10,$6,3        % table offset = op * 8
        LDO     $10,$4,$10      % load handler address
        GO      $255,$10,0      % dispatch!

OpHalt  PUT     rJ,$1
        POP     0,0

OpLoadI STO     $9,$3,$7
        JMP     Fetch

OpAdd   LDO     $11,$3,$7
        LDO     $12,$3,$8
        ADD     $11,$11,$12
        STO     $11,$3,$7
        JMP     Fetch

OpSubI  LDO     $11,$3,$7
        SUB     $11,$11,$9
        STO     $11,$3,$7
        JMP     Fetch

OpMul   LDO     $11,$3,$7
        LDO     $12,$3,$8
        MUL     $11,$11,$12
        STO     $11,$3,$7
        JMP     Fetch

OpJnz   LDO     $11,$3,$7
        BZ      $11,Fetch
        SET     $2,$9           % jump guest PC <- imm
        JMP     Fetch

OpPrint LDO     $12,$3,$7
        PUSHJ   $11,PrintUInt
        JMP     Fetch

OpTab   OCTA    OpHalt,OpLoadI,OpAdd,OpSubI,OpMul,OpJnz,OpPrint

PrintUInt PUT   rD,0
        LDA     $1,NumBuf+30
        SET     $2,0; STBU $2,$1,1
1H      DIVU    $0,$0,10
        GET     $3,rR; ADDU $3,$3,'0'
        STBU    $3,$1,0; SUBU $1,$1,1
        PBNZ    $0,1B
        ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
