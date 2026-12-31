% TAOCP Vol. 2, Section 4.5.4 - Factoring into Primes (Trial Division & Pollard Rho)
% 1) Algorithm 4.5.4B (Pollard's Rho cycle-finding factorization, f(x)=(x^2+1) mod N):
%      8051  = 83 * 97   (Pollard's classic textbook example!)
%      10403 = 101 * 103
% 2) Algorithm 4.5.4A (Complete prime factorization by trial division):
%      360360 = 2 * 2 * 2 * 3 * 3 * 5 * 7 * 11 * 13

        LOC     Data_Segment
        GREG    @
N1      OCTA    8051
N2      OCTA    10403
N3      OCTA    360360
S1      BYTE    "4.5.4B Pollard Rho(8051)  = ",0
S2      BYTE    "4.5.4B Pollard Rho(10403) = ",0
S3      BYTE    "4.5.4A Factor(360360)     = ",0
Star    BYTE    " * ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    % 1) Pollard Rho on 8051 = 83 * 97
        LDA     $255,S1; TRAP 0,Fputs,StdOut
        LDO     $1,N1; PUSHJ $0,PollardRho
        LDO     $2,N1; PUT rD,0; DIVU $2,$2,$0
        CMP     $255,$0,$2; BNP $255,1F
        SET     $3,$0; SET $0,$2; SET $2,$3   % print smaller factor first
1H      SET     $4,$0; PUSHJ $3,PrintUInt
        LDA     $255,Star; TRAP 0,Fputs,StdOut
        SET     $4,$2; PUSHJ $3,PrintUInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        % 2) Pollard Rho on 10403 = 101 * 103
        LDA     $255,S2; TRAP 0,Fputs,StdOut
        LDO     $1,N2; PUSHJ $0,PollardRho
        LDO     $2,N2; PUT rD,0; DIVU $2,$2,$0
        CMP     $255,$0,$2; BNP $255,2F
        SET     $3,$0; SET $0,$2; SET $2,$3
2H      SET     $4,$0; PUSHJ $3,PrintUInt
        LDA     $255,Star; TRAP 0,Fputs,StdOut
        SET     $4,$2; PUSHJ $3,PrintUInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        % 3) Full trial division of 360360
        LDA     $255,S3; TRAP 0,Fputs,StdOut
        LDO     $0,N3
        SET     $1,2            % trial divisor d = 2
        SET     $2,0            % emitted count
        PUT     rD,0
TdLp    CMP     $255,$0,1
        BNP     $255,TdDone
        DIVU    $3,$0,$1
        GET     $4,rR
        BNZ     $4,TdInc
        BZ      $2,3F
        LDA     $255,Star; TRAP 0,Fputs,StdOut
3H      ADDU    $2,$2,1
        SET     $6,$1; PUSHJ $5,PrintUInt
        SET     $0,$3           % n <- n / d
        JMP     TdLp
TdInc   ADDU    $1,$1,1
        MUL     $5,$1,$1
        CMP     $255,$5,$0      % if d*d > n then remaining n is prime!
        BNP     $255,TdLp
        BZ      $2,4F
        LDA     $255,Star; TRAP 0,Fputs,StdOut
4H      SET     $6,$0; PUSHJ $5,PrintUInt
TdDone  LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% --- TAOCP Algorithm 4.5.4B: PollardRho($0 = N) -> non-trivial factor in $0 ---
PollardRho GET  $1,rJ
        SET     $2,2            % x = 2
        SET     $3,2            % y = 2
        PUT     rD,0
RhoLp   % x = (x*x + 1) mod N
        MUL     $2,$2,$2; ADDU $2,$2,1; DIVU $4,$2,$0; GET $2,rR
        % y = f(f(y))
        MUL     $3,$3,$3; ADDU $3,$3,1; DIVU $4,$3,$0; GET $3,rR
        MUL     $3,$3,$3; ADDU $3,$3,1; DIVU $4,$3,$0; GET $3,rR
        % diff = |x - y|
        SUB     $5,$2,$3
        PBNN    $5,1F
        NEG     $5,0,$5
1H      SET     $7,$5; SET $8,$0; PUSHJ $6,Gcd
        CMP     $255,$6,1
        BZ      $255,RhoLp
        SET     $0,$6
        PUT     rJ,$1
        POP     1,0

Gcd     PUT     rD,0
1H      BZ      $1,2F
        DIVU    $2,$0,$1
        GET     $2,rR
        SET     $0,$1; SET $1,$2
        JMP     1B
2H      POP     1,0

PrintUInt PUT   rD,0
        LDA     $1,NumBuf+30
        SET     $2,0; STBU $2,$1,1
1H      DIVU    $0,$0,10
        GET     $3,rR; ADDU $3,$3,'0'
        STBU    $3,$1,0; SUBU $1,$1,1
        PBNZ    $0,1B
        ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
