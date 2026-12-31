% TAOCP Vol. 2, Section 3.4.2 Algorithm S / Exercise 8 [22]
% Knuth Selection Sampling Algorithm S (Uniform n-of-N Subset in Strictly Sorted Order):
%   Selects n = 5 records uniformly at random from N = 20 items {1..20} in a single sequential pass:
%     At record t+1 (having selected m so far): select with probability (n - m) / (N - t)!
%   Runs 1 sample to display a strictly sorted 5-subset, then runs 1000 trials verifying every
%   single trial selects exactly 5 strictly-increasing items and counts min/max item inclusion!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 3.4.2-8 [22] Alg S Sample(5/20): [",0
M1      BYTE    "] | 1000 trials ok=",0
M2      BYTE    ", avg_cnt=",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NPop    IS      20
NSamp   IS      5
LcgA    OCTA    #5851F42D4C957F2D
LcgC    OCTA    #14057B7EF767814F
Seed    OCTA    161803398
        GREG    @
Pick    LOC     @+48
Freq    LOC     @+168           % Freq[1..20]

        LOC     #100
Main    % 1) Single Algorithm S sample (n=5 from N=20)
        PUSHJ   $0,AlgS         % fills Pick[0..4], returns count=5
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDA     $1,Pick
        SET     $2,0
1H      BZ      $2,2F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
2H      SL      $3,$2,3
        LDO     $5,$1,$3
        PUSHJ   $4,PrintUInt
        ADD     $2,$2,1
        CMP     $255,$2,NSamp
        BN      $255,1B

        % 2) Run 1000 trials, verifying size==5 & strictly increasing & tallying Freq[1..20]
        LDA     $2,Freq
        SET     $3,0
        SET     $4,0
3H      SL      $5,$3,3
        STO     $4,$2,$5
        ADD     $3,$3,1
        CMP     $255,$3,21
        BN      $255,3B

        SET     $3,0            % trial = 0..999
        SET     $4,0            % okTrials
        SET     $5,1000
TrLp    PUSHJ   $6,AlgS
        CMP     $255,$6,NSamp
        BNZ     $255,TrNxt
        SET     $7,1            % strictly increasing check
        SET     $8,0            % prev = 0
        SET     $9,0
4H      SL      $10,$9,3
        LDO     $11,$1,$10
        CMP     $255,$11,$8
        BP      $255,5F
        SET     $7,0
5H      SET     $8,$11
        SL      $12,$11,3
        LDO     $13,$2,$12
        ADD     $13,$13,1
        STO     $13,$2,$12
        ADD     $9,$9,1
        CMP     $255,$9,NSamp
        BN      $255,4B
        ADD     $4,$4,$7
TrNxt   ADD     $3,$3,1
        CMP     $255,$3,$5
        BN      $255,TrLp

        % Total picks across 20 items = 5000 -> average per item = 5000/20 = 250!
        SET     $6,0
        SET     $7,1
6H      SL      $8,$7,3
        LDO     $9,$2,$8
        ADD     $6,$6,$9
        ADD     $7,$7,1
        CMP     $255,$7,NPop
        BNP     $255,6B
        DIV     $6,$6,NPop      % 250!

        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $8,$4
        PUSHJ   $7,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $8,$6
        PUSHJ   $7,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% AlgS() -> $0 = m (5), fills Pick[0..4] with sorted 1..20
AlgS    GET     $0,rJ           % preserved below PUSHJ $4!
        LDA     $1,Pick
        SET     $2,0            % t = 0..19 (records seen)
        SET     $3,0            % m = 0..4  (records selected)
1H      CMP     $255,$3,NSamp
        BNN     $255,2F
        PUSHJ   $4,NextRand
        SRU     $4,$4,32
        SET     $5,NPop
        SUB     $5,$5,$2        % N - t
        DIVU    $6,$4,$5
        GET     $6,rR           % u in [0, N-t-1]
        SET     $7,NSamp
        SUB     $7,$7,$3        % n - m
        CMP     $255,$6,$7
        BNN     $255,3F         % reject if u >= n - m
        % Select record t+1!
        ADD     $8,$2,1
        SL      $9,$3,3
        STO     $8,$1,$9
        ADD     $3,$3,1
3H      ADD     $2,$2,1
        JMP     1B
2H      PUT     rJ,$0
        SET     $0,$3
        POP     1,0

NextRand LDO    $0,Seed
        LDO     $1,LcgA
        LDO     $2,LcgC
        MULU    $0,$0,$1
        ADDU    $0,$0,$2
        STO     $0,Seed
        POP     1,0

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
