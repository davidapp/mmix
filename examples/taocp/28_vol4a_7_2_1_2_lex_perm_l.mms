% TAOCP Vol. 4A, Section 7.2.1.2 - Algorithm L (Lexicographic Permutations)
% Generates all 4! = 24 permutations of (1, 2, 3, 4) in exact lexicographic order
% from 1234 to 4321 using Knuth's classic Algorithm 7.2.1.2L (Narayana Pandita).

        LOC     Data_Segment
        GREG    @
N       IS      4
A       BYTE    0,'1','2','3','4',0   % 1-based A[1..4], A[0]=0 sentinel
Hdr     BYTE    "TAOCP 7.2.1.2L (24 Lex Permutations):",10,0
Sp      BYTE    " ",0
NL      BYTE    10,0

        LOC     #100
Main    LDA     $255,Hdr; TRAP 0,Fputs,StdOut
        LDA     $0,A            % base of A[0..4]
        SET     $1,0            % emitted count

% --- L1: Visit current permutation A[1..N] ---
L1      ADDU    $255,$0,1       % pointer to A[1] (NUL-terminated 4-char string!)
        TRAP    0,Fputs,StdOut
        ADDU    $1,$1,1
        AND     $2,$1,7         % newline every 8 perms, else space
        BZ      $2,1F
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
        JMP     L2
1H      LDA     $255,NL; TRAP 0,Fputs,StdOut

% --- L2: Find largest j < N with A[j] < A[j+1] ---
L2      SET     $3,N-1          % j <- N - 1
L2Lp    LDBU    $4,$0,$3        % A[j]
        ADDU    $5,$3,1
        LDBU    $6,$0,$5        % A[j+1]
        CMP     $255,$4,$6
        BN      $255,L3         % found A[j] < A[j+1]!
        SUB     $3,$3,1
        PBP     $3,L2Lp
        JMP     Done            % j == 0 -> all 24 permutations visited!

% --- L3: Find largest l > j with A[j] < A[l], swap A[j] <-> A[l] ---
L3      SET     $7,N            % l <- N
L3Lp    LDBU    $8,$0,$7        % A[l]
        CMP     $255,$4,$8
        BN      $255,L3Swp
        SUB     $7,$7,1
        JMP     L3Lp
L3Swp   STBU    $8,$0,$3        % swap A[j] <-> A[l]
        STBU    $4,$0,$7

% --- L4: Reverse suffix A[j+1 .. N] ---
L4      ADDU    $9,$3,1         % k <- j + 1
        SET     $10,N           % l <- N
L4Lp    CMP     $255,$9,$10
        BNN     $255,L1
        LDBU    $11,$0,$9
        LDBU    $12,$0,$10
        STBU    $12,$0,$9
        STBU    $11,$0,$10
        ADDU    $9,$9,1
        SUB     $10,$10,1
        JMP     L4Lp

Done    SET     $255,0
        TRAP    0,Halt,0
