% TAOCP Vol. 1, Section 2.3.1 - Program T (Inorder Binary Tree Traversal)
% Non-recursive stack-based inorder traversal of Knuth's classic Fig. 21 tree:
%       A
%      / \
%     B   C
%    /   / \
%   D   E   F
%        \ / \
%        G H  J   (Note: in Fig.21 G is left child of E -> D B A G E C H F J)

LLINK   IS      0
RLINK   IS      8
INFO    IS      16

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "TAOCP 2.3.1 Program T (Inorder Tree): ",0
OutBuf  LOC     @+64

% Binary tree nodes (24 bytes each: LLINK, RLINK, INFO char)
        GREG    @
NodeA   OCTA    NodeB,NodeC,'A'
NodeB   OCTA    NodeD,0,'B'
NodeC   OCTA    NodeE,NodeF,'C'
NodeD   OCTA    0,0,'D'
NodeE   OCTA    NodeG,0,'E'
NodeF   OCTA    NodeH,NodeJ,'F'
NodeG   OCTA    0,0,'G'
NodeH   OCTA    0,0,'H'
NodeJ   OCTA    0,0,'J'

Stack   LOC     @+128           % explicit pointer stack A

        LOC     #100
Main    % T1: Initialize stack A empty ($1=sp), P <- T ($0=NodeA)
        LDA     $0,NodeA
        LDA     $1,Stack        % sp = Stack base
        SET     $2,$1           % stackBase
        LDA     $3,OutBuf       % outPtr
        SET     $4,0            % emitted count

T2      BZ      $0,T4           % if P == NULL goto T4 (pop)
T3      STO     $0,$1,0         % push P onto stack A
        ADDU    $1,$1,8
        LDO     $0,$0,LLINK     % P <- LLINK(P)
        JMP     T2

T4      CMP     $255,$1,$2      % if stack empty -> done!
        BZ      $255,Done
        SUBU    $1,$1,8         % pop P from stack A
        LDO     $0,$1,0

T5      % Visit P: append INFO(P) to OutBuf
        BZ      $4,1F
        SET     $255,' '
        STBU    $255,$3,0
        ADDU    $3,$3,1
1H      ADDU    $4,$4,1
        LDO     $5,$0,INFO
        STBU    $5,$3,0
        ADDU    $3,$3,1
        LDO     $0,$0,RLINK     % P <- RLINK(P)
        JMP     T2

Done    SET     $255,10
        STBU    $255,$3,0
        SET     $255,0
        STBU    $255,$3,1
        LDA     $255,Hdr; TRAP 0,Fputs,StdOut
        LDA     $255,OutBuf; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0
