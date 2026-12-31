% TAOCP Vol. 2, Section 3.1 Exercise 6 [M22]
% Floyd's Tortoise-and-Hare Cycle Detection (finds tail length mu and period lambda).
% Tests f(x) = (x^2 + 1) mod 255 from x0 = 2, and g(x) = (x^2 + 3) mod 100 from x0 = 1.

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 3.1-6 [M22] Floyd Cycle: f(x)=(x^2+1)%255 mu=",0
Mid1    BYTE    ", lambda=",0
Mid2    BYTE    " | (x^2+3)%100 mu=",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    % Case 1: x0=2, c=1, mod=255
        SET     $1,2
        SET     $2,1
        SET     $3,255
        PUSHJ   $0,Floyd        % $0=lambda (hole), $1=mu (caller)
        SET     $4,$1           % save mu1
        SET     $5,$0           % save lam1

        % Case 2: x0=1, c=3, mod=100
        SET     $7,1
        SET     $8,3
        SET     $9,100
        PUSHJ   $6,Floyd        % $6=lambda, $7=mu

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $9,$4
        PUSHJ   $8,PrintUInt
        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        SET     $9,$5
        PUSHJ   $8,PrintUInt
        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        SET     $9,$7
        PUSHJ   $8,PrintUInt
        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        SET     $9,$6
        PUSHJ   $8,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% Floyd($0 = x0, $1 = c, $2 = m) -> POP 2,0: $0=mu (caller+1), $1=lambda (caller hole)
Floyd   GET     $3,rJ
        % tortoise = f(x0), hare = f(f(x0))
        SET     $5,$0
        SET     $6,$1
        SET     $7,$2
        PUSHJ   $4,StepF        % $4 = tortoise
        SET     $6,$4
        SET     $7,$1
        SET     $8,$2
        PUSHJ   $5,StepF        % $5 = hare = f(f(x0))

        % Phase 1: advance until tortoise == hare
1H      CMP     $255,$4,$5
        BZ      $255,2F
        SET     $7,$4
        SET     $8,$1
        SET     $9,$2
        PUSHJ   $6,StepF
        SET     $4,$6
        SET     $7,$5
        SET     $8,$1
        SET     $9,$2
        PUSHJ   $6,StepF
        SET     $7,$6
        SET     $8,$1
        SET     $9,$2
        PUSHJ   $6,StepF
        SET     $5,$6
        JMP     1B

2H      % Phase 2: find mu (reset tortoise = x0, step both by 1)
        SET     $6,0            % mu = 0
        SET     $4,$0           % tortoise = x0
3H      CMP     $255,$4,$5
        BZ      $255,4F
        SET     $8,$4
        SET     $9,$1
        SET     $10,$2
        PUSHJ   $7,StepF
        SET     $4,$7
        SET     $8,$5
        SET     $9,$1
        SET     $10,$2
        PUSHJ   $7,StepF
        SET     $5,$7
        ADD     $6,$6,1
        JMP     3B

4H      % Phase 3: find lambda (fix tortoise, advance hare by 1)
        SET     $7,1            % lambda = 1
        SET     $9,$4
        SET     $10,$1
        SET     $11,$2
        PUSHJ   $8,StepF
        SET     $5,$8           % hare = f(tortoise)
5H      CMP     $255,$4,$5
        BZ      $255,6F
        SET     $9,$5
        SET     $10,$1
        SET     $11,$2
        PUSHJ   $8,StepF
        SET     $5,$8
        ADD     $7,$7,1
        JMP     5B

6H      SET     $0,$6           % mu -> caller+1
        SET     $1,$7           % lambda -> caller hole
        PUT     rJ,$3
        POP     2,0

% StepF($0 = x, $1 = c, $2 = m) -> $0 = (x*x + c) mod m
StepF   MUL     $0,$0,$0
        ADD     $0,$0,$1
        PUT     rD,0
        DIVU    $3,$0,$2
        GET     $0,rR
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
