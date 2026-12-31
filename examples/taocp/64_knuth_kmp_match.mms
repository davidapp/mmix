% Knuth-Morris-Pratt (KMP) Linear-Time String Matching Algorithm (Knuth 1977)
% Builds the O(m) prefix failure table pi[] for pattern "ababa" (pi = [0,0,1,2,3]),
% then scans text "ababcabababacabababa" in strict O(n+m) time without backtracking!
% Exact overlapping match positions: 5 7 13 15.

        LOC     Data_Segment
        GREG    @
Text    BYTE    "ababcabababacabababa",0
TLen    IS      @-Text-1
Pat     BYTE    "ababa",0
PLen    IS      @-Pat-1
Hdr     BYTE    "Knuth-Morris-Pratt KMP('ababa'): matches at ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
        GREG    @
Pi      LOC     @+64            % failure function pi[0..PLen-1]

        LOC     #100
Main    LDA     $0,Pat
        LDA     $1,Pi

        % --- Phase 1: Build prefix failure table pi[0..PLen-1] ---
        SET     $255,0; STO $255,$1,0   % pi[0] = 0
        SET     $2,1            % i = 1..PLen-1
        SET     $3,0            % k = matched prefix length
PiLp    CMP     $255,$2,PLen
        BNN     $255,DoMatch
        LDBU    $4,$0,$2        % Pat[i]
PiBack  BZ      $3,PiChk
        LDBU    $5,$0,$3        % Pat[k]
        CMP     $255,$4,$5
        BZ      $255,PiChk
        SUB     $6,$3,1; SLU $6,$6,3; LDO $3,$1,$6   % k <- pi[k-1]
        JMP     PiBack
PiChk   LDBU    $5,$0,$3
        CMP     $255,$4,$5
        BNZ     $255,PiSto
        ADDU    $3,$3,1
PiSto   SLU     $6,$2,3; STO $3,$1,$6   % pi[i] <- k
        ADDU    $2,$2,1
        JMP     PiLp

        % --- Phase 2: KMP linear scan of Text (strictly O(n), zero backtracking!) ---
DoMatch LDA     $255,Hdr; TRAP 0,Fputs,StdOut
        LDA     $7,Text
        SET     $2,0            % i = 0..TLen-1
        SET     $3,0            % q = matched pattern chars
        SET     $8,0            % match count
ScanLp  CMP     $255,$2,TLen
        BNN     $255,Done
        LDBU    $4,$7,$2        % Text[i]
ScBack  BZ      $3,ScChk
        LDBU    $5,$0,$3        % Pat[q]
        CMP     $255,$4,$5
        BZ      $255,ScChk
        SUB     $6,$3,1; SLU $6,$6,3; LDO $3,$1,$6   % q <- pi[q-1]
        JMP     ScBack
ScChk   LDBU    $5,$0,$3
        CMP     $255,$4,$5
        BNZ     $255,ScNxt
        ADDU    $3,$3,1
        CMP     $255,$3,PLen    % full pattern match?
        BNZ     $255,ScNxt
        % Match at start index (i - PLen + 1)!
        BZ      $8,1F
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
1H      ADDU    $8,$8,1
        SUB     $10,$2,PLen-1
        PUSHJ   $9,PrintUInt
        % Follow failure link to find overlapping matches too!
        SUB     $6,$3,1; SLU $6,$6,3; LDO $3,$1,$6
ScNxt   ADDU    $2,$2,1
        JMP     ScanLp

Done    LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

PrintUInt PUT   rD,0
        LDA     $1,NumBuf+30
        SET     $2,0; STBU $2,$1,1
1H      DIVU    $0,$0,10
        GET     $3,rR; ADDU $3,$3,'0'
        STBU    $3,$1,0; SUBU $1,$1,1
        PBNZ    $0,1B
        ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
