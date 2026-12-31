% TAOCP Vol. 1 Fasc. 1, Section 1.3.2' Exercise 13 [24]
% Unix-Style Line / Word / Byte Counter (`wc`) & Vowel Tally on Multi-Line Text:
%   Finite-state machine (IN_WORD vs OUT_WORD) scanning a classic Knuth quote
%   for exact lines, words, bytes, and ASCII vowels!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.2'-13 [24] wc: lines=",0
M1      BYTE    ", words=",0
M2      BYTE    ", bytes=",0
M3      BYTE    ", vowels=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        GREG    @
Quote   BYTE    "Premature optimization is the root",10
        BYTE    "of all evil in programming.",10
        BYTE    "  -- Donald E. Knuth (TAOCP)",10,0

        LOC     #100
Main    LDA     $0,Quote
        SET     $1,0            % lines
        SET     $2,0            % words
        SET     $3,0            % bytes
        SET     $4,0            % vowels
        SET     $5,0            % inWord = 0

1H      LDBU    $6,$0,0
        BZ      $6,Done
        ADD     $3,$3,1         % bytes++
        CMP     $255,$6,10      % '\n'
        BNZ     $255,2F
        ADD     $1,$1,1         % lines++
2H      % Is whitespace (' ', '\t', '\n')?
        CMP     $255,$6,' '
        BZ      $255,IsWS
        CMP     $255,$6,9
        BZ      $255,IsWS
        CMP     $255,$6,10
        BZ      $255,IsWS
        % Non-whitespace: if !inWord, words++, inWord=1
        BNZ     $5,ChkVow
        ADD     $2,$2,1
        SET     $5,1
ChkVow  % Lowercase ASCII check for a,e,i,o,u: c_lo = c | 0x20
        OR      $7,$6,#20
        CMP     $255,$7,'a'
        BZ      $255,AddV
        CMP     $255,$7,'e'
        BZ      $255,AddV
        CMP     $255,$7,'i'
        BZ      $255,AddV
        CMP     $255,$7,'o'
        BZ      $255,AddV
        CMP     $255,$7,'u'
        BNZ     $255,NextCh
AddV    ADD     $4,$4,1
        JMP     NextCh
IsWS    SET     $5,0
NextCh  ADDU    $0,$0,1
        JMP     1B

Done    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $7,$1
        PUSHJ   $6,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $7,$2
        PUSHJ   $6,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $7,$3
        PUSHJ   $6,PrintUInt
        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        SET     $7,$4
        PUSHJ   $6,PrintUInt
        LDA     $255,NL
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
