% TAOCP Vol. 1 Fasc. 1, Section 1.3.1' Exercise 26 [24]
% Epsilon-Tolerant Floating Comparison via MMIX rE (FEQLE / FCMPE / FUNE):
%   Knuth's "approximately equal" u ~ v (eps): |u - v| <= eps * 2^{max(e_u, e_v)}.
%   With u = 1.0, v = 1.0 + 2^-10, eps1 = 2^-9 (loose -> FEQLE=1, FCMPE=0),
%   eps2 = 2^-12 (tight -> FEQLE=0, FCMPE=-1), and NaN -> FUNE=1!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.1'-26 [24] rE Epsilon: loose(eq,cmp)=",0
Mid1    BYTE    ",",0
Mid2    BYTE    " | tight(eq,cmp)=",0
Mid3    BYTE    " | FUNE(NaN)=",0
Minus   BYTE    "-",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
ValU    OCTA    #3FF0000000000000   % 1.0
ValV    OCTA    #3FF0040000000000   % 1.0 + 2^-10
EpsLo   OCTA    #3F60000000000000   % 2^-9  (>= diff 2^-10)
EpsHi   OCTA    #3F30000000000000   % 2^-12 (<  diff 2^-10)
ValNaN  OCTA    #7FF8000000000000   % quiet NaN

        LOC     #100
Main    LDOU    $0,ValU
        LDOU    $1,ValV

        LDOU    $2,EpsLo
        PUT     rE,$2
        FEQLE   $3,$0,$1        % 1 (equal within 2^-9)
        FCMPE   $4,$0,$1        % 0

        LDOU    $2,EpsHi
        PUT     rE,$2
        FEQLE   $5,$0,$1        % 0 (not equal within 2^-12)
        FCMPE   $6,$0,$1        % -1 (u < v)

        LDOU    $2,ValNaN
        FUNE    $7,$0,$2        % 1 (unordered with NaN)

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $9,$3
        PUSHJ   $8,PrintSInt
        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        SET     $9,$4
        PUSHJ   $8,PrintSInt
        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        SET     $9,$5
        PUSHJ   $8,PrintSInt
        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        SET     $9,$6
        PUSHJ   $8,PrintSInt
        LDA     $255,Mid3
        TRAP    0,Fputs,StdOut
        SET     $9,$7
        PUSHJ   $8,PrintSInt
        LDA     $255,NL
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
