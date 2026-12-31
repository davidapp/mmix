% TAOCP Vol. 1 Fasc. 1, Section 1.3.2' Exercise 23 [20]
% Gregorian Calendar Algorithms: Rata Die / Julian Day Number, Day-of-Week & Exact Days-Between!
%   Computes exact day-of-week (0=Sun..6=Sat) & Gregorian leap-year calendar arithmetic:
%     - 1938-01-10 (Donald E. Knuth's birthday!) -> Mon (1)
%     - 1969-07-20 (Apollo 11 Moon Landing)      -> Sun (0)
%     - 2000-02-29 (Century Leap Day!)           -> Tue (2)
%     - 2026-12-11                               -> Fri (5)
%   Also computes exact elapsed days from 1938-01-10 to 2026-12-11 and leap years in [1900..2000]!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.2'-23 [20] Calendar: Knuth=",0
M1      BYTE    ", Apollo11=",0
M2      BYTE    ", Y2KFeb29=",0
M3      BYTE    ", span_days=",0
M4      BYTE    ", leaps(1900..2000)=",0
NL      BYTE    10,0
DayNames BYTE   "Sun",0,"Mon",0,"Tue",0,"Wed",0,"Thu",0,"Fri",0,"Sat",0
NumBuf  LOC     @+32
        LOC     (@+7)&-8

        LOC     #100
Main    % 1) Knuth's birthday: 1938-01-10
        SET     $1,1938
        SET     $2,1
        SET     $3,10
        PUSHJ   $0,RataDie      % $0 = RD(1938-01-10)

        % 2) Apollo 11: 1969-07-20
        SET     $2,1969
        SET     $3,7
        SET     $4,20
        PUSHJ   $1,RataDie

        % 3) Century leap day: 2000-02-29
        SET     $3,2000
        SET     $4,2
        SET     $5,29
        PUSHJ   $2,RataDie

        % 4) 2026-12-11
        SET     $4,2026
        SET     $5,12
        SET     $6,11
        PUSHJ   $3,RataDie

        SUB     $4,$3,$0        % span_days = RD(2026-12-11) - RD(1938-01-10)

        % Count Gregorian leap years in [1900..2000] (1900 is NOT leap, 2000 IS leap -> 25!)
        SET     $5,1900
        SET     $6,0
1H      SET     $8,$5
        PUSHJ   $7,IsLeap
        ADD     $6,$6,$7
        ADD     $5,$5,1
        SET     $8,2000
        CMP     $255,$5,$8
        BNP     $255,1B

        % Print results (RD % 7 gives 0=Sun, 1=Mon, ..., 6=Sat!)
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        DIV     $7,$0,7
        GET     $7,rR
        SL      $7,$7,2
        LDA     $255,DayNames
        ADD     $255,$255,$7
        TRAP    0,Fputs,StdOut

        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        DIV     $7,$1,7
        GET     $7,rR
        SL      $7,$7,2
        LDA     $255,DayNames
        ADD     $255,$255,$7
        TRAP    0,Fputs,StdOut

        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        DIV     $7,$2,7
        GET     $7,rR
        SL      $7,$7,2
        LDA     $255,DayNames
        ADD     $255,$255,$7
        TRAP    0,Fputs,StdOut

        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        SET     $8,$4
        PUSHJ   $7,PrintUInt

        LDA     $255,M4
        TRAP    0,Fputs,StdOut
        SET     $8,$6
        PUSHJ   $7,PrintUInt

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% RataDie($0=y, $1=m, $2=d) -> $0 = Gregorian Rata Die (0001-01-01 = 1 = Monday!)
% Howard Hinnant / Rata Die closed formula: shift Jan/Feb to months 13/14 of y-1
RataDie CMP     $255,$1,3
        BNN     $255,1F
        SUB     $0,$0,1
        ADD     $1,$1,12
1H      SET     $3,365
        MUL     $4,$0,$3        % 365*y
        DIV     $5,$0,4
        ADD     $4,$4,$5        % + y/4
        DIV     $5,$0,100
        SUB     $4,$4,$5        % - y/100
        SET     $6,400
        DIV     $5,$0,$6
        ADD     $4,$4,$5        % + y/400
        % + (153*m - 457) / 5
        SET     $6,153
        MUL     $5,$1,$6
        SET     $6,457
        SUB     $5,$5,$6
        DIV     $5,$5,5
        ADD     $4,$4,$5
        ADD     $4,$4,$2        % + d
        SET     $6,306
        SUB     $0,$4,$6        % - 306 -> 0001-01-01 = 1 (Mon)
        POP     1,0

% IsLeap($0=y) -> $0 = 1 if Gregorian leap year else 0
IsLeap  SET     $1,400
        DIV     $2,$0,$1
        GET     $3,rR
        BZ      $3,Ret1
        DIV     $2,$0,100
        GET     $3,rR
        BZ      $3,Ret0
        AND     $3,$0,3
        BZ      $3,Ret1
Ret0    SET     $0,0
        POP     1,0
Ret1    SET     $0,1
        POP     1,0

PrintUInt LDA   $1,NumBuf
        ADD     $2,$1,31
        SET     $3,0
        STB     $3,$2,0
1H      DIVU    $0,$0,10
        GET     $4,rR
        ADD     $4,$4,'0'
        SUB     $2,$2,1
        STB     $4,$2,0
        BNZ     $0,1B
        SET     $255,$2
        TRAP    0,Fputs,StdOut
        POP     0,0
