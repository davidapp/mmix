% TAOCP Vol. 1, Section 2.2.3 - Program T (Topological Sort)
% Knuth's classic 9-object partial order DAG:
%   9<2, 3<7, 7<5, 5<8, 8<6, 4<6, 1<3, 7<4, 9<5, 2<8
% Uses COUNT[1..9] (reused as QLINK zero-in-degree queue) and TOP[1..9] linked
% successor lists, outputting Knuth's exact order: 1 9 3 2 7 4 5 8 6.

        LOC     Data_Segment
        GREG    @
N       IS      9
Edges   OCTA    9,2, 3,7, 7,5, 5,8, 8,6, 4,6, 1,3, 7,4, 9,5, 2,8, 0,0
Hdr     BYTE    "TAOCP 2.2.3 Program T (Topological Sort): ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        GREG    @
COUNT   LOC     @+80            % COUNT[0..9] (10 octas; COUNT[0]=QHEAD)
TOP     LOC     @+80            % TOP[0..9] linked list head pointer for each node
POOL    LOC     @+320           % 20 successor nodes x 16 bytes {SUC:8, NEXT:8}

        LOC     #100
Main    LDA     $0,COUNT        % base of COUNT / QLINK
        LDA     $1,TOP          % base of TOP
        LDA     $2,POOL         % AVAIL pointer into node pool
        LDA     $3,Edges        % edge stream cursor

% --- Steps T1-T3: Read edges (j < k), build COUNT[k] and TOP[j] linked list ---
ReadEdg LDO     $4,$3,0         % j
        LDO     $5,$3,8         % k
        BZ      $4,T4           % (0,0) terminates edge list
        ADDU    $3,$3,16
        % COUNT[k] <- COUNT[k] + 1
        SLU     $6,$5,3
        LDO     $7,$0,$6
        ADDU    $7,$7,1
        STO     $7,$0,$6
        % Allocate node P = AVAIL: P.SUC = k, P.NEXT = TOP[j], TOP[j] = P
        SLU     $6,$4,3
        LDO     $7,$1,$6        % old TOP[j]
        STO     $5,$2,0         % P.SUC  <- k
        STO     $7,$2,8         % P.NEXT <- TOP[j]
        STO     $2,$1,$6        % TOP[j] <- P
        ADDU    $2,$2,16        % AVAIL  <- AVAIL + 16
        JMP     ReadEdg

% --- Step T4: Scan for zero in-degree nodes, build output queue in QLINK ---
T4      SET     $8,0            % R = rear of queue (start at QLINK[0])
        SET     $4,1            % k = 1..N
T4Loop  SLU     $6,$4,3
        LDO     $7,$0,$6        % COUNT[k]
        BNZ     $7,T4Next
        % QLINK[R] <- k; R <- k
        SLU     $9,$8,3
        STO     $4,$0,$9
        SET     $8,$4
T4Next  ADDU    $4,$4,1
        CMP     $255,$4,N
        BNP     $255,T4Loop
        % Terminate queue: QLINK[R] <- 0
        SLU     $9,$8,3
        SET     $255,0
        STO     $255,$0,$9

        LDA     $255,Hdr; TRAP 0,Fputs,StdOut

% --- Steps T5-T7: Pop F = QLINK[0], emit F, decrement successors ---
        LDO     $10,$0,0        % F <- QLINK[0]
        SET     $11,0           % printed count
T5      BZ      $10,T8
        BZ      $11,1F
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
1H      ADDU    $11,$11,1
        SET     $13,$10
        PUSHJ   $12,PrintUInt   % output F

        % T6: Traverse successor list P = TOP[F]
        SLU     $6,$10,3
        LDO     $12,$1,$6       % P <- TOP[F]
T6      BZ      $12,T7
        LDO     $5,$12,0        % k <- P.SUC
        SLU     $6,$5,3
        LDO     $7,$0,$6        % COUNT[k]
        SUBU    $7,$7,1
        STO     $7,$0,$6
        BNZ     $7,T6Next
        % COUNT[k] reached 0: append k to queue (QLINK[R]=k, R=k, QLINK[R]=0)
        SLU     $9,$8,3
        STO     $5,$0,$9
        SET     $8,$5
        SLU     $9,$8,3
        SET     $255,0
        STO     $255,$0,$9
T6Next  LDO     $12,$12,8       % P <- P.NEXT
        JMP     T6

T7      SLU     $6,$10,3
        LDO     $10,$0,$6       % F <- QLINK[F]
        JMP     T5

T8      LDA     $255,NL; TRAP 0,Fputs,StdOut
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
