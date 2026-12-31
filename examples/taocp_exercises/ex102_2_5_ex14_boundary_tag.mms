% TAOCP Vol. 1, Section 2.5 Exercise 14 / Knuth Boundary-Tag Allocator [28]
% First-Fit Dynamic Memory Allocator with Boundary Tags & O(1) Left+Right Coalescing!
%   Arena = 256 words (guarded by allocated sentinel header/footer at word 0 & word 255).
%   Each block stores identical header & footer tag = (size << 1) | allocatedBit.
%   Allocates 3 blocks A(32), B(48), C(40), frees A then C, then frees middle block B ->
%   proves O(1) simultaneous LEFT + RIGHT coalescing merges all 254 usable words back into 1 block!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 2.5-14 [28] Boundary-Tag Coalesce: peak_free_blks=",0
M1      BYTE    ", final_blks=",0
M2      BYTE    ", final_free_words=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
        GREG    @
% Arena of 256 octas (word indices 0..255):
%   word 0   = sentinel allocated tag (size=1, alloc=1 -> tag=3)
%   word 1..254 = 1 initial free block of 254 words (hdr at 1, ftr at 254, tag = 254<<1 = 508)
%   word 255 = sentinel allocated tag (size=1, alloc=1 -> tag=3)
Arena   LOC     @+2048

        LOC     #100
Main    LDA     $0,Arena
        % Init sentinels and 1 free block [1..254] (size=254)
        SET     $1,3            % (1 << 1) | 1
        STO     $1,$0,0         % Arena[0] = sentinel
        SET     $2,255
        SL      $2,$2,3
        STO     $1,$0,$2        % Arena[255] = sentinel
        SET     $3,508          % (254 << 1) | 0 (free!)
        STO     $3,$0,8         % Arena[1] = header
        SET     $2,254
        SL      $2,$2,3
        STO     $3,$0,$2        % Arena[254] = footer

        % Alloc A(32), B(48), C(40) -> returns word index of each block header
        SET     $2,32
        PUSHJ   $1,BtAlloc      % $1 = ptrA (word 1)
        SET     $3,48
        PUSHJ   $2,BtAlloc      % $2 = ptrB (word 33)
        SET     $4,40
        PUSHJ   $3,BtAlloc      % $3 = ptrC (word 81)

        % Free A (left island) and C (coalesces right with remaining tail [121..254]!)
        SET     $5,$1
        PUSHJ   $4,BtFree
        SET     $5,$3
        PUSHJ   $4,BtFree

        % Count free blocks right now (should be 2: A and C+tail!)
        PUSHJ   $4,CountFree    % $4 = freeBlocks (2), $5 = freeWords (caller+1) -> return 1 value
        SET     $6,$4           % save peak_free_blks = 2

        % Now free middle block B -> O(1) BOTH left (A) AND right (C+tail) coalescing!
        SET     $8,$2
        PUSHJ   $7,BtFree

        PUSHJ   $7,CountFree    % $7 = final_blks = 1
        LDO     $8,$0,8         % Arena[1] header tag
        SRU     $8,$8,1         % final_free_words = 254!

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $10,$6
        PUSHJ   $9,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $10,$7
        PUSHJ   $9,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $10,$8
        PUSHJ   $9,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% BtAlloc($0 = reqWords >= 4) -> $0 = word index of allocated block
BtAlloc LDA     $1,Arena
        SET     $2,1            % cur word index = 1
1H      CMP     $255,$2,255
        BNN     $255,FailA
        SL      $3,$2,3
        LDO     $4,$1,$3        % tag
        AND     $5,$4,1         % alloc bit
        SRU     $6,$4,1         % blkSize
        BNZ     $5,NextA
        CMP     $255,$6,$0
        BN      $255,NextA
        % Found fit! Split if blkSize - req >= 4
        SUB     $7,$6,$0        % rem
        CMP     $255,$7,4
        BN      $255,UseAll
        % Allocated portion: [cur .. cur+req-1]
        SLU     $8,$0,1
        OR      $8,$8,1         % (req << 1) | 1
        STO     $8,$1,$3        % header
        ADD     $9,$2,$0
        SUB     $10,$9,1
        SL      $10,$10,3
        STO     $8,$1,$10       % footer
        % Remainder free portion: [cur+req .. cur+blkSize-1]
        SLU     $11,$7,1        % (rem << 1) | 0
        SL      $12,$9,3
        STO     $11,$1,$12      % rem header
        ADD     $13,$2,$6
        SUB     $13,$13,1
        SL      $13,$13,3
        STO     $11,$1,$13      % rem footer
        SET     $0,$2
        POP     1,0
UseAll  OR      $8,$4,1
        STO     $8,$1,$3
        ADD     $13,$2,$6
        SUB     $13,$13,1
        SL      $13,$13,3
        STO     $8,$1,$13
        SET     $0,$2
        POP     1,0
NextA   ADD     $2,$2,$6
        JMP     1B
FailA   SET     $0,0
        POP     1,0

% BtFree($0 = blk word index): O(1) Left + Right Boundary-Tag Coalescing!
BtFree  LDA     $1,Arena
        SL      $2,$0,3
        LDO     $3,$1,$2
        SRU     $4,$3,1         % sz = cur block size
        SET     $5,$0           % start = blk

        % Check RIGHT neighbor at (start + sz)
        ADD     $6,$5,$4
        SL      $7,$6,3
        LDO     $8,$1,$7        % right header tag
        AND     $255,$8,1
        BNZ     $255,ChkLeft    % right is allocated
        SRU     $9,$8,1
        ADD     $4,$4,$9        % coalesce right: sz += rightSz!

ChkLeft % Check LEFT neighbor's footer at (start - 1)
        SUB     $6,$5,1
        SL      $7,$6,3
        LDO     $8,$1,$7        % left footer tag
        AND     $255,$8,1
        BNZ     $255,WriteFree  % left is allocated (or sentinel!)
        SRU     $9,$8,1
        SUB     $5,$5,$9        % start -= leftSz
        ADD     $4,$4,$9        % sz += leftSz!

WriteFree SLU   $10,$4,1        % (sz << 1) | 0
        SL      $11,$5,3
        STO     $10,$1,$11      % new header at start
        ADD     $12,$5,$4
        SUB     $12,$12,1
        SL      $12,$12,3
        STO     $10,$1,$12      % new footer at start + sz - 1
        POP     0,0

% CountFree() -> $0 = number of free blocks in Arena
CountFree LDA   $1,Arena
        SET     $2,1
        SET     $0,0
1H      CMP     $255,$2,255
        BNN     $255,2F
        SL      $3,$2,3
        LDO     $4,$1,$3
        AND     $5,$4,1
        SRU     $6,$4,1
        BNZ     $5,3F
        ADD     $0,$0,1
3H      ADD     $2,$2,$6
        JMP     1B
2H      POP     1,0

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
