% TAOCP Vol. 1, Section 2.3.3 Exercise 12 [25]
% Knuth's Natural Correspondence: Forest <-> Binary Tree (Left-Child, Right-Sibling)!
%   Forest of 2 multiway trees:
%     Tree 1: A(B(E, F), C, D(G))   Tree 2: H(I, J)
%   Converted to LCRS binary tree (LLINK = firstChild, RLINK = nextSibling):
%     Theorem (TAOCP §2.3.2):
%       Forest Preorder  == Binary Tree Preorder : A B E F C D G H I J
%       Forest Postorder == Binary Tree Inorder  : E F B C G D A I J H!

        LOC     Data_Segment
        GREG    @
Hdr1    BYTE    "Ex 2.3.3-12 [25] Forest<->LCRS Pre:",0
Hdr2    BYTE    " | ForestPost(BinIn):",0
Sp      BYTE    " ",0
NL      BYTE    10,0
ChBuf   BYTE    0,0
        LOC     (@+7)&-8
% LCRS Binary Tree Nodes = { LABEL(0), FIRST_CHILD(8), NEXT_SIB(16) }
NA      OCTA    'A',NB,NH       % root 1: children B,C,D; next tree root H
NB      OCTA    'B',NE,NC       % children E,F; sibling C
NC      OCTA    'C',0,ND        % leaf; sibling D
ND      OCTA    'D',NG,0        % child G
NE      OCTA    'E',0,NF
NF      OCTA    'F',0,0
NG      OCTA    'G',0,0
NH      OCTA    'H',NI,0        % root 2: children I,J
NI      OCTA    'I',0,NJ
NJ      OCTA    'J',0,0

        LOC     #100
Main    LDA     $255,Hdr1
        TRAP    0,Fputs,StdOut
        LDA     $1,NA
        PUSHJ   $0,BinPre       % Forest Preorder == LCRS Binary Preorder

        LDA     $255,Hdr2
        TRAP    0,Fputs,StdOut
        LDA     $1,NA
        PUSHJ   $0,BinIn        % Forest Postorder == LCRS Binary Inorder

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% BinPre($0 = node)
BinPre  BZ      $0,BPRet
        GET     $1,rJ
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        LDO     $2,$0,0
        LDA     $3,ChBuf
        STBU    $2,$3,0
        SET     $255,$3
        TRAP    0,Fputs,StdOut
        LDO     $3,$0,8         % LLINK
        PUSHJ   $2,BinPre
        LDO     $3,$0,16        % RLINK
        PUSHJ   $2,BinPre
        PUT     rJ,$1
BPRet   POP     0,0

% BinIn($0 = node)
BinIn   BZ      $0,BIRet
        GET     $1,rJ
        LDO     $3,$0,8         % LLINK
        PUSHJ   $2,BinIn
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        LDO     $2,$0,0
        LDA     $3,ChBuf
        STBU    $2,$3,0
        SET     $255,$3
        TRAP    0,Fputs,StdOut
        LDO     $3,$0,16        % RLINK
        PUSHJ   $2,BinIn
        PUT     rJ,$1
BIRet   POP     0,0
