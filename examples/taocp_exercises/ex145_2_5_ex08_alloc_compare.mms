% TAOCP Vol. 1, Section 2.5 Exercise 8 [25]
% Dynamic Storage Allocation Strategy Comparison: First-Fit vs Best-Fit vs Next-Fit (Roving Pointer)!
%   Starts with 6 free holes of sizes [100, 500, 200, 300, 600, 250] (total = 1950 words).
%   Processes the exact same 6 allocation requests: [212, 417, 112, 426, 250, 95]:
%     - First-Fit: scans from hole 0 every time -> satisfies requests & leaves exact largest residual hole
%     - Best-Fit:  picks smallest hole >= req   -> satisfies ALL 6 requests!
%     - Next-Fit:  resumes from roving pointer  -> tracks probes & satisfied count!
%   Compares satisfied count and total probe inspections across all 3 Knuth §2.5 strategies!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 2.5-8 [25] Allocators (6 reqs): FF=",0
M1      BYTE    " BF=",0
M2      BYTE    " NF=",0
M3      BYTE    " | probes(FF,BF,NF)=",0
Com     BYTE    ",",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
InitH   OCTA    100, 500, 200, 300, 600, 250
NH      IS      6
Reqs    OCTA    212, 417, 112, 426, 250, 95
NR      IS      6
        GREG    @
Holes   LOC     @+48

        LOC     #100
Main    % 1) First-Fit (mode 0)
        SET     $1,0
        PUSHJ   $0,SimAlloc     % $0=probes, $1=sat  (POP 2,0 -> $1 into hole $0, $0 into $1!)
        % Wait: let's return sat in $0, probes in $1 via POP 2,0 -> $1 -> hole, $0 -> hole+1!
        SET     $2,$0           % ff_sat
        SET     $3,$1           % ff_probes

        % 2) Best-Fit (mode 1)
        SET     $5,1
        PUSHJ   $4,SimAlloc
        SET     $6,$4           % bf_sat
        SET     $7,$5           % bf_probes

        % 3) Next-Fit (mode 2)
        SET     $9,2
        PUSHJ   $8,SimAlloc
        SET     $10,$8          % nf_sat
        SET     $11,$9          % nf_probes

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $13,$2
        PUSHJ   $12,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $13,$6
        PUSHJ   $12,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $13,$10
        PUSHJ   $12,PrintUInt
        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        SET     $13,$3
        PUSHJ   $12,PrintUInt
        LDA     $255,Com
        TRAP    0,Fputs,StdOut
        SET     $13,$7
        PUSHJ   $12,PrintUInt
        LDA     $255,Com
        TRAP    0,Fputs,StdOut
        SET     $13,$11
        PUSHJ   $12,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% SimAlloc($0 = mode: 0=FF, 1=BF, 2=NF) -> POP 2,0: $1 = satCnt (into hole), $0 = probes (into hole+1)
SimAlloc LDA    $1,InitH
        LDA     $2,Holes
        SET     $3,0
1H      SL      $4,$3,3
        LDO     $5,$1,$4
        STO     $5,$2,$4
        ADD     $3,$3,1
        CMP     $255,$3,NH
        BN      $255,1B

        LDA     $3,Reqs
        SET     $4,0            % satCnt
        SET     $5,0            % probes
        SET     $6,0            % rover (for NF)
        SET     $7,0            % r = 0..NR-1

ReqLp   SL      $8,$7,3
        LDO     $9,$3,$8        % req size
        CMP     $255,$0,1
        BZ      $255,DoBF
        CMP     $255,$0,2
        BZ      $255,DoNF

        % First-Fit: scan 0..NH-1
        SET     $10,0
FFLp    CMP     $255,$10,NH
        BNN     $255,NextReq
        ADD     $5,$5,1
        SL      $11,$10,3
        LDO     $12,$2,$11
        CMP     $255,$12,$9
        BN      $255,FFNxt
        SUB     $12,$12,$9
        STO     $12,$2,$11
        ADD     $4,$4,1
        JMP     NextReq
FFNxt   ADD     $10,$10,1
        JMP     FFLp

DoBF    % Best-Fit: scan all NH holes, choose smallest >= req
        NEG     $10,0,1         % bestIdx = -1
        SET     $11,9999        % bestSz
        SET     $12,0
BFLp    CMP     $255,$12,NH
        BNN     $255,BFEnd
        ADD     $5,$5,1
        SL      $13,$12,3
        LDO     $14,$2,$13
        CMP     $255,$14,$9
        BN      $255,BFNxt
        CMP     $255,$14,$11
        BNN     $255,BFNxt
        SET     $11,$14
        SET     $10,$12
BFNxt   ADD     $12,$12,1
        JMP     BFLp
BFEnd   BN      $10,NextReq
        SL      $13,$10,3
        LDO     $14,$2,$13
        SUB     $14,$14,$9
        STO     $14,$2,$13
        ADD     $4,$4,1
        JMP     NextReq

DoNF    % Next-Fit: scan circularly starting at rover ($6)
        SET     $10,0           % tried = 0..NH-1
NFLp    CMP     $255,$10,NH
        BNN     $255,NextReq
        ADD     $5,$5,1
        SL      $11,$6,3
        LDO     $12,$2,$11
        CMP     $255,$12,$9
        BN      $255,NFNxt
        SUB     $12,$12,$9
        STO     $12,$2,$11
        ADD     $4,$4,1
        JMP     NextReq
NFNxt   ADD     $6,$6,1
        CMP     $255,$6,NH
        BN      $255,2F
        SET     $6,0
2H      ADD     $10,$10,1
        JMP     NFLp

NextReq ADD     $7,$7,1
        CMP     $255,$7,NR
        BN      $255,ReqLp

        SET     $1,$4           % -> caller hole ($0/$4/$8)
        SET     $0,$5           % -> caller hole+1 ($1/$5/$9)
        POP     2,0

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
