% TAOCP Vol. 1 Fasc. 1, Section 1.3.2' - Program P (Table of 500 Primes)
% Computes the first 500 primes (2 .. 3571) into memory as wydes and prints
% Knuth's classic 50x10 column-major prime table to StdOut.

L       IS      500             % number of primes to find
t       IS      $255
n       IS      $1              % candidate odd integer
q       IS      $2              % quotient n / PRIME[k]
r       IS      $3              % remainder n mod PRIME[k]
jj      IS      $4              % 2*j byte offset into PRIME table
kk      IS      $5              % 2*k trial divisor offset
pk      IS      $6              % PRIME[k]
mm      IS      $7              % row counter for printing

        LOC     Data_Segment
        GREG    @
Title   BYTE    "First Five Hundred Primes (TAOCP Program P):",10,0
Buf     BYTE    "     ",0       % 5-char formatted slot (space + 4 digits)
NewLn   BYTE    10,0
PRIME1  WYDE    2               % PRIME[0] = 2
        LOC     PRIME1+2*L      % reserve 500 wydes (1000 bytes)

        LOC     #100
Main    PUT     rD,0            % ensure high dividend rD = 0
        LDA     $8,PRIME1       % $8 = &PRIME[0]
        SET     n,3             % P1: first odd candidate = 3
        SET     jj,2            % byte offset for PRIME[1]
        SET     $9,2*L          % byte limit = 1000
P2      STWU    n,$8,jj         % P2: PRIME[j] <- n
        ADDU    jj,jj,2         % P3: j <- j + 1
        CMP     t,jj,$9
        BZ      t,Print         % done when 500 primes stored
P4      ADDU    n,n,2           % P4: advance n to next odd integer
        SET     kk,2            % P5: start trial division at PRIME[1] = 3
P6      LDWU    pk,$8,kk        % P6: pk = PRIME[k]
        DIVU    q,n,pk          % q = n / pk, rR = n mod pk
        GET     r,rR
        BZ      r,P4            % P7: composite -> try next odd n
        CMP     t,q,pk          % P8: if q <= pk then n is prime!
        BNP     t,P2
        ADDU    kk,kk,2         % k <- k + 1
        JMP     P6

% Print all 500 primes in 50 rows x 10 columns (TAOCP column-major)
Print   LDA     $255,Title
        TRAP    0,Fputs,StdOut
        SET     mm,0            % row = 0..49
        SET     $10,50          % 50 rows
RowLoop SET     $11,0           % col = 0..9
ColLoop MUL     $12,$11,50      % idx = col*50 + row
        ADDU    $12,$12,mm
        SLU     $12,$12,1       % byte offset = 2*idx
        LDWU    $13,$8,$12      % load prime
        LDA     $14,Buf+4       % format 4 zero-padded digits
        SET     $15,4
DigLoop DIVU    $13,$13,10
        GET     $16,rR
        ADDU    $16,$16,'0'
        STBU    $16,$14,0
        SUBU    $14,$14,1
        SUB     $15,$15,1
        PBP     $15,DigLoop
        LDA     $255,Buf
        TRAP    0,Fputs,StdOut
        ADDU    $11,$11,1
        CMP     t,$11,10
        PBN     t,ColLoop
        LDA     $255,NewLn
        TRAP    0,Fputs,StdOut
        ADDU    mm,mm,1
        CMP     t,mm,$10
        PBN     t,RowLoop
        SET     $255,0
        TRAP    0,Halt,0
