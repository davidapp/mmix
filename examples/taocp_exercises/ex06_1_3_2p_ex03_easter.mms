% TAOCP Vol. 1, Section 1.3.2 Exercise 14 / Fasc. 1 Section 1.3.2' [22]
% Date of Easter Sunday (Algorithm E — Anonymous Gregorian Computus).
% Computes exact Gregorian Easter Sunday for 1950, 2000, 2024, 2025, 2026:
%   1950-04-09, 2000-04-23, 2024-03-31, 2025-04-20, 2026-04-05.

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.2'-3 [22] Easter:",0
Sp      BYTE    " ",0
Dash    BYTE    "-",0
ZeroCh  BYTE    "0",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Years   OCTA    1950,2000,2024,2025,2026
NYears  IS      5

        LOC     #100
Main    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDA     $0,Years
        SET     $1,0
1H      SL      $2,$1,3
        LDO     $3,$0,$2        % $3 = Y
        SET     $5,$3
        PUSHJ   $4,Easter       % returns $4 = month, $5 = day

        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $7,$3
        PUSHJ   $6,PrintUInt
        LDA     $255,Dash
        TRAP    0,Fputs,StdOut
        LDA     $255,ZeroCh
        TRAP    0,Fputs,StdOut
        SET     $7,$4           % month (3 or 4)
        PUSHJ   $6,PrintUInt
        LDA     $255,Dash
        TRAP    0,Fputs,StdOut
        CMP     $255,$5,10
        BNN     $255,2F
        LDA     $255,ZeroCh
        TRAP    0,Fputs,StdOut
2H      SET     $7,$5           % day
        PUSHJ   $6,PrintUInt

        ADD     $1,$1,1
        CMP     $255,$1,NYears
        BN      $255,1B

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% TAOCP Algorithm E: Easter($0 = Y) -> $0 = month (3 or 4), $1 = day (1..31)
Easter  DIV     $1,$0,19
        GET     $1,rR
        ADD     $1,$1,1         % E1: G = (Y mod 19) + 1 (Golden number)
        DIV     $2,$0,100
        ADD     $2,$2,1         % E2: C = floor(Y/100) + 1 (Century)
        MUL     $3,$2,3
        DIV     $3,$3,4
        SUB     $3,$3,12        % E3: X = floor(3C/4) - 12 (dropped leap years)
        MUL     $4,$2,8
        ADD     $4,$4,5
        DIV     $4,$4,25
        SUB     $4,$4,5         %     Z = floor((8C+5)/25) - 5 (lunar sync)
        MUL     $5,$0,5
        DIV     $5,$5,4
        SUB     $5,$5,$3
        SUB     $5,$5,10        % E4: D = floor(5Y/4) - X - 10 (Sunday)
        MUL     $6,$1,11
        ADD     $6,$6,20
        ADD     $6,$6,$4
        SUB     $6,$6,$3
        DIV     $7,$6,30
        GET     $6,rR           % E5: E = (11G + 20 + Z - X) mod 30
        BNN     $6,1F
        ADD     $6,$6,30
1H      CMP     $255,$6,25
        BNZ     $255,2F
        CMP     $255,$1,11
        BNP     $255,3F
        ADD     $6,$6,1
        JMP     3F
2H      CMP     $255,$6,24
        BNZ     $255,3F
        ADD     $6,$6,1
3H      SET     $7,44
        SUB     $7,$7,$6        % E6: N = 44 - E (full moon)
        CMP     $255,$7,21
        BNN     $255,4F
        ADD     $7,$7,30
4H      ADD     $8,$5,$7
        DIV     $9,$8,7
        GET     $8,rR           % (D + N) mod 7
        BNN     $8,5F
        ADD     $8,$8,7
5H      ADD     $7,$7,7
        SUB     $7,$7,$8        % E7: N = N + 7 - ((D + N) mod 7)
        CMP     $255,$7,31
        BP      $255,6F
        SET     $0,$7           % E8: day -> $5 (caller), month -> $4 (hole on POP 2,0)
        SET     $1,3            % March
        POP     2,0
6H      SUB     $0,$7,31        % day = N - 31 -> $5 (caller)
        SET     $1,4            % April -> $4 (hole on POP 2,0)
        POP     2,0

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
