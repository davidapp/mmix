% TAOCP Vol. 3, Section 6.3 Algorithm P / Exercise 18 [25]
% PATRICIA Compressed Binary Radix Trie (Critical-Bit Skip + Single Key Comparison!):
%   Each node stores { KEY(0), BIT(8: critical bit index 7..0, -1 for sentinel), LEFT(16), RIGHT(24) }.
%   Upward pointers (child.BIT <= parent.BIT) are leaf threads!
%   Inserts 8 8-bit keys {20, 45, 72, 99, 130, 175, 210, 244} and verifies lookups:
%     Present: 20, 99, 175, 244 -> 1 1 1 1; Absent: 21, 100, 200 -> 0 0 0!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 6.3-18 [25] PATRICIA Trie lookup:",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
InsKeys OCTA    20,45,72,99,130,175,210,244
NIns    IS      8
QKeys   OCTA    20,99,175,244,21,100,200
NQ      IS      7
NextId  OCTA    1               % node 0 is sentinel head (BIT = 8 > all key bits 7..0? Wait: ascending bit 0..7!)
        GREG    @
% Use ascending bit index 0..7 (MSB=bit 0 = mask #80, LSB=bit 7 = mask #01), head sentinel BIT = -1!
% Node = 32 bytes: { KEY(0), BIT(8), LEFT(16), RIGHT(24) }
Nodes   LOC     @+512

        LOC     #100
Main    % Initialize head sentinel node 0: KEY=0, BIT=-1, LEFT=0, RIGHT=0
        LDA     $0,Nodes
        SET     $1,0
        STO     $1,$0,0
        NEG     $2,0,1
        STO     $2,$0,8         % BIT = -1
        STO     $1,$0,16        % LEFT = 0 (self-loop upward thread!)
        STO     $1,$0,24

        % Insert all 8 keys into PATRICIA trie
        LDA     $1,InsKeys
        SET     $2,0
1H      SL      $3,$2,3
        LDO     $5,$1,$3
        PUSHJ   $4,PatIns
        ADD     $2,$2,1
        CMP     $255,$2,NIns
        BN      $255,1B

        % Run 7 lookups
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDA     $1,QKeys
        SET     $2,0
2H      SL      $3,$2,3
        LDO     $5,$1,$3
        PUSHJ   $4,PatFind      % returns 1 if found else 0
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $6,$4
        PUSHJ   $5,PrintUInt
        ADD     $2,$2,1
        CMP     $255,$2,NQ
        BN      $255,2B

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% GetBit($0 = key, $1 = bitIdx 0..7 where 0=MSB #80): returns $0 in {0, 1}
GetBit  SET     $2,7
        SUB     $2,$2,$1
        SRU     $0,$0,$2
        AND     $0,$0,1
        POP     1,0

% PatSearch($0 = key) -> $0 = candidate node id reached by following critical bits downward
PatSearch GET   $1,rJ
        LDA     $2,Nodes
        SET     $3,0            % p = head (0)
        LDO     $4,$2,16        % x = head.LEFT
1H      SL      $5,$3,5
        ADD     $5,$5,8
        LDO     $6,$2,$5        % p.BIT
        SL      $7,$4,5
        ADD     $7,$7,8
        LDO     $8,$2,$7        % x.BIT
        CMP     $255,$8,$6
        BNP     $255,2F         % x.BIT <= p.BIT -> upward thread reached!
        SET     $3,$4           % p = x
        SET     $10,$0
        SET     $11,$8
        PUSHJ   $9,GetBit
        SL      $7,$4,5
        BNZ     $9,GoR
        ADD     $7,$7,16
        LDO     $4,$2,$7        % x = x.LEFT
        JMP     1B
GoR     ADD     $7,$7,24
        LDO     $4,$2,$7        % x = x.RIGHT
        JMP     1B
2H      SET     $0,$4
        PUT     rJ,$1
        POP     1,0

% PatFind($0 = key) -> $0 = 1 if key present else 0
PatFind GET     $1,rJ
        SET     $3,$0
        PUSHJ   $2,PatSearch    % $2 = candidate node id
        LDA     $3,Nodes
        SL      $4,$2,5
        LDO     $5,$3,$4        % cand.KEY
        CMP     $255,$5,$0
        ZSZ     $0,$255,1
        PUT     rJ,$1
        POP     1,0

% PatIns($0 = key)
PatIns  GET     $1,rJ
        SET     $3,$0
        PUSHJ   $2,PatSearch    % $2 = closest node
        LDA     $3,Nodes
        SL      $4,$2,5
        LDO     $5,$3,$4        % closest.KEY
        CMP     $255,$5,$0
        BZ      $255,PIDone     % duplicate key

        % Find first differing bit index i in 0..7 (MSB first)
        SET     $6,0
DiffLp  SET     $8,$0
        SET     $9,$6
        PUSHJ   $7,GetBit       % bit(key, i)
        SET     $9,$5
        SET     $10,$6
        PUSHJ   $8,GetBit       % bit(closest, i)
        CMP     $255,$7,$8
        BNZ     $255,GotDiff
        ADD     $6,$6,1
        JMP     DiffLp

GotDiff % Walk down from head until child.BIT >= i OR child.BIT <= parent.BIT
        SET     $7,0            % p = head
        LDO     $8,$3,16        % x = head.LEFT
WalkI   SL      $9,$7,5
        ADD     $9,$9,8
        LDO     $10,$3,$9       % p.BIT
        SL      $11,$8,5
        ADD     $11,$11,8
        LDO     $12,$3,$11      % x.BIT
        CMP     $255,$12,$10
        BNP     $255,Attach     % upward thread
        CMP     $255,$12,$6
        BNN     $255,Attach     % x.BIT >= diffBit -> insert above x!
        SET     $7,$8           % p = x
        SET     $14,$0
        SET     $15,$12
        PUSHJ   $13,GetBit
        SL      $11,$8,5
        BNZ     $13,WGoR
        ADD     $11,$11,16
        LDO     $8,$3,$11
        JMP     WalkI
WGoR    ADD     $11,$11,24
        LDO     $8,$3,$11
        JMP     WalkI

Attach  % Allocate new node t
        LDO     $9,NextId
        ADD     $10,$9,1
        STO     $10,NextId
        SL      $11,$9,5
        STO     $0,$3,$11       % t.KEY = key
        ADD     $12,$11,8
        STO     $6,$3,$12       % t.BIT = diffBit
        % If bit(key, diffBit) == 1: t.LEFT = x, t.RIGHT = t; else t.LEFT = t, t.RIGHT = x
        SET     $14,$0
        SET     $15,$6
        PUSHJ   $13,GetBit
        ADD     $14,$11,16      % &t.LEFT
        ADD     $15,$11,24      % &t.RIGHT
        BNZ     $13,Bit1
        STO     $9,$3,$14       % t.LEFT = t
        STO     $8,$3,$15       % t.RIGHT = x
        JMP     LinkP
Bit1    STO     $8,$3,$14       % t.LEFT = x
        STO     $9,$3,$15       % t.RIGHT = t

LinkP   % Attach t as child of p ($7)
        BZ      $7,LinkHead
        SL      $12,$7,5
        ADD     $13,$12,8
        LDO     $14,$3,$13      % p.BIT
        SET     $16,$0
        SET     $17,$14
        PUSHJ   $15,GetBit
        BNZ     $15,LinkPR
        ADD     $12,$12,16
        STO     $9,$3,$12       % p.LEFT = t
        JMP     PIDone
LinkPR  ADD     $12,$12,24
        STO     $9,$3,$12       % p.RIGHT = t
        JMP     PIDone
LinkHead STO    $9,$3,16        % head.LEFT = t

PIDone  PUT     rJ,$1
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
