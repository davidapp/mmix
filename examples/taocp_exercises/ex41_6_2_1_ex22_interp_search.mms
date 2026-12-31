% TAOCP Vol. 3, Section 6.2.1 Exercise 22 [22]
% Interpolation Search (O(log log N) expected probes on uniform sorted tables).
% Searches Knuth's sorted 16-key table (1-based) for 61, 503, 908, 500:
%   Exact positions: 1, 7, 16, -1!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 6.2.1-22 [22] InterpSearch(61,503,908,500):",0
Sp      BYTE    " ",0
Minus   BYTE    "-",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Keys    OCTA    0,61,87,154,170,275,426,503,509,512,612,653,677,703,765,897,908
N       IS      16
Queries OCTA    61,503,908,500
NQ      IS      4

        LOC     #100
Main    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDA     $0,Queries
        SET     $1,0
1H      SL      $2,$1,3
        LDO     $4,$0,$2
        PUSHJ   $3,InterpSearch
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $5,$3
        PUSHJ   $4,PrintSInt
        ADD     $1,$1,1
        CMP     $255,$1,NQ
        BN      $255,1B

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% InterpSearch($0 = key) -> $0 = 1-based index or -1
InterpSearch LDA $1,Keys
        SET     $2,1            % lo = 1
        SET     $3,N            % hi = 16
1H      CMP     $255,$2,$3
        BP      $255,NotFound
        SL      $4,$2,3
        LDO     $5,$1,$4        % klo = Keys[lo]
        SL      $4,$3,3
        LDO     $6,$1,$4        % khi = Keys[hi]
        CMP     $255,$0,$5
        BN      $255,NotFound   % key < klo
        CMP     $255,$0,$6
        BP      $255,NotFound   % key > khi
        CMP     $255,$5,$6
        BNZ     $255,2F
        SET     $0,$2           % klo == khi == key
        POP     1,0
2H      % pos = lo + ((key - klo) * (hi - lo)) / (khi - klo)
        SUB     $7,$0,$5
        SUB     $8,$3,$2
        MUL     $7,$7,$8
        SUB     $9,$6,$5
        DIV     $7,$7,$9
        ADD     $7,$2,$7        % pos in [lo..hi]
        SL      $4,$7,3
        LDO     $8,$1,$4        % Keys[pos]
        CMP     $255,$8,$0
        BZ      $255,Found
        BN      $255,GoHi
        SUB     $3,$7,1         % hi = pos - 1
        JMP     1B
GoHi    ADD     $2,$7,1         % lo = pos + 1
        JMP     1B
Found   SET     $0,$7
        POP     1,0
NotFound NEG    $0,0,1
        POP     1,0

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
