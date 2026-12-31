% TAOCP Vol. 2, Section 4.5.1 Exercise 6 [22]
% Exact Signed Reduced Rational Arithmetic (Henrici GCD-Reduced Fraction Engine):
%   Represents q = p / r with r > 0 and gcd(|p|, r) = 1.
%   1) Computes exact 10th Harmonic number H_10 = 1/1 + 1/2 + ... + 1/10 = 7381/2520!
%   2) Computes exact Leibniz alternating sum sum_{k=1..8} (-1)^{k-1}/k = 1 - 1/2 + 1/3 - ... - 1/8 = 533/840!
%   3) Computes difference (7381/2520) - (533/840) = 5782/2520 = 413/180!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 4.5.1-6 [22] Exact Rationals: H_10=",0
M1      BYTE    ", AltH_8=",0
M2      BYTE    ", H_10-AltH_8=",0
Slash   BYTE    "/",0
Minus   BYTE    "-",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8

        LOC     #100
Main    % 1) H_10 = sum_{k=1..10} 1/k
        SET     $0,0            % num = 0
        SET     $1,1            % den = 1
        SET     $2,1            % k = 1..10
1H      SET     $4,$0
        SET     $5,$1
        SET     $6,1
        SET     $7,$2
        PUSHJ   $3,RatAdd       % $3=num, $4=den
        SET     $0,$3
        SET     $1,$4
        ADD     $2,$2,1
        CMP     $255,$2,10
        BNP     $255,1B

        % 2) AltH_8 = sum_{k=1..8} (-1)^(k-1) / k
        SET     $2,0            % altNum
        SET     $3,1            % altDen
        SET     $4,1            % k = 1..8
        SET     $5,1            % sign = +1, -1, ...
2H      SET     $7,$2
        SET     $8,$3
        SET     $9,$5
        SET     $10,$4
        PUSHJ   $6,RatAdd
        SET     $2,$6
        SET     $3,$7
        NEG     $5,0,$5
        ADD     $4,$4,1
        CMP     $255,$4,8
        BNP     $255,2B

        % 3) Diff = H_10 - AltH_8 = H_10 + (-altNum)/altDen
        SET     $5,$0
        SET     $6,$1
        NEG     $7,0,$2
        SET     $8,$3
        PUSHJ   $4,RatAdd       % $4=dNum, $5=dDen

        % Print all 3 exact reduced fractions
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $7,$0
        SET     $8,$1
        PUSHJ   $6,PrintRat

        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $7,$2
        SET     $8,$3
        PUSHJ   $6,PrintRat

        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $7,$4
        SET     $8,$5
        PUSHJ   $6,PrintRat

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% GCD($0=a >= 0, $1=b >= 0) -> $0 = gcd(a, b)
GCD     BZ      $1,1F
        DIVU    $2,$0,$1
        GET     $2,rR
        SET     $0,$1
        SET     $1,$2
        JMP     GCD
1H      POP     1,0

% RatAdd($0=p1, $1=q1, $2=p2, $3=q2) -> POP 2,0: $1=p (into hole), $0=q (into hole+1)
% Uses Henrici's overflow-minimizing formula: d1 = gcd(q1, q2), t = p1*(q2/d1) + p2*(q1/d1)!
RatAdd  GET     $4,rJ
        SET     $6,$1
        SET     $7,$3
        PUSHJ   $5,GCD          % $5 = d1 = gcd(q1, q2)
        DIV     $6,$3,$5        % q2 / d1
        DIV     $7,$1,$5        % q1 / d1
        MUL     $8,$0,$6
        MUL     $9,$2,$7
        ADD     $8,$8,$9        % t = p1*(q2/d1) + p2*(q1/d1)
        % d2 = gcd(|t|, d1)
        SET     $10,$8
        BNN     $10,1F
        NEG     $10,0,$10
1H      SET     $12,$10
        SET     $13,$5
        PUSHJ   $11,GCD         % $11 = d2
        DIV     $8,$8,$11       % p = t / d2
        DIV     $12,$5,$11      % d1 / d2
        MUL     $13,$7,$6       % (q1/d1)*(q2/d1)
        MUL     $0,$13,$5       % q = (q1/d1)*(q2/d1)*d1 / d2? Wait: q = (q1/d1) * (q2/d2)!
        DIV     $14,$3,$11      % wait: d2 divides d1, which divides q2 -> q2/d2 is exact!
        MUL     $0,$7,$14       % q = (q1/d1) * (q2/d2) -> caller hole+1
        SET     $1,$8           % p -> caller hole
        PUT     rJ,$4
        POP     2,0

PrintRat GET    $2,rJ
        SET     $4,$0
        PUSHJ   $3,PrintSInt
        LDA     $255,Slash
        TRAP    0,Fputs,StdOut
        SET     $4,$1
        PUSHJ   $3,PrintSInt
        PUT     rJ,$2
        POP     0,0

PrintSInt BNN   $0,1F
        GET     $1,rJ
        LDA     $255,Minus
        TRAP    0,Fputs,StdOut
        NEG     $0,0,$0
        PUT     rJ,$1
1H      LDA     $1,NumBuf
        ADD     $2,$1,31
        SET     $3,0
        STB     $3,$2,0
2H      DIVU    $0,$0,10
        GET     $4,rR
        ADD     $4,$4,'0'
        SUB     $2,$2,1
        STB     $4,$2,0
        BNZ     $0,2B
        SET     $255,$2
        TRAP    0,Fputs,StdOut
        POP     0,0
