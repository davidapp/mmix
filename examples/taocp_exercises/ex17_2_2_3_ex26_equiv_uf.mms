% TAOCP Vol. 1, Section 2.2.3 Exercise 26 / Section 2.3.3 [25]
% Equivalence Relations via Disjoint-Set Forest (Union-Find with Path Compression & Rank).
% Processes equivalence pairs over elements 1..10:
%   (1,3), (3,4), (2,4), (5,7), (6,7), (8,9), (9,10)
% Produces 3 equivalence classes: {1,2,3,4}, {5,6,7}, {8,9,10}; verifies Same(1,2)=1, Same(1,5)=0.

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 2.2.3-26 [25] Union-Find: classes=",0
Mid1    BYTE    ", Same(1,2)=",0
Mid2    BYTE    ", Same(1,5)=",0
Mid3    BYTE    ", Same(8,10)=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Pairs   OCTA    1,3, 3,4, 2,4, 5,7, 6,7, 8,9, 9,10
NPairs  IS      7
        GREG    @
Parent  LOC     @+96            % Parent[1..10]
Rank    LOC     @+96            % Rank[1..10]

        LOC     #100
Main    % Initialize Parent[i] = i, Rank[i] = 0 for i=1..10
        LDA     $0,Parent
        LDA     $1,Rank
        SET     $2,1
        SET     $3,0
1H      SL      $4,$2,3
        STO     $2,$0,$4
        STO     $3,$1,$4
        ADD     $2,$2,1
        CMP     $255,$2,10
        BNP     $255,1B

        % Apply 7 union operations
        LDA     $0,Pairs
        SET     $1,0
2H      SL      $2,$1,4         % 16 bytes per pair
        LDO     $4,$0,$2
        ADD     $2,$2,8
        LDO     $5,$0,$2
        PUSHJ   $3,Union
        ADD     $1,$1,1
        CMP     $255,$1,NPairs
        BN      $255,2B

        % Count distinct roots (classes)
        SET     $0,0            % class count
        SET     $1,1
3H      SET     $3,$1
        PUSHJ   $2,Find
        CMP     $255,$2,$1
        BNZ     $255,4F
        ADD     $0,$0,1
4H      ADD     $1,$1,1
        CMP     $255,$1,10
        BNP     $255,3B

        % Queries: Same(1,2), Same(1,5), Same(8,10)
        SET     $2,1
        PUSHJ   $1,Find
        SET     $3,2
        PUSHJ   $2,Find
        CMP     $1,$1,$2
        ZSZ     $1,$1,1         % $1 = Same(1,2)

        SET     $3,1
        PUSHJ   $2,Find
        SET     $4,5
        PUSHJ   $3,Find
        CMP     $2,$2,$3
        ZSZ     $2,$2,1         % $2 = Same(1,5)

        SET     $4,8
        PUSHJ   $3,Find
        SET     $5,10
        PUSHJ   $4,Find
        CMP     $3,$3,$4
        ZSZ     $3,$3,1         % $3 = Same(8,10)

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $5,$0
        PUSHJ   $4,PrintUInt
        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        SET     $5,$1
        PUSHJ   $4,PrintUInt
        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        SET     $5,$2
        PUSHJ   $4,PrintUInt
        LDA     $255,Mid3
        TRAP    0,Fputs,StdOut
        SET     $5,$3
        PUSHJ   $4,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% Find($0 = x) -> $0 = root with full path compression
Find    LDA     $1,Parent
        SET     $2,$0           % r = x
1H      SL      $3,$2,3
        LDO     $4,$1,$3        % p = Parent[r]
        CMP     $255,$4,$2
        BZ      $255,2F
        SET     $2,$4
        JMP     1B
2H      % Compress path from x to r
        SET     $5,$0
3H      CMP     $255,$5,$2
        BZ      $255,4F
        SL      $3,$5,3
        LDO     $4,$1,$3
        STO     $2,$1,$3        % Parent[cur] = r
        SET     $5,$4
        JMP     3B
4H      SET     $0,$2
        POP     1,0

% Union($0 = a, $1 = b)
Union   GET     $2,rJ
        SET     $4,$0
        PUSHJ   $3,Find         % $3 = ra
        SET     $5,$1
        PUSHJ   $4,Find         % $4 = rb
        CMP     $255,$3,$4
        BZ      $255,UDone
        LDA     $5,Parent
        LDA     $6,Rank
        SL      $7,$3,3
        SL      $8,$4,3
        LDO     $9,$6,$7        % rank[ra]
        LDO     $10,$6,$8       % rank[rb]
        CMP     $255,$9,$10
        BN      $255,1F
        STO     $3,$5,$8        % Parent[rb] = ra
        BNZ     $255,UDone
        ADD     $9,$9,1
        STO     $9,$6,$7        % rank[ra]++
        JMP     UDone
1H      STO     $4,$5,$7        % Parent[ra] = rb
UDone   PUT     rJ,$2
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
