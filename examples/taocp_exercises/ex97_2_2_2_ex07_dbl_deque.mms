% TAOCP Vol. 1, Section 2.2.2 Exercise 7 / Section 2.2.5 [22]
% Doubly-Linked Deque (Circular Sentinel Header): PushFront, PushBack, PopFront, PopBack!
%   Ops: PushBack(10), PushBack(20), PushFront(5), PushBack(30), PushFront(1),
%        PopFront (->1), PopBack (->30), PushBack(40)
%   Remaining forward: 5 10 20 40 | backward: 40 20 10 5!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 2.2.2-7 [22] Doubly-Linked Deque: popped=",0
Sp      BYTE    " ",0
M1      BYTE    " | fwd:",0
M2      BYTE    " | bwd:",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% Node = 24 bytes: { VAL(0), PREV(8), NEXT(16) }
% Sentinel Head at Pool[0]
        GREG    @
Head    OCTA    0,Head,Head
Pool    LOC     @+240           % 10 free nodes * 24 bytes
        GREG    @
NextN   OCTA    Pool

        LOC     #100
Main    SET     $1,10
        PUSHJ   $0,PushBack
        SET     $1,20
        PUSHJ   $0,PushBack
        SET     $1,5
        PUSHJ   $0,PushFront
        SET     $1,30
        PUSHJ   $0,PushBack
        SET     $1,1
        PUSHJ   $0,PushFront

        PUSHJ   $0,PopFront     % $0 = 1
        PUSHJ   $1,PopBack      % $1 = 30

        SET     $3,40
        PUSHJ   $2,PushBack

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $3,$0
        PUSHJ   $2,PrintUInt
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $3,$1
        PUSHJ   $2,PrintUInt

        % Forward traversal Head->NEXT until Head
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        LDA     $2,Head
        LDOU    $3,$2,16
1H      CMPU    $255,$3,$2
        BZ      $255,2F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        LDO     $5,$3,0
        PUSHJ   $4,PrintUInt
        LDOU    $3,$3,16
        JMP     1B

2H      % Backward traversal Head->PREV until Head
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        LDOU    $3,$2,8
3H      CMPU    $255,$3,$2
        BZ      $255,Done
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        LDO     $5,$3,0
        PUSHJ   $4,PrintUInt
        LDOU    $3,$3,8
        JMP     3B

Done    LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% PushFront($0 = val): insert right after Head
PushFront LDOU  $1,NextN
        ADDU    $2,$1,24
        STO     $2,NextN
        STO     $0,$1,0
        LDA     $3,Head
        LDOU    $4,$3,16        % oldFirst = Head->NEXT
        STO     $3,$1,8         % node->PREV = Head
        STO     $4,$1,16        % node->NEXT = oldFirst
        STO     $1,$3,16        % Head->NEXT = node
        STO     $1,$4,8         % oldFirst->PREV = node
        POP     0,0

% PushBack($0 = val): insert right before Head
PushBack LDOU   $1,NextN
        ADDU    $2,$1,24
        STO     $2,NextN
        STO     $0,$1,0
        LDA     $3,Head
        LDOU    $4,$3,8         % oldLast = Head->PREV
        STO     $4,$1,8         % node->PREV = oldLast
        STO     $3,$1,16        % node->NEXT = Head
        STO     $1,$4,16        % oldLast->NEXT = node
        STO     $1,$3,8         % Head->PREV = node
        POP     0,0

PopFront LDA    $1,Head
        LDOU    $2,$1,16        % first
        LDO     $0,$2,0         % val
        LDOU    $3,$2,16        % second
        STO     $3,$1,16        % Head->NEXT = second
        STO     $1,$3,8         % second->PREV = Head
        POP     1,0

PopBack LDA     $1,Head
        LDOU    $2,$1,8         % last
        LDO     $0,$2,0         % val
        LDOU    $3,$2,8         % prev
        STO     $3,$1,8         % Head->PREV = prev
        STO     $1,$3,16        % prev->NEXT = Head
        POP     1,0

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
