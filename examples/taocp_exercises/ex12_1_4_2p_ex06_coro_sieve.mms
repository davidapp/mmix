% TAOCP Vol. 1 Fasc. 1, Section 1.4.2' Exercise 6 [26]
% Symmetric Coroutine Filter Pipeline via MMIX GO Instruction:
%   Producer (1,2,3,...) -> Filter2 (drop multiples of 2) -> Filter3 (drop multiples of 3)
%   -> Consumer (prints first 10 integers coprime to 6: 1 5 7 11 13 17 19 23 25 29).

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.4.2'-6 [26] Coro Pipeline (coprime to 6):",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
% Coroutine resume links in global-safe low registers:
%   $0 = value passed through channel
%   $1 = GenPC, $2 = F2PC, $3 = F3PC, $4 = ConsPC
%   $5 = genCounter, $6 = printedCount
Main    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        GETA    $1,Gen
        GETA    $2,Filter2
        GETA    $3,Filter3
        SET     $5,0
        SET     $6,0

% Consumer pulls 10 values from Filter3
Cons    GO      $4,$3,0         % resume Filter3; returns with $0 = next coprime value
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $8,$0
        PUSHJ   $7,PrintUInt
        ADD     $6,$6,1
        CMP     $255,$6,10
        BN      $255,Cons

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% Coroutine Filter3: pulls from Filter2, rejects multiples of 3, yields to Consumer
Filter3 GO      $3,$2,0         % pull from Filter2 -> $0
        DIV     $255,$0,3
        GET     $255,rR
        BZ      $255,Filter3    % divisible by 3 -> discard & pull next
        GO      $3,$4,0         % yield to Consumer
        JMP     Filter3

% Coroutine Filter2: pulls from Gen, rejects multiples of 2, yields to Filter3
Filter2 GO      $2,$1,0         % pull from Gen -> $0
        AND     $255,$0,1
        BZ      $255,Filter2    % even -> discard & pull next
        GO      $2,$3,0         % yield to Filter3
        JMP     Filter2

% Coroutine Gen: yields 1, 2, 3, ... to Filter2
Gen     ADD     $5,$5,1
        SET     $0,$5
        GO      $1,$2,0         % yield to Filter2
        JMP     Gen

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
