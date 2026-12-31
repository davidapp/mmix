% TAOCP Vol. 3, Section 6.4 - Program D (Open Addressing with Double Hashing)
% Knuth's Algorithm 6.4D: M = 19, h1(K) = K mod 19, secondary step c = 1 + (K mod 17),
% probing i <- (i - c) mod M to eliminate primary clustering.
% Inserts Knuth's 16 Chapter 5 keys, verifies 16/16 found & miss(500)=-1, probes=31.

        LOC     Data_Segment
        GREG    @
M       IS      19
M2      IS      17
N       IS      16
Keys    OCTA    503,87,512,61,908,170,897,275,653,426,154,509,612,677,765,703
        GREG    @
Table   LOC     @+152           % 19 octas
        GREG    @
Lbl1    BYTE    "6.4D DoubleHash(M=19) found=",0
Lbl2    BYTE    "/16, miss(500)=",0
Lbl3    BYTE    ", totalProbes=",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $0,Keys
        LDA     $1,Table
        SET     $2,0            % totalProbes
        SET     $3,0
InsLp   SLU     $4,$3,3
        LDO     $6,$0,$4; SET $7,$1
        PUSHJ   $5,DHashIns
        ADDU    $2,$2,$5
        ADDU    $3,$3,1
        CMP     $255,$3,N
        PBN     $255,InsLp

        SET     $4,0            % foundCount
        SET     $3,0
VerLp   SLU     $5,$3,3
        LDO     $7,$0,$5; SET $8,$1
        PUSHJ   $6,DHashFind
        BN      $6,1F
        ADDU    $4,$4,1
1H      ADDU    $3,$3,1
        CMP     $255,$3,N
        PBN     $255,VerLp

        SET     $7,500; SET $8,$1
        PUSHJ   $6,DHashFind

        LDA     $255,Lbl1; TRAP 0,Fputs,StdOut
        SET     $8,$4; PUSHJ $7,PrintInt
        LDA     $255,Lbl2; TRAP 0,Fputs,StdOut
        SET     $8,$6; PUSHJ $7,PrintInt
        LDA     $255,Lbl3; TRAP 0,Fputs,StdOut
        SET     $8,$2; PUSHJ $7,PrintInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% --- TAOCP Algorithm 6.4D Insert: DHashIns($0=key, $1=table) -> probes in $0 ---
DHashIns PUT    rD,0
        DIVU    $2,$0,M; GET $2,rR      % D1: i = h1(K) = K mod 19
        DIVU    $3,$0,M2; GET $3,rR     % D3: c = 1 + (K mod 17)
        ADDU    $3,$3,1
        SET     $4,0                    % probes
D2      ADDU    $4,$4,1
        SLU     $5,$2,3
        LDO     $6,$1,$5
        BZ      $6,D6
        CMP     $255,$6,$0
        BZ      $255,DDone
        SUB     $2,$2,$3                % D4: i <- i - c; if i < 0 then i += M
        PBNN    $2,D2
        ADDU    $2,$2,M
        JMP     D2
D6      STO     $0,$1,$5
DDone   SET     $0,$4
        POP     1,0

DHashFind PUT   rD,0
        DIVU    $2,$0,M; GET $2,rR
        DIVU    $3,$0,M2; GET $3,rR
        ADDU    $3,$3,1
F2      SLU     $5,$2,3
        LDO     $6,$1,$5
        BZ      $6,FMiss
        CMP     $255,$6,$0
        BZ      $255,FHit
        SUB     $2,$2,$3
        PBNN    $2,F2
        ADDU    $2,$2,M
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
        SET     $4,1; NEG $0,0,$0
1H      DIVU    $0,$0,10
        GET     $3,rR; ADDU $3,$3,'0'
        STBU    $3,$1,0; SUBU $1,$1,1
        PBNZ    $0,1B
        BZ      $4,2F
        SET     $3,'-'; STBU $3,$1,0; SUBU $1,$1,1
2H      ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
