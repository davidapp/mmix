% TAOCP Vol. 1 Fasc. 1, Section 1.4.1' Exercise 5 [23]
% Deep Hardware Register-Stack Recursion: Ackermann Function A(m, n) via PUSHJ/POP.
% Exercises MMIX's automatic register stack (rO/rS/rL/rJ) to deep nesting!
% Verifies A(0,5)=6, A(1,5)=7, A(2,5)=13, A(3,4)=125.

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.4.1'-5 [23] Ackermann: A(0,5)=",0
Mid1    BYTE    ", A(1,5)=",0
Mid2    BYTE    ", A(2,5)=",0
Mid3    BYTE    ", A(3,4)=",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $1,0
        SET     $2,5
        PUSHJ   $0,Ack
        SET     $1,$0
        PUSHJ   $0,PrintUInt

        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        SET     $1,1
        SET     $2,5
        PUSHJ   $0,Ack
        SET     $1,$0
        PUSHJ   $0,PrintUInt

        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        SET     $1,2
        SET     $2,5
        PUSHJ   $0,Ack
        SET     $1,$0
        PUSHJ   $0,PrintUInt

        LDA     $255,Mid3
        TRAP    0,Fputs,StdOut
        SET     $1,3
        SET     $2,4
        PUSHJ   $0,Ack
        SET     $1,$0
        PUSHJ   $0,PrintUInt

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% Ack($0 = m, $1 = n) -> $0 = A(m, n)
% Uses tail-recursion elimination on the outer call + true PUSHJ on inner call!
Ack     GET     $2,rJ           % save return address
AckTail BNZ     $0,1F
        ADD     $0,$1,1         % A(0, n) = n + 1
        PUT     rJ,$2
        POP     1,0
1H      BNZ     $1,2F
        SUB     $0,$0,1         % A(m, 0) = A(m-1, 1) (tail call)
        SET     $1,1
        JMP     AckTail
2H      % A(m, n) = A(m-1, A(m, n-1))
        SET     $4,$0
        SUB     $5,$1,1
        PUSHJ   $3,Ack          % $3 = A(m, n-1)
        SUB     $0,$0,1
        SET     $1,$3
        JMP     AckTail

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
