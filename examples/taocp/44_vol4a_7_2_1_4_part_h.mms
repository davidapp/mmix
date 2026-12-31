% TAOCP Vol. 4A, Section 7.2.1.4 - Algorithm P (Partitions of an Integer)
% Generates all p(6) = 11 integer partitions of n = 6 in Knuth's exact reverse-
% lexicographic order:
%   6, 5+1, 4+2, 4+1+1, 3+3, 3+2+1, 3+1+1+1, 2+2+2, 2+2+1+1, 2+1+1+1+1, 1+1+1+1+1+1

        LOC     Data_Segment
        GREG    @
NVAL    IS      6
A       LOC     @+64            % 1-based a[0..7] (8 octas, 8-byte aligned)
Hdr     BYTE    "7.2.1.4P Integer Partitions p(6)=11:",10,0
Plus    BYTE    "+",0
Sep     BYTE    ", ",0
NL      BYTE    10,0
DigBuf  BYTE    "0",0

        LOC     #100
Main    LDA     $255,Hdr; TRAP 0,Fputs,StdOut
        LDA     $0,A            % base of a[0..7]
        SET     $255,0; STO $255,$0,0   % P1: a[0] = 0
        SET     $1,NVAL         % n = 6
        SET     $2,1            % m = 1
        SET     $8,0            % emitted count

% --- P2: Store the final part a[m] <- n ---
P2      SLU     $4,$2,3
        STO     $1,$0,$4        % a[m] <- n
        SET     $3,$2           % q <- m - (n == 1 ? 1 : 0)
        CMP     $255,$1,1
        BNZ     $255,P3
        SUB     $3,$3,1

% --- P3: Visit partition a[1..m] ---
P3      BZ      $8,1F
        LDA     $255,Sep; TRAP 0,Fputs,StdOut
1H      ADDU    $8,$8,1
        SET     $5,1            % i = 1..m
PrLp    SLU     $6,$5,3
        LDO     $7,$0,$6
        ADDU    $7,$7,'0'
        LDA     $9,DigBuf
        STBU    $7,$9,0
        SET     $255,$9; TRAP 0,Fputs,StdOut
        CMP     $255,$5,$2
        BZ      $255,PrDone
        LDA     $255,Plus; TRAP 0,Fputs,StdOut
        ADDU    $5,$5,1
        JMP     PrLp
PrDone  SLU     $4,$3,3
        LDO     $6,$0,$4        % a[q]
        CMP     $255,$6,2
        BNZ     $255,P5

% --- P4: Change 2 to 1 + 1 ---
        SET     $7,1
        STO     $7,$0,$4        % a[q] <- 1
        SUB     $3,$3,1         % q <- q - 1
        ADDU    $2,$2,1         % m <- m + 1
        SLU     $4,$2,3
        STO     $7,$0,$4        % a[m] <- 1
        JMP     P3

% --- P5: Decrease a[q] ---
P5      BZ      $3,Done         % q == 0 -> all partitions visited!
        SUB     $7,$6,1         % x <- a[q] - 1
        STO     $7,$0,$4        % a[q] <- x
        SUB     $1,$2,$3
        ADDU    $1,$1,1         % n <- m - q + 1
        ADDU    $2,$3,1         % m <- q + 1

% --- P6: Copy x if necessary ---
P6      CMP     $255,$1,$7      % while n > x
        BNP     $255,P2
        SLU     $4,$2,3
        STO     $7,$0,$4        % a[m] <- x
        ADDU    $2,$2,1         % m <- m + 1
        SUB     $1,$1,$7        % n <- n - x
        JMP     P6

Done    LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0
