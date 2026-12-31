% TAOCP Vol. 3, Section 6.4 - Program L (Linear Probing Hash Table)
% Open addressing with Knuth's exact Algorithm 6.4L (M = 19 prime slots,
% h(K) = K mod 19, downward linear probe i <- (i - 1) mod M on collision).
% Inserts all 16 TAOCP Chapter 5 keys, verifies all 16 are found, checks miss(500).

        LOC     Data_Segment
        GREG    @
M       IS      19              % prime table size
N       IS      16
Keys    OCTA    503,87,512,61,908,170,897,275,653,426,154,509,612,677,765,703
        GREG    @
Table   LOC     @+152           % 19 octas (0 = empty slot)
        GREG    @
Lbl1    BYTE    "6.4L Hash(M=19) inserted=16, found=",0
Lbl2    BYTE    "/16, miss(500)=",0
Lbl3    BYTE    ", totalProbes=",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $0,Keys
        LDA     $1,Table
        SET     $2,0            % total insert probes
        SET     $3,0            % k = 0..15

InsLp   SLU     $4,$3,3
        LDO     $6,$0,$4        % key
        SET     $7,$1           % Table base
        PUSHJ   $5,HashInsert   % returns probe count in $5
        ADDU    $2,$2,$5
        ADDU    $3,$3,1
        CMP     $255,$3,N
        PBN     $255,InsLp

        % Verify every inserted key is found!
        SET     $4,0            % foundCount = 0
        SET     $3,0
VerLp   SLU     $5,$3,3
        LDO     $7,$0,$5        % key
        SET     $8,$1           % Table
        PUSHJ   $6,HashFind     % returns slot index >= 0 or -1
        BN      $6,1F
        ADDU    $4,$4,1
1H      ADDU    $3,$3,1
        CMP     $255,$3,N
        PBN     $255,VerLp

        % Probe absent key 500 (must return -1)
        SET     $7,500
        SET     $8,$1
        PUSHJ   $6,HashFind     % $6 = -1

        LDA     $255,Lbl1; TRAP 0,Fputs,StdOut
        SET     $8,$4; PUSHJ $7,PrintInt
        LDA     $255,Lbl2; TRAP 0,Fputs,StdOut
        SET     $8,$6; PUSHJ $7,PrintInt
        LDA     $255,Lbl3; TRAP 0,Fputs,StdOut
        SET     $8,$2; PUSHJ $7,PrintInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% --- TAOCP Algorithm 6.4L Insert: HashInsert($0=key, $1=table) -> probes in $0 ---
HashInsert PUT  rD,0
        DIVU    $2,$0,M         % L1: i <- h(K) = K mod M
        GET     $2,rR
        SET     $3,0            % probes = 0
L2      ADDU    $3,$3,1
        SLU     $4,$2,3
        LDO     $5,$1,$4        % KEY[i]
        BZ      $5,L4           % empty slot -> insert!
        CMP     $255,$5,$0      % already present?
        BZ      $255,LDone
        % L3: i <- i - 1; if i < 0 then i <- M - 1
        SUB     $2,$2,1
        PBNN    $2,L2
        SET     $2,M-1
        JMP     L2
L4      STO     $0,$1,$4        % KEY[i] <- key
LDone   SET     $0,$3
        POP     1,0

% --- TAOCP Algorithm 6.4L Find: HashFind($0=key, $1=table) -> slot index or -1 ---
HashFind PUT    rD,0
        DIVU    $2,$0,M
        GET     $2,rR
F2      SLU     $4,$2,3
        LDO     $5,$1,$4
        BZ      $5,FMiss        % empty slot terminates probe chain
        CMP     $255,$5,$0
        BZ      $255,FHit
        SUB     $2,$2,1
        PBNN    $2,F2
        SET     $2,M-1
        JMP     F2
FHit    SET     $0,$2
        POP     1,0
FMiss   NEG     $0,0,1
        POP     1,0

PrintInt PUT    rD,0
        LDA     $1,NumBuf+30
        SET     $2,0; STBU $2,$1,1
        SET     $4,0
        PBNN    $0,1F
        SET     $4,1
        NEG     $0,0,$0
1H      DIVU    $0,$0,10
        GET     $3,rR; ADDU $3,$3,'0'
        STBU    $3,$1,0; SUBU $1,$1,1
        PBNZ    $0,1B
        BZ      $4,2F
        SET     $3,'-'
        STBU    $3,$1,0; SUBU $1,$1,1
2H      ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
