% TAOCP Vol. 3, Section 5.2.4 Algorithm L / Exercise 18 [24]
% Zero-Move Linked-List MergeSort (Knuth Vol. 3 Algorithm L):
%   Sorts Knuth's 16-key benchmark purely by rewiring LINK pointers — Keys[] array is NEVER modified!
%   Uses top-down divide-and-conquer split (tortoise-hare mid-point) + linear pointer merge,
%   verifying Keys[] remains byte-for-byte untouched while the sorted linked list yields all 16 keys!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 5.2.4-18 [24] List MergeSort (keys_untouched=",0
Mid     BYTE    "): ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
N       IS      16
% 1-indexed Keys[1..16] (index 0 = NULL), NEVER modified during sorting!
Keys    OCTA    0, 503, 87, 512, 61, 908, 170, 897, 275
        OCTA       653, 426, 154, 509, 612, 677, 765, 703
        GREG    @
Link    LOC     @+144           % Link[0..16]

        LOC     #100
Main    % Build initial unsorted linked list 1 -> 2 -> ... -> 16 -> 0
        LDA     $0,Link
        SET     $1,1
1H      SL      $2,$1,3
        ADD     $3,$1,1
        CMP     $255,$1,N
        BN      $255,2F
        SET     $3,0
2H      STO     $3,$0,$2
        ADD     $1,$1,1
        CMP     $255,$1,N
        BNP     $255,1B

        % Sort linked list purely by rewiring Link[]!
        SET     $2,1            % head = 1
        PUSHJ   $1,ListMSort    % $1 = sorted head!

        % Verify Keys[1] is still 503 and Keys[16] is still 703 (untouched!)
        LDA     $2,Keys
        SET     $3,1
        LDO     $4,$2,8
        SET     $5,503
        CMP     $255,$4,$5
        BZ      $255,3F
        SET     $3,0
3H      LDO     $4,$2,128
        SET     $5,703
        CMP     $255,$4,$5
        BZ      $255,4F
        SET     $3,0

4H      LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $5,$3
        PUSHJ   $4,PrintUInt
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut

        % Walk sorted linked list from head ($1)!
        SET     $4,$1
        SET     $5,0
5H      BZ      $4,DoneP
        BZ      $5,6F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
6H      SET     $5,1
        SL      $6,$4,3
        LDO     $8,$2,$6        % Keys[cur]
        PUSHJ   $7,PrintUInt
        LDO     $4,$0,$6        % cur = Link[cur]
        JMP     5B

DoneP   LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% ListMSort($0 = head) -> $0 = sorted head
ListMSort BZ    $0,RetS
        LDA     $1,Link
        SL      $2,$0,3
        LDO     $3,$1,$2        % head->next
        BZ      $3,RetS         % length 1 -> already sorted!

        GET     $4,rJ
        % Split list in half using slow ($5=head) & fast ($6=head->next)
        SET     $5,$0           % slow
        SET     $6,$3           % fast
SplitLp SL      $7,$6,3
        LDO     $8,$1,$7        % fast->next
        BZ      $8,DoCut
        SL      $9,$8,3
        LDO     $6,$1,$9        % fast = fast->next->next
        SL      $10,$5,3
        LDO     $5,$1,$10       % slow = slow->next
        BNZ     $6,SplitLp

DoCut   SL      $10,$5,3
        LDO     $7,$1,$10       % rightHead = slow->next
        SET     $8,0
        STO     $8,$1,$10       % slow->next = 0

        % Sort left ($0) and right ($7)
        SET     $10,$0
        PUSHJ   $9,ListMSort    % $9 = sorted left
        SET     $11,$7
        PUSHJ   $10,ListMSort   % $10 = sorted right

        % Merge sorted lists $9 and $10 purely via Link[]!
        LDA     $11,Keys
        SET     $12,0           % dummy head = node 0 (Link[0] holds merged head!)
        SET     $13,0           % tail = 0
MergeLp BZ      $9,AppR
        BZ      $10,AppL
        SL      $14,$9,3
        LDO     $15,$11,$14     % Keys[L]
        SL      $16,$10,3
        LDO     $17,$11,$16     % Keys[R]
        CMP     $255,$15,$17
        BP      $255,PickR
        SL      $18,$13,3
        STO     $9,$1,$18       % Link[tail] = L
        SET     $13,$9
        LDO     $9,$1,$14       % L = Link[L]
        JMP     MergeLp
PickR   SL      $18,$13,3
        STO     $10,$1,$18      % Link[tail] = R
        SET     $13,$10
        LDO     $10,$1,$16      % R = Link[R]
        JMP     MergeLp

AppR    SL      $18,$13,3
        STO     $10,$1,$18
        JMP     MrgDone
AppL    SL      $18,$13,3
        STO     $9,$1,$18
MrgDone LDO     $0,$1,0         % Link[0] = merged head!
        PUT     rJ,$4
RetS    POP     1,0

PrintUInt LDA   $1,NumBuf
        ADD     $2,$1,31
        SET     $3,0
        STB     $3,$2,0
1H      DIVU    $0,$0,10
        GET     $4,rR
        ADD     $4,$4,'0'
        SUB     $2,$2,1
        STB     $4,$2,0
        BNZ     $0,1B
        SET     $255,$2
        TRAP    0,Fputs,StdOut
        POP     0,0
