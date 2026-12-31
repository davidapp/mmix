% TAOCP Vol. 1, Section 2.3.5 - Algorithm E (Mark-and-Sweep Garbage Collection)
% Heap of 10 cons-cell objects (each 24 bytes: [0]=LEFT, [8]=RIGHT, [16]=MARK):
%   Live from Root(0): 0 -> (1, 3), 1 -> (2, 0) [live cycle!], 2 -> (0, 3), 3 -> (-1, -1)
%   Unreachable garbage (6 nodes): 4, 5, 6 <-> 7 (cyclic garbage!), 8 -> 9, 9 -> -1
% Verifies Mark-and-Sweep cleanly handles both live and dead cycles:
%   live(marked)=4, swept(reclaimed)=6!

LEFT    IS      0
RIGHT   IS      8
MARK    IS      16
NSZ     IS      24
NOBJ    IS      10

        LOC     Data_Segment
        GREG    @
% 10 heap objects (child indices 0..9, or -1 = NULL)
Heap    OCTA    1,3,0           % 0 (Root): -> 1, 3
        OCTA    2,0,0           % 1: -> 2, 0 (live cycle!)
        OCTA    0,3,0           % 2: -> 0, 3
        OCTA    -1,-1,0         % 3: leaf (live)
        OCTA    -1,-1,0         % 4: dead leaf
        OCTA    4,-1,0          % 5: dead -> 4
        OCTA    7,-1,0          % 6: dead cycle 6 <-> 7!
        OCTA    6,-1,0          % 7: dead cycle 7 <-> 6!
        OCTA    9,-1,0          % 8: dead -> 9
        OCTA    -1,-1,0         % 9: dead leaf
        GREG    @
MarkStk LOC     @+128           % explicit mark stack
S1      BYTE    "2.3.5E Mark-Sweep GC (10 objs, w/ cycles): live=",0
S2      BYTE    ", swept=",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $0,Heap
        LDA     $1,MarkStk      % sp
        SET     $2,$1           % stackBase

        % --- Phase 1: Mark reachable subgraph from Root = 0 ---
        SET     $255,0; STO $255,$1,0; ADDU $1,$1,8   % push Root(0)
MarkLp  CMP     $255,$1,$2
        BZ      $255,Sweep
        SUBU    $1,$1,8
        LDO     $3,$1,0         % pop node idx
        BN      $3,MarkLp       % NULL (-1)
        MUL     $4,$3,NSZ
        ADDU    $4,$0,$4        % &Heap[idx]
        LDO     $5,$4,MARK
        BNZ     $5,MarkLp       % already marked -> breaks cycles!
        SET     $255,1; STO $255,$4,MARK
        % Push LEFT and RIGHT children onto mark stack
        LDO     $6,$4,LEFT
        BN      $6,1F
        STO     $6,$1,0; ADDU $1,$1,8
1H      LDO     $6,$4,RIGHT
        BN      $6,MarkLp
        STO     $6,$1,0; ADDU $1,$1,8
        JMP     MarkLp

        % --- Phase 2: Sweep all NOBJ heap slots, count live vs swept ---
Sweep   SET     $3,0            % idx = 0..9
        SET     $7,0            % liveCount
        SET     $8,0            % sweptCount
SwLp    MUL     $4,$3,NSZ; ADDU $4,$0,$4
        LDO     $5,$4,MARK
        BZ      $5,IsDead
        ADDU    $7,$7,1
        SET     $255,0; STO $255,$4,MARK   % clear mark bit for next GC cycle
        JMP     SwNxt
IsDead  ADDU    $8,$8,1
        NEG     $255,0,1; STO $255,$4,LEFT; STO $255,$4,RIGHT   % reclaim!
SwNxt   ADDU    $3,$3,1
        CMP     $255,$3,NOBJ
        PBN     $255,SwLp

        LDA     $255,S1; TRAP 0,Fputs,StdOut
        SET     $10,$7; PUSHJ $9,PrintUInt
        LDA     $255,S2; TRAP 0,Fputs,StdOut
        SET     $10,$8; PUSHJ $9,PrintUInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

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
