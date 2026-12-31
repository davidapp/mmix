% TAOCP Vol. 2, Section 4.5.3 Exercise 14 / Concrete Math §4.5 [M24]
% Stern-Brocot Tree Best Rational Approximation to sqrt(2) with Denominator <= 100!
%   Descends Stern-Brocot mediants (a+c)/(b+d) comparing (p/q)^2 vs 2 (exact integer p^2 vs 2*q^2!),
%   tracking closest fraction within denominator budget <= 100:
%     Exact best rational approximation to sqrt(2) with q <= 100 is 140/99 (140^2 - 2*99^2 = -2)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 4.5.3-14 [M24] Stern-Brocot sqrt(2) (q<=100): ",0
Slash   BYTE    "/",0
Mid     BYTE    " (p^2-2q^2=",0
End     BYTE    ")",10,0
Minus   BYTE    "-",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    % Interval [a/b, c/d] = [0/1, 1/0]
        SET     $0,0            % a
        SET     $1,1            % b
        SET     $2,1            % c
        SET     $3,0            % d
        SET     $4,1            % bestP = 1
        SET     $5,1            % bestQ = 1

Loop    ADD     $6,$0,$2        % p = a + c (mediant num)
        ADD     $7,$1,$3        % q = b + d (mediant den)
        CMP     $255,$7,100
        BP      $255,Done       % exceeded max denominator 100

        % Update best if |p^2 - 2*q^2| / q^2 < |bestP^2 - 2*bestQ^2| / bestQ^2
        % Compare exact cross-multiplied |p^2 - 2q^2| * bestQ^2 < |bestP^2 - 2bestQ^2| * q^2!
        MUL     $8,$6,$6        % p^2
        MUL     $9,$7,$7        % q^2
        SL      $10,$9,1        % 2*q^2
        SUB     $11,$8,$10      % diffCur = p^2 - 2*q^2
        SET     $12,$11
        BNN     $12,1F
        NEG     $12,0,$12       % |diffCur|

1H      MUL     $13,$4,$4       % bestP^2
        MUL     $14,$5,$5       % bestQ^2
        SL      $15,$14,1
        SUB     $15,$13,$15
        BNN     $15,2F
        NEG     $15,0,$15       % |diffBest|

2H      MUL     $16,$12,$14     % |diffCur| * bestQ^2
        MUL     $17,$15,$9      % |diffBest| * q^2
        CMP     $255,$16,$17
        BNN     $255,StepSB
        SET     $4,$6           % new bestP = p
        SET     $5,$7           % new bestQ = q

StepSB  % Descend left if p^2 > 2*q^2 (c=p, d=q), else right (a=p, b=q)
        BP      $11,GoLeft
        SET     $0,$6
        SET     $1,$7
        JMP     Loop
GoLeft  SET     $2,$6
        SET     $3,$7
        JMP     Loop

Done    % Compute Pell residual p^2 - 2*q^2
        MUL     $6,$4,$4
        MUL     $7,$5,$5
        SL      $7,$7,1
        SUB     $6,$6,$7

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $8,$4
        PUSHJ   $7,PrintSInt
        LDA     $255,Slash
        TRAP    0,Fputs,StdOut
        SET     $8,$5
        PUSHJ   $7,PrintSInt
        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        SET     $8,$6
        PUSHJ   $7,PrintSInt
        LDA     $255,End
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

PrintSInt BNN   $0,1F
        NEG     $0,0,$0
        LDA     $255,Minus
        TRAP    0,Fputs,StdOut
1H      PUT     rD,0
        LDA     $1,NumBuf+30
        SET     $2,0
        STBU    $2,$1,1
2H      DIVU    $0,$0,10
        GET     $3,rR
        ADDU    $3,$3,'0'
        STBU    $3,$1,0
        SUBU    $1,$1,1
        PBNZ    $0,2B
        ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
