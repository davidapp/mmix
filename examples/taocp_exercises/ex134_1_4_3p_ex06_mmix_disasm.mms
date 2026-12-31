% TAOCP Vol. 1 Fasc. 1, Section 1.4.3' Exercise 6 [28]
% Self-Hosted MMIX Tetra Disassembler (Inspecting Its Own Live Text Segment!):
%   Reads 5 real assembled 32-bit MMIX instruction tetras directly from TargetCode in memory,
%   decodes the big-endian OP / X / Y / Z fields, looks up the exact MMIX mnemonic string,
%   and formats each decoded instruction (register vs immediate operand format)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.4.3'-6 [28] Self-Disasm: ",0
Sep     BYTE    " | ",0
NL      BYTE    10,0
Dol     BYTE    "$",0
Com     BYTE    ",",0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% Opcode lookup table: pairs of { opcode, flags(bit0=immZ, bit1=wydeYZ), namePtr }
% Flags: 0 = $X,$Y,$Z; 1 = $X,$Y,Z; 2 = $X,YZ (SETL/INCML); 3 = X,Y,Z (TRAP)
OpTbl   OCTA    #20,0,S_ADD,  #21,1,S_ADD,  #22,0,S_ADDU, #23,1,S_ADDU
        OCTA    #24,0,S_SUB,  #18,0,S_MUL,  #19,1,S_MUL,  #E3,2,S_SETL
        OCTA    #00,3,S_TRAP, #FF,0,0
        GREG    @
S_ADD   BYTE    "ADD ",0
S_ADDU  BYTE    "ADDU ",0
S_SUB   BYTE    "SUB ",0
S_MUL   BYTE    "MUL ",0
S_SETL  BYTE    "SETL ",0
S_TRAP  BYTE    "TRAP ",0
S_UNK   BYTE    "??? ",0

        LOC     #100
Main    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut

        GETA    $0,TargetCode   % read our own live machine code!
        SET     $1,0            % idx = 0..4
1H      BZ      $1,2F
        LDA     $255,Sep
        TRAP    0,Fputs,StdOut
2H      SL      $2,$1,2         % byte offset = idx * 4
        LDTU    $4,$0,$2        % big-endian 32-bit MMIX tetra!
        PUSHJ   $3,DisasmOne
        ADD     $1,$1,1
        CMP     $255,$1,5
        BN      $255,1B

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% Real assembled MMIX instructions sitting in Text_Segment for live self-disassembly!
TargetCode SETL $1,42           % #E301002A
        ADDU    $2,$1,7         % #23020107
        MUL     $3,$1,$2        % #18030102
        SUB     $4,$3,$1        % #24040301
        TRAP    0,0,0           % #00000000

% DisasmOne($0 = 32-bit MMIX tetra)
DisasmOne GET   $1,rJ
        SRU     $2,$0,24        % OP
        SRU     $3,$0,16
        AND     $3,$3,255       % X
        SRU     $4,$0,8
        AND     $4,$4,255       % Y
        AND     $5,$0,255       % Z
        SET     $6,#FFFF
        AND     $6,$0,$6        % YZ

        % Lookup OP in OpTbl
        LDA     $7,OpTbl
        SET     $8,0            % flags
        LDA     $9,S_UNK        % mnemonic ptr
1H      LDO     $10,$7,0
        CMP     $255,$10,#FF
        BZ      $255,2F
        CMP     $255,$10,$2
        BZ      $255,FoundOp
        ADD     $7,$7,24
        JMP     1B
FoundOp LDO     $8,$7,8
        LDO     $9,$7,16

2H      SET     $255,$9
        TRAP    0,Fputs,StdOut

        % Format based on flags ($8)
        CMP     $255,$8,3
        BZ      $255,FmtTrap
        % Print $X,
        LDA     $255,Dol
        TRAP    0,Fputs,StdOut
        SET     $11,$3
        PUSHJ   $10,PrintUInt
        LDA     $255,Com
        TRAP    0,Fputs,StdOut

        CMP     $255,$8,2
        BZ      $255,FmtWyde
        % Print $Y,
        LDA     $255,Dol
        TRAP    0,Fputs,StdOut
        SET     $11,$4
        PUSHJ   $10,PrintUInt
        LDA     $255,Com
        TRAP    0,Fputs,StdOut

        BNZ     $8,FmtImmZ
        % Register Z
        LDA     $255,Dol
        TRAP    0,Fputs,StdOut
FmtImmZ SET     $11,$5
        PUSHJ   $10,PrintUInt
        PUT     rJ,$1
        POP     0,0

FmtWyde SET     $11,$6
        PUSHJ   $10,PrintUInt
        PUT     rJ,$1
        POP     0,0

FmtTrap SET     $11,$3
        PUSHJ   $10,PrintUInt
        LDA     $255,Com
        TRAP    0,Fputs,StdOut
        SET     $11,$4
        PUSHJ   $10,PrintUInt
        LDA     $255,Com
        TRAP    0,Fputs,StdOut
        SET     $11,$5
        PUSHJ   $10,PrintUInt
        PUT     rJ,$1
        POP     0,0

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
