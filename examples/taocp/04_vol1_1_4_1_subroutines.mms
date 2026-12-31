% TAOCP Vol. 1 Fasc. 1, Section 1.4.1' - Subroutines & Register Stack
% Demonstrates MMIX hardware register stack (rL, rO, rS, rJ, PUSHJ, POP):
%   1) Multi-return subroutine DivMod($0=a, $1=b) -> returns (q, r) via POP 2,0
%   2) Deep recursive Fibonacci Fib(0)..Fib(15) preserving caller locals automatically

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "TAOCP 1.4.1' Subroutines & Register Stack:",10,0
LblDiv  BYTE    "DivMod(1234, 57) = q=",0
LblRem  BYTE    ", r=",0
LblFib  BYTE    "Fib(0..15): ",0
Sep     BYTE    " ",0
NL      BYTE    10,0
Buf     LOC     @+32

        LOC     #100
Main    LDA     $255,Hdr; TRAP 0,Fputs,StdOut

        % Call multi-return subroutine DivMod(1234, 57) -> ($2=q, $3=r)
        SET     $3,1234
        SET     $4,57
        PUSHJ   $2,DivMod       % POP 2,0 puts callee $1 -> $2 (hole), callee $0 -> $3
        LDA     $255,LblDiv; TRAP 0,Fputs,StdOut
        SET     $6,$3           % q = 21
        PUSHJ   $5,PrintUInt
        LDA     $255,LblRem; TRAP 0,Fputs,StdOut
        SET     $6,$2           % r = 37
        PUSHJ   $5,PrintUInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        % Recursive Fibonacci Fib(0)..Fib(15)
        LDA     $255,LblFib; TRAP 0,Fputs,StdOut
        SET     $0,0            % i = 0
        SET     $1,16           % limit = 16
Loop    SET     $3,$0           % arg0 for Fib above hole $2
        PUSHJ   $2,Fib          % $2 <- Fib(i); $0,$1 safely preserved!
        SET     $4,$2
        PUSHJ   $3,PrintUInt
        LDA     $255,Sep; TRAP 0,Fputs,StdOut
        ADDU    $0,$0,1
        CMP     $255,$0,$1
        PBN     $255,Loop
        LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% Multi-return DivMod($0=a, $1=b) -> returns ($0=q, $1=r) via POP 2,0
% Note: TAOCP POP k,0 places $(k-1) into caller's hole $X, and $0..$(k-2) into $(X+1)..$(X+k-1)!
DivMod  PUT     rD,0
        DIVU    $0,$0,$1        % $0 = quotient
        GET     $1,rR           % $1 = remainder
        POP     2,0

% Recursive Fib($0 = n) -> returns Fib(n) in $0 via POP 1,0
Fib     CMP     $1,$0,2
        BN      $1,1F
        GET     $1,rJ           % save return address rJ in local $1
        SUBU    $3,$0,1
        PUSHJ   $2,Fib          % $2 <- Fib(n-1)
        SUBU    $4,$0,2
        PUSHJ   $3,Fib          % $3 <- Fib(n-2)
        ADDU    $0,$2,$3
        PUT     rJ,$1
1H      POP     1,0

PrintUInt PUT   rD,0
        LDA     $1,Buf+30
        SET     $2,0; STBU $2,$1,1
1H      DIVU    $0,$0,10
        GET     $3,rR; ADDU $3,$3,'0'
        STBU    $3,$1,0; SUBU $1,$1,1
        PBNZ    $0,1B
        ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
