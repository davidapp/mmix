% TAOCP Vol. 1, Section 2.3.1 Exercise 13 [20]
% Iterative Preorder and Postorder Binary Tree Traversals (explicit stack).
% Uses Knuth's classic 9-node TAOCP §2.3.1 tree:
%          A
%        /   \
%       B     C
%      /     / \
%     D     E   F
%            \ / \
%            G H  J
%   Preorder:  A B D C E G F H J
%   Postorder: D B G E H J F C A

        LOC     Data_Segment
        GREG    @
Hdr1    BYTE    "Ex 2.3.1-13 [20] Pre:",0
Hdr2    BYTE    " | Post:",0
Sp      BYTE    " ",0
NL      BYTE    10,0
ChBuf   BYTE    0,0
        LOC     (@+7)&-8
% Node = { CHAR(8B), LLINK(8B), RLINK(8B) }
NA      OCTA    'A',NB,NC
NB      OCTA    'B',ND,0
NC      OCTA    'C',NE,NF
ND      OCTA    'D',0,0
NE      OCTA    'E',0,NG
NF      OCTA    'F',NH,NJ
NG      OCTA    'G',0,0
NH      OCTA    'H',0,0
NJ      OCTA    'J',0,0
        GREG    @
Stk     LOC     @+256

        LOC     #100
Main    % --- Iterative Preorder ---
        LDA     $255,Hdr1
        TRAP    0,Fputs,StdOut
        LDA     $0,Stk
        SET     $1,0            % sp = 0
        LDA     $2,NA
        STO     $2,$0,0
        ADD     $1,$1,1         % push root
1H      BZ      $1,2F
        SUB     $1,$1,1
        SL      $3,$1,3
        LDO     $2,$0,$3        % pop P
        % Visit P
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        LDO     $4,$2,0
        LDA     $5,ChBuf
        STBU    $4,$5,0
        SET     $255,$5
        TRAP    0,Fputs,StdOut
        % Push RLINK then LLINK so LLINK is popped first
        LDO     $4,$2,16
        BZ      $4,3F
        SL      $3,$1,3
        STO     $4,$0,$3
        ADD     $1,$1,1
3H      LDO     $4,$2,8
        BZ      $4,1B
        SL      $3,$1,3
        STO     $4,$0,$3
        ADD     $1,$1,1
        JMP     1B

2H      % --- Iterative Postorder (one stack + lastVisited pointer) ---
        LDA     $255,Hdr2
        TRAP    0,Fputs,StdOut
        SET     $1,0            % sp = 0
        LDA     $2,NA           % cur = root
        SET     $3,0            % lastVis = NULL
4H      BNZ     $2,5F
        BZ      $1,Done
5H      BZ      $2,6F
        % Descend left pushing cur
        SL      $4,$1,3
        STO     $2,$0,$4
        ADD     $1,$1,1
        LDO     $2,$2,8         % cur = LLINK(cur)
        JMP     4B
6H      % Peek top of stack
        SUB     $4,$1,1
        SL      $4,$4,3
        LDO     $5,$0,$4        % peek = Stk[sp-1]
        LDO     $6,$5,16        % r = RLINK(peek)
        BZ      $6,7F
        CMPU    $255,$6,$3      % if r != NULL && r != lastVis
        BZ      $255,7F
        SET     $2,$6           % cur = r
        JMP     4B
7H      % Visit peek and pop
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        LDO     $6,$5,0
        LDA     $7,ChBuf
        STBU    $6,$7,0
        SET     $255,$7
        TRAP    0,Fputs,StdOut
        SET     $3,$5           % lastVis = peek
        SUB     $1,$1,1         % pop
        JMP     4B

Done    LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0
