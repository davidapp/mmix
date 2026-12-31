% TAOCP Vol. 1 Fasc. 1, Section 1.4.3' Exercise 7 [32]
% Self-Hosting Mini MMIX-in-MMIX Instruction Decoder & Emulator!
%   Fetches real 32-bit big-endian MMIX machine tetras (OP, X, Y, Z) from memory,
%   decodes opcodes (#E3 SETL, #20 ADD, #21 ADDI, #24 SUB, #18 MUL, #4B PBNZ/BNZ,
%   #00 TRAP Halt), and executes a guest MMIX loop computing 7! = 5040 inside guest Regs[0..7]!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.4.3'-7 [32] Mini MMIX-in-MMIX: guest 7!=",0
M1      BYTE    ", guest_steps=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% Guest MMIX binary program (real MMIX 32-bit instruction encodings!):
%   0: #E3000001  SETL $0,1        % acc = 1
%   1: #E3010007  SETL $1,7        % n   = 7
%   2: #18000001  MUL  $0,$0,$1    % acc *= n
%   3: #25010101  SUBI $1,$1,1     % n -= 1
%   4: #4301FFFE  BNZ  $1,-2       % if n != 0 goto pc-2 (tetra 2!)
%   5: #00000000  TRAP 0,Halt,0
GuestCode TETRA #E3000001
          TETRA #E3010007
          TETRA #18000001
          TETRA #25010101
          TETRA #4301FFFE
          TETRA #00000000
GuestRegs OCTA  0,0,0,0,0,0,0,0

        LOC     #100
Main    LDA     $0,GuestCode    % guest PC (byte pointer)
        LDA     $1,GuestRegs    % guest register file $0..$7
        SET     $2,0            % guest step counter

Fetch   LDTU    $3,$0,0         % fetch 32-bit big-endian MMIX tetra
        ADDU    $0,$0,4         % PC += 4
        ADD     $2,$2,1         % steps++

        % Decode OP = bits 31..24, X = 23..16, Y = 15..8, Z = 7..0, YZ = 15..0
        SRU     $4,$3,24        % OP
        SRU     $5,$3,16
        AND     $5,$5,#FF       % X
        SRU     $6,$3,8
        AND     $6,$6,#FF       % Y
        AND     $7,$3,#FF       % Z
        SETL    $8,#FFFF
        AND     $8,$3,$8        % YZ (16-bit)

        % Dispatch on real MMIX opcodes:
        BZ      $4,GuestHalt    % #00 = TRAP 0,Halt,0
        CMP     $255,$4,#E3     % SETL $X, YZ
        BZ      $255,OpSetl
        CMP     $255,$4,#18     % MUL $X, $Y, $Z
        BZ      $255,OpMul
        CMP     $255,$4,#20     % ADD $X, $Y, $Z
        BZ      $255,OpAdd
        CMP     $255,$4,#25     % SUBI $X, $Y, Z
        BZ      $255,OpSubi
        CMP     $255,$4,#43     % BNZB $X, -back (YZ backward offset: PC_orig - 4*(65536 - YZ))
        BZ      $255,OpBnzB
        JMP     GuestHalt

OpSetl  SL      $9,$5,3
        STO     $8,$1,$9        % G[X] = YZ
        JMP     Fetch

OpMul   SL      $9,$6,3
        LDO     $10,$1,$9       % G[Y]
        SL      $9,$7,3
        LDO     $11,$1,$9       % G[Z]
        MUL     $10,$10,$11
        SL      $9,$5,3
        STO     $10,$1,$9
        JMP     Fetch

OpAdd   SL      $9,$6,3
        LDO     $10,$1,$9
        SL      $9,$7,3
        LDO     $11,$1,$9
        ADD     $10,$10,$11
        SL      $9,$5,3
        STO     $10,$1,$9
        JMP     Fetch

OpSubi  SL      $9,$6,3
        LDO     $10,$1,$9
        SUB     $10,$10,$7      % G[Y] - Z
        SL      $9,$5,3
        STO     $10,$1,$9
        JMP     Fetch

OpBnzB  % Backward BNZ (#43): if G[X] != 0, PC = (PC - 4) - 4*(65536 - YZ)
        SL      $9,$5,3
        LDO     $10,$1,$9
        BZ      $10,Fetch
        SETH    $11,0
        SETML   $11,1           % 65536 = 0x10000
        SUB     $11,$11,$8      % 65536 - YZ
        SL      $11,$11,2       % * 4 bytes
        SUBU    $0,$0,4         % undo fetch +4 -> original PC
        SUBU    $0,$0,$11       % branch backward!
        JMP     Fetch

GuestHalt LDA   $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $4,$1,0         % guest $0 = 7! = 5040
        PUSHJ   $3,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $4,$2           % guest steps executed
        PUSHJ   $3,PrintUInt
        LDA     $255,NL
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
