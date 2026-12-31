% TAOCP Vol. 4A, Section 7.2.1.6 - Algorithm P (Nested Parentheses / Catalan Trees)
% Knuth's loopless-amortized Algorithm 7.2.1.6P generating ALL C_4 = 14 balanced
% parenthesis strings (equivalent to all 14 binary trees on 4 nodes):
%   ()()()() ... (((())))

        LOC     Data_Segment
        GREG    @
N       IS      4
TWO_N   IS      8
A       BYTE    ')',"()()()()",0    % A[0]=')' sentinel, A[1..8]="()()()()"
Hdr     BYTE    "7.2.1.6P Catalan C(4)=14 Balanced Parens:",10,0
Sp      BYTE    " ",0
NL      BYTE    10,0

        LOC     #100
Main    LDA     $255,Hdr; TRAP 0,Fputs,StdOut
        LDA     $0,A
        SET     $1,TWO_N-1      % P1: m <- 2n - 1 (7)
        SET     $2,0            % emitted count

% --- P2: Visit A[1..2n] ---
P2      ADDU    $255,$0,1       % NUL-terminated 8-char string A[1..8]
        TRAP    0,Fputs,StdOut
        ADDU    $2,$2,1
        CMP     $255,$2,7
        BZ      $255,1F
        CMP     $255,$2,14
        BZ      $255,1F
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
        JMP     P3
1H      LDA     $255,NL; TRAP 0,Fputs,StdOut

% --- P3: Easy case? ---
P3      SET     $3,')'
        STBU    $3,$0,$1        % A[m] <- ')'
        SUB     $4,$1,1         % m - 1
        LDBU    $5,$0,$4        % A[m-1]
        CMP     $255,$5,')'
        BNZ     $255,P4
        SET     $6,'('
        STBU    $6,$0,$4        % A[m-1] <- '('
        SET     $1,$4           % m <- m - 1
        JMP     P2

% --- P4: Find rightmost movable '(' ---
P4      SET     $4,$1; SUB $4,$4,1   % j <- m - 1
        SET     $7,TWO_N-1           % k <- 2n - 1
        SET     $3,')'
        SET     $6,'('
P4Lp    LDBU    $5,$0,$4        % A[j]
        CMP     $255,$5,'('
        BNZ     $255,P5
        STBU    $3,$0,$4        % A[j] <- ')'
        STBU    $6,$0,$7        % A[k] <- '('
        SUB     $4,$4,1         % j <- j - 1
        SUB     $7,$7,2         % k <- k - 2
        JMP     P4Lp

% --- P5: Increase (or terminate if j == 0) ---
P5      BZ      $4,Done
        STBU    $6,$0,$4        % A[j] <- '('
        SET     $1,TWO_N-1      % m <- 2n - 1
        JMP     P2

Done    SET     $255,0
        TRAP    0,Halt,0
