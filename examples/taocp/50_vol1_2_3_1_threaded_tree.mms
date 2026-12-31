% TAOCP Vol. 1, Section 2.3.1 - Algorithm S (Threaded Binary Tree Successor)
% Traverses Knuth's classic Fig. 21 binary tree in O(1) extra space (ZERO stack,
% ZERO recursion!) using inorder right-threads (RTAG=1 -> thread, RTAG=0 -> child).
% Expected inorder traversal: D B A G E C H F J

% Threaded node layout (40 bytes): [0]=LLINK, [8]=RLINK, [16]=LTAG, [24]=RTAG, [32]=INFO
LLINK   IS      0
RLINK   IS      8
LTAG    IS      16
RTAG    IS      24
INFO    IS      32

        LOC     Data_Segment
        GREG    @
% Dummy header Head: LLINK=NodeA (LTAG=0), RLINK=Head (RTAG=0)
Head    OCTA    NodeA,Head,0,0,0
NodeA   OCTA    NodeB,NodeC,0,0,'A'
NodeB   OCTA    NodeD,NodeA,0,1,'B'     % RLINK thread -> A
NodeC   OCTA    NodeE,NodeF,0,0,'C'
NodeD   OCTA    Head,NodeB,1,1,'D'      % RLINK thread -> B
NodeE   OCTA    NodeG,NodeC,0,1,'E'     % RLINK thread -> C
        GREG    @
NodeF   OCTA    NodeH,NodeJ,0,0,'F'
NodeG   OCTA    NodeA,NodeE,1,1,'G'     % RLINK thread -> E
NodeH   OCTA    NodeC,NodeF,1,1,'H'     % RLINK thread -> F
NodeJ   OCTA    NodeF,Head,1,1,'J'      % RLINK thread -> Head (end!)
Hdr     BYTE    "2.3.1S Threaded Tree (O(1) space): ",0
OutBuf  LOC     @+64

        LOC     #100
Main    LDA     $0,Head         % P <- Head
        LDA     $1,OutBuf
        SET     $2,0            % emitted count

% --- TAOCP Algorithm 2.3.1S: Advance P <- P$ (inorder successor!) ---
StepS   LDO     $3,$0,RLINK     % S1: Q <- RLINK(P)
        LDO     $4,$0,RTAG      % if RTAG(P) == 1 -> Q is direct inorder successor!
        BNZ     $4,GotSucc
        % S2: RTAG(P) == 0 -> descend left children of Q while LTAG(Q) == 0
S2      LDO     $5,$3,LTAG
        BNZ     $5,GotSucc
        LDO     $3,$3,LLINK
        JMP     S2

GotSucc SET     $0,$3           % P <- Q
        LDA     $6,Head
        CMP     $255,$0,$6      % returned to Head -> traversal complete!
        BZ      $255,Done

        % Visit P
        BZ      $2,1F
        SET     $255,' '; STBU $255,$1,0; ADDU $1,$1,1
1H      ADDU    $2,$2,1
        LDO     $7,$0,INFO
        STBU    $7,$1,0; ADDU $1,$1,1
        JMP     StepS

Done    SET     $255,10; STBU $255,$1,0
        SET     $255,0;  STBU $255,$1,1
        LDA     $255,Hdr; TRAP 0,Fputs,StdOut
        LDA     $255,OutBuf; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0
