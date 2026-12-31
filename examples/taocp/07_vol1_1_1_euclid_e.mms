% TAOCP Vol. 1, Sections 1.1 & 1.2.1 - Euclid's Algorithm E & Extended Algorithm E'
% Computes:
%   1) Algorithm 1.1E:  gcd(544, 119) = 17  and  gcd(2166, 6099) = 57
%   2) Algorithm 1.2.1E: for m=1769, n=551, finds a, b, d with a*m + b*n = d
%      (Knuth's exact textbook example: 5*1769 + (-16)*551 = 29)

        LOC     Data_Segment
        GREG    @
S1      BYTE    "Algorithm 1.1E  gcd(544, 119)   = ",0
S2      BYTE    "Algorithm 1.1E  gcd(2166, 6099) = ",0
S3      BYTE    "Algorithm 1.2.1E (1769, 551): ",0
SMul1   BYTE    "*1769 + (",0
SMul2   BYTE    ")*551 = ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    % 1. gcd(544, 119)
        LDA     $255,S1; TRAP 0,Fputs,StdOut
        SET     $1,544
        SET     $2,119
        PUSHJ   $0,EuclidE
        SET     $2,$0
        PUSHJ   $1,PrintInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        % 2. gcd(2166, 6099)
        LDA     $255,S2; TRAP 0,Fputs,StdOut
        SET     $1,2166
        SET     $2,6099
        PUSHJ   $0,EuclidE
        SET     $2,$0
        PUSHJ   $1,PrintInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        % 3. Extended Euclid Algorithm 1.2.1E on (1769, 551)
        LDA     $255,S3; TRAP 0,Fputs,StdOut
        SET     $1,1769
        SET     $2,551
        % Returns via POP 3,0: $0 <- d ($2), $1 <- a ($0), $2 <- b ($1)
        PUSHJ   $0,ExtEuclid
        SET     $4,$1           % a = 5
        PUSHJ   $3,PrintInt
        LDA     $255,SMul1; TRAP 0,Fputs,StdOut
        SET     $4,$2           % b = -16
        PUSHJ   $3,PrintInt
        LDA     $255,SMul2; TRAP 0,Fputs,StdOut
        SET     $4,$0           % d = 29
        PUSHJ   $3,PrintInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% --- TAOCP Algorithm 1.1E: EuclidE($0=m, $1=n) -> returns gcd in $0 ---
EuclidE PUT     rD,0
E1      DIVU    $2,$0,$1        % rR <- m mod n
        GET     $2,rR
        BZ      $2,E2           % if r == 0, answer is n ($1)
        SET     $0,$1           % m <- n
        SET     $1,$2           % n <- r
        JMP     E1
E2      SET     $0,$1
        POP     1,0

% --- TAOCP Algorithm 1.2.1E: ExtEuclid($0=m, $1=n) -> returns ($0=a, $1=b, $2=d) ---
% Register assignments: a=$0, b=$1, d=$2, a'=$3, b'=$4, c=$5, q=$6, r=$7, t=$8
ExtEuclid SET   $5,$0           % c <- m
        SET     $2,$1           % d <- n
        SET     $3,1            % a' <- 1
        SET     $1,1            % b  <- 1
        SET     $0,0            % a  <- 0
        SET     $4,0            % b' <- 0
        PUT     rD,0
1H      DIVU    $6,$5,$2        % q <- c / d, r <- c mod d
        GET     $7,rR
        BZ      $7,2F           % if r == 0 -> done!
        SET     $5,$2           % c <- d
        SET     $2,$7           % d <- r
        SET     $8,$3           % t <- a'
        SET     $3,$0           % a' <- a
        MUL     $9,$6,$0        % q * a
        SUB     $0,$8,$9        % a <- t - q * a
        SET     $8,$4           % t <- b'
        SET     $4,$1           % b' <- b
        MUL     $9,$6,$1        % q * b
        SUB     $1,$8,$9        % b <- t - q * b
        JMP     1B
2H      POP     3,0             % caller hole <- $2 (d), hole+1 <- $0 (a), hole+2 <- $1 (b)

% Print signed 64-bit integer ($0)
PrintInt PUT    rD,0
        LDA     $1,NumBuf+30
        SET     $2,0; STBU $2,$1,1
        SET     $4,0            % isNeg = 0
        PBNN    $0,1F
        SET     $4,1
        NEG     $0,0,$0
1H      DIVU    $0,$0,10
        GET     $3,rR; ADDU $3,$3,'0'
        STBU    $3,$1,0; SUBU $1,$1,1
        PBNZ    $0,1B
        BZ      $4,2F
        SET     $3,'-'
        STBU    $3,$1,0; SUBU $1,$1,1
2H      ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
