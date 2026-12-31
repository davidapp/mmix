% TAOCP Vol. 4A, Section 7.2.1.3 - Algorithm L (Lexicographic Combinations)
% Generates all C(5, 3) = 10 combinations of {0, 1, 2, 3, 4} in Knuth's exact
% Algorithm 7.2.1.3L order:
%   012 013 023 123 014 024 124 034 134 234

        LOC     Data_Segment
        GREG    @
N       IS      5
T       IS      3
C       OCTA    0,0,1,2,5,0     % 1-based c[1..t]=0,1,2; sentinels c[t+1]=N, c[t+2]=0
Hdr     BYTE    "7.2.1.3L Combinations C(5,3): ",0
OutStr  BYTE    "000",0
Sp      BYTE    " ",0
NL      BYTE    10,0

        LOC     #100
Main    LDA     $255,Hdr; TRAP 0,Fputs,StdOut
        LDA     $0,C            % base of c[1..t+2]
        LDA     $1,OutStr
        SET     $2,0            % emitted count

% --- L2: Visit c[1..T] ---
L2      BZ      $2,1F
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
1H      ADDU    $2,$2,1
        LDO     $3,$0,8;  ADDU $3,$3,'0'; STBU $3,$1,0
        LDO     $3,$0,16; ADDU $3,$3,'0'; STBU $3,$1,1
        LDO     $3,$0,24; ADDU $3,$3,'0'; STBU $3,$1,2
        SET     $255,$1; TRAP 0,Fputs,StdOut

% --- L3: Find j such that c[j] + 1 != c[j+1] ---
        SET     $4,1            % j <- 1
L3      SLU     $5,$4,3
        LDO     $6,$0,$5        % c[j]
        ADDU    $7,$5,8
        LDO     $8,$0,$7        % c[j+1]
        ADDU    $9,$6,1         % c[j] + 1
        CMP     $255,$9,$8
        BNZ     $255,L4         % found j!
        SUB     $10,$4,1        % c[j] <- j - 1
        STO     $10,$0,$5
        ADDU    $4,$4,1         % j <- j + 1
        JMP     L3

% --- L4/L5: Done if j > T; else c[j] <- c[j] + 1 ---
L4      CMP     $255,$4,T
        BP      $255,Done
        STO     $9,$0,$5        % c[j] <- c[j] + 1
        JMP     L2

Done    LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0
