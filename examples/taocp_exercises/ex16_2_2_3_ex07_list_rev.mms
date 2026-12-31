% TAOCP Vol. 1, Section 2.2.3 Exercise 7 [15]
% In-Place Singly-Linked List Reversal in O(n) time and O(1) extra registers.
% Reverses linked list 10 -> 20 -> 30 -> 40 -> 50 -> 60 to 60 50 40 30 20 10.

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 2.2.3-7 [15] In-Place List Reverse:",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% Each node: 16 bytes = { INFO (8B), LINK (8B) }, LINK=0 means Lambda (NULL)
N1      OCTA    10,N2
N2      OCTA    20,N3
N3      OCTA    30,N4
N4      OCTA    40,N5
N5      OCTA    50,N6
N6      OCTA    60,0

        LOC     #100
Main    LDA     $0,N1           % P = head
        SET     $1,0            % Q = NULL (reversed head)
1H      BZ      $0,2F
        LDO     $2,$0,8         % R = LINK(P)
        STO     $1,$0,8         % LINK(P) = Q
        SET     $1,$0           % Q = P
        SET     $0,$2           % P = R
        JMP     1B

2H      % Traverse reversed list starting at Q ($1)
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $0,$1
3H      BZ      $0,4F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        LDO     $3,$0,0
        PUSHJ   $2,PrintUInt
        LDO     $0,$0,8
        JMP     3B

4H      LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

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
