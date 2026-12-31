% TAOCP Vol. 4B, Section 7.2.2 Exercise 25 [25]
% Hamiltonian Cycle Counter & Finder on the 3-Dimensional Hypercube Q_3 (8 vertices):
%   Two vertices u, v in {0..7} are adjacent iff popcount(u ^ v) == 1 (12 edges).
%   Counts all directed Hamiltonian cycles starting at vertex 0 (= 12, i.e., 6 undirected),
%   and prints the lexicographically first Hamiltonian cycle 0->1->3->2->6->7->5->4->0!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2-25 [25] Q_3 HamCycles (from 0): count=",0
Mid     BYTE    ", first=",0
Arrow   BYTE    "->",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Path    OCTA    0,0,0,0,0,0,0,0
First   OCTA    0,0,0,0,0,0,0,0
Total   OCTA    0

        LOC     #100
Main    SET     $0,0
        STO     $0,Total
        LDA     $1,Path
        STO     $0,$1,0         % Path[0] = 0
        SET     $3,1            % depth = 1
        SET     $4,0            % cur = 0
        SET     $5,1            % visitedMask = (1 << 0)
        PUSHJ   $2,HamBT

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $1,Total
        PUSHJ   $0,PrintUInt
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut

        LDA     $0,First
        SET     $1,0
1H      SL      $2,$1,3
        LDO     $4,$0,$2
        PUSHJ   $3,PrintUInt
        LDA     $255,Arrow
        TRAP    0,Fputs,StdOut
        ADD     $1,$1,1
        CMP     $255,$1,8
        BN      $255,1B
        SET     $4,0            % close cycle back to 0
        PUSHJ   $3,PrintUInt

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% HamBT($0 = depth, $1 = cur, $2 = visMask)
HamBT   CMP     $255,$0,8
        BNZ     $255,HBStep
        % Check edge (cur -> 0): popcount(cur ^ 0) == 1
        SADD    $3,$1,0
        CMP     $255,$3,1
        BNZ     $255,HBRet
        LDO     $4,Total
        ADD     $5,$4,1
        STO     $5,Total
        BNZ     $4,HBRet
        % Save lexicographically first cycle
        LDA     $6,Path
        LDA     $7,First
        SET     $8,0
1H      SL      $9,$8,3
        LDO     $10,$6,$9
        STO     $10,$7,$9
        ADD     $8,$8,1
        CMP     $255,$8,8
        BN      $255,1B
HBRet   POP     0,0

HBStep  GET     $3,rJ
        LDA     $4,Path
        % Try next vertex v = 1..7 in ascending order so first solution is lex-minimal!
        SET     $5,1
2H      CMP     $255,$5,8
        BNN     $255,HBDone
        % Must be unvisited
        SET     $6,1
        SLU     $6,$6,$5
        AND     $255,$2,$6
        BNZ     $255,3F
        % Must be adjacent in Q_3: popcount(cur ^ v) == 1
        XOR     $7,$1,$5
        SADD    $7,$7,0
        CMP     $255,$7,1
        BNZ     $255,3F
        SL      $8,$0,3
        STO     $5,$4,$8        % Path[depth] = v
        ADD     $10,$0,1
        SET     $11,$5
        OR      $12,$2,$6
        PUSHJ   $9,HamBT
3H      ADD     $5,$5,1
        JMP     2B
HBDone  PUT     rJ,$3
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
