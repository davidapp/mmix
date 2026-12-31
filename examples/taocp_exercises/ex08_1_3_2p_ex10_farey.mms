% TAOCP Vol. 1 Fasc. 1, Section 1.3.2' Exercise 10 [21]
% Farey Sequence F_n Generator using the exact Haros/Cauchy next-fraction recurrence:
%   Given consecutive a/b and c/d in F_n, k = floor((n + b) / d),
%   next fraction is (k*c - a) / (k*d - b).
% Generates F_5: 0/1 1/5 1/4 1/3 2/5 1/2 3/5 2/3 3/4 4/5 1/1 (11 terms).

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.2'-10 [21] Farey F_5:",0
Sp      BYTE    " ",0
Slash   BYTE    "/",0
CntLbl  BYTE    " (n=",0
End     BYTE    ")",10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut

        SET     $0,5            % n = 5
        SET     $1,0            % a = 0
        SET     $2,1            % b = 1
        SET     $3,1            % c = 1
        SET     $4,5            % d = n = 5
        SET     $5,1            % count = 1

        % Print initial 0/1
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $7,$1
        PUSHJ   $6,PrintUInt
        LDA     $255,Slash
        TRAP    0,Fputs,StdOut
        SET     $7,$2
        PUSHJ   $6,PrintUInt

1H      CMP     $255,$3,$0
        BP      $255,2F
        % Print c/d
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $7,$3
        PUSHJ   $6,PrintUInt
        LDA     $255,Slash
        TRAP    0,Fputs,StdOut
        SET     $7,$4
        PUSHJ   $6,PrintUInt
        ADD     $5,$5,1
        CMP     $255,$3,1
        BNZ     $255,3F
        CMP     $255,$4,1
        BZ      $255,2F         % reached 1/1

3H      % k = floor((n + b) / d)
        ADD     $6,$0,$2
        DIV     $6,$6,$4
        MUL     $7,$6,$3
        SUB     $7,$7,$1        % p = k*c - a
        MUL     $8,$6,$4
        SUB     $8,$8,$2        % q = k*d - b
        SET     $1,$3           % a = c
        SET     $2,$4           % b = d
        SET     $3,$7           % c = p
        SET     $4,$8           % d = q
        JMP     1B

2H      LDA     $255,CntLbl
        TRAP    0,Fputs,StdOut
        SET     $7,$5
        PUSHJ   $6,PrintUInt
        LDA     $255,End
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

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
