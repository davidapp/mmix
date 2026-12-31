% TAOCP Vol. 1, Section 1.3.3 - Programs I & J (Invert a Permutation In-Place)
% Runs BOTH Knuth Algorithm I and Algorithm J on X[1..6] = [6, 2, 1, 5, 4, 3],
% verifying both produce the exact in-place inverse [3, 2, 6, 5, 4, 1].

        LOC     Data_Segment
        GREG    @
N       IS      6
XI      OCTA    0,6,2,1,5,4,3   % 1-based array for Algorithm I
XJ      OCTA    0,6,2,1,5,4,3   % 1-based array for Algorithm J
LblI    BYTE    "Algorithm 1.3.3I inverse: ",0
LblJ    BYTE    "Algorithm 1.3.3J inverse: ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    % --- Run Algorithm I on XI ---
        LDA     $1,XI
        SET     $2,N
        PUSHJ   $0,InvertI
        LDA     $255,LblI; TRAP 0,Fputs,StdOut
        LDA     $1,XI
        SET     $2,N
        PUSHJ   $0,PrintArr

        % --- Run Algorithm J on XJ ---
        LDA     $1,XJ
        SET     $2,N
        PUSHJ   $0,InvertJ
        LDA     $255,LblJ; TRAP 0,Fputs,StdOut
        LDA     $1,XJ
        SET     $2,N
        PUSHJ   $0,PrintArr

        SET     $255,0
        TRAP    0,Halt,0

% --- TAOCP Algorithm 1.3.3I: InvertI($0=base, $1=n) ---
% m=$2, j=$3, i=$4
InvertI SET     $2,$1           % I1: m <- n
        NEG     $3,0,1          % j <- -1
I2      SLU     $5,$2,3
        LDO     $4,$0,$5        % i <- X[m]
        BN      $4,I5           % if i < 0 goto I5
I3      SLU     $5,$2,3
        STO     $3,$0,$5        % X[m] <- j
        NEG     $3,0,$2         % j <- -m
        SET     $2,$4           % m <- i
        SLU     $5,$2,3
        LDO     $4,$0,$5        % i <- X[m]
        BP      $4,I3           % I4: if i > 0 goto I3
        SET     $4,$3           % i <- j
I5      NEG     $6,0,$4         % -i
        SLU     $5,$2,3
        STO     $6,$0,$5        % X[m] <- -i
        SUB     $2,$2,1         % I6: m <- m - 1
        PBP     $2,I2
        POP     0,0

% --- TAOCP Algorithm 1.3.3J: InvertJ($0=base, $1=n) ---
% k/m=$2, j=$3, i=$4
InvertJ SET     $2,$1           % J1: negate all X[1..n]
J1      SLU     $5,$2,3
        LDO     $4,$0,$5
        NEG     $4,0,$4
        STO     $4,$0,$5
        SUB     $2,$2,1
        PBP     $2,J1
        SET     $2,$1           % m <- n
J2      SET     $3,$2           % J2: j <- m
J3      SLU     $5,$3,3
        LDO     $4,$0,$5        % i <- X[j]
        BNP     $4,J4           % if i <= 0 goto J4
        SET     $3,$4           % j <- i
        JMP     J3
J4      NEG     $6,0,$4         % -i
        SLU     $7,$6,3         % 8*(-i)
        LDO     $8,$0,$7        % X[-i]
        SLU     $5,$3,3
        STO     $8,$0,$5        % X[j] <- X[-i]
        STO     $2,$0,$7        % X[-i] <- m
        SUB     $2,$2,1         % J5: m <- m - 1
        PBP     $2,J2
        POP     0,0

% PrintArr($0=base, $1=n) prints X[1..n] space-separated + newline
PrintArr GET    $2,rJ
        SET     $3,1
1H      SLU     $4,$3,3
        LDO     $6,$0,$4
        PUSHJ   $5,PrintUInt
        CMP     $255,$3,$1
        BZ      $255,2F
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
        ADDU    $3,$3,1
        JMP     1B
2H      LDA     $255,NL; TRAP 0,Fputs,StdOut
        PUT     rJ,$2
        POP     0,0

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
