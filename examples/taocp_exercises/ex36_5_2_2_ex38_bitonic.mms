% TAOCP Vol. 3, Section 5.3.4 Exercise 10 / Batcher Bitonic Sorting Network [22]
% Oblivious 16-Wire Bitonic Sorting Network (80 fixed compare-exchange stages,
% zero data-dependent control flow using MMIX conditional CSN/CSP!).
% Sorts Knuth's 16 TAOCP keys -> 61 87 154 ... 897 908.

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 5.3.4-10 [22] Bitonic Network (16-wire):",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Keys    OCTA    503,87,512,61,908,170,897,275,653,426,154,509,612,677,765,703
N       IS      16

        LOC     #100
Main    LDA     $0,Keys
        % for k = 2, 4, 8, 16:
        %   for j = k/2, k/4, ..., 1:
        %     for i = 0..15:
        %       ixj = i ^ j; if ixj > i:
        %         dir = ((i & k) == 0) ? asc : desc
        %         compare-exchange(Keys[i], Keys[ixj], dir)
        SET     $1,2            % k = 2
LoopK   CMP     $255,$1,N
        BP      $255,Done
        SR      $2,$1,1         % j = k >> 1
LoopJ   BZ      $2,NextK
        SET     $3,0            % i = 0..15
LoopI   CMP     $255,$3,N
        BNN     $255,NextJ
        XOR     $4,$3,$2        % ixj = i ^ j
        CMP     $255,$4,$3
        BNP     $255,NextI      % process each pair once (ixj > i)
        SL      $5,$3,3
        LDO     $6,$0,$5        % a = Keys[i]
        SL      $7,$4,3
        LDO     $8,$0,$7        % b = Keys[ixj]
        % Branchless min/max via CMP + CSP/CSN
        CMP     $9,$6,$8        % $9 > 0 iff a > b
        SET     $10,$6          % mn = a
        SET     $11,$8          % mx = b
        CSP     $10,$9,$8       % if a > b: mn = b
        CSP     $11,$9,$6       % if a > b: mx = a
        AND     $255,$3,$1      % (i & k) == 0 -> ascending (mn, mx), else descending (mx, mn)
        BNZ     $255,Desc
        STO     $10,$0,$5
        STO     $11,$0,$7
        JMP     NextI
Desc    STO     $11,$0,$5
        STO     $10,$0,$7
NextI   ADD     $3,$3,1
        JMP     LoopI
NextJ   SR      $2,$2,1
        JMP     LoopJ
NextK   SL      $1,$1,1
        JMP     LoopK

Done    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $1,0
1H      LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SL      $2,$1,3
        LDO     $4,$0,$2
        PUSHJ   $3,PrintUInt
        ADD     $1,$1,1
        CMP     $255,$1,N
        BN      $255,1B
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
