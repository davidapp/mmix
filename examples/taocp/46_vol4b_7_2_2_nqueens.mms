% TAOCP Vol. 4B, Section 7.2.2 - Bitwise Backtracking N-Queens Solver
% Knuth's high-speed bitmask backtracking for N-Queens using lowest-set-bit
% isolation (p = avail & -avail) and diagonal bit-shifts (ld<<1, rd>>1).
% Computes exact solution counts for N=4 (2), N=6 (4), and N=8 (92)!

        LOC     Data_Segment
        GREG    @
S4      BYTE    "7.2.2 N-Queens: N=4 -> ",0
S6      BYTE    ", N=6 -> ",0
S8      BYTE    ", N=8 -> ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    % N = 4 -> 2 solutions
        LDA     $255,S4; TRAP 0,Fputs,StdOut
        SET     $1,#f; SET $2,0; SET $3,0; SET $4,0
        PUSHJ   $0,Queens
        SET     $2,$0; PUSHJ $1,PrintUInt

        % N = 6 -> 4 solutions
        LDA     $255,S6; TRAP 0,Fputs,StdOut
        SET     $1,#3f; SET $2,0; SET $3,0; SET $4,0
        PUSHJ   $0,Queens
        SET     $2,$0; PUSHJ $1,PrintUInt

        % N = 8 -> 92 solutions!
        LDA     $255,S8; TRAP 0,Fputs,StdOut
        SET     $1,#ff; SET $2,0; SET $3,0; SET $4,0
        PUSHJ   $0,Queens
        SET     $2,$0; PUSHJ $1,PrintUInt

        LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% --- Queens($0=allMask, $1=cols, $2=ld, $3=rd) -> solution count in $0 ---
Queens  CMP     $255,$1,$0      % if cols == allMask -> found 1 complete placement!
        BNZ     $255,QRec
        SET     $0,1
        POP     1,0

QRec    GET     $4,rJ
        SET     $5,0            % total = 0
        OR      $6,$1,$2
        OR      $6,$6,$3        % occupied = cols | ld | rd
        ANDN    $6,$0,$6        % avail = allMask & ~occupied
QLp     BZ      $6,QDone
        NEG     $7,0,$6
        AND     $7,$6,$7        % p = avail & -avail (lowest free column bit)
        SUBU    $6,$6,$7        % avail -= p
        % Recurse: Queens(allMask, cols|p, (ld|p)<<1, (rd|p)>>1)
        SET     $9,$0
        OR      $10,$1,$7
        OR      $11,$2,$7; SLU $11,$11,1
        OR      $12,$3,$7; SRU $12,$12,1
        PUSHJ   $8,Queens
        ADDU    $5,$5,$8        % total += subcount
        JMP     QLp

QDone   SET     $0,$5
        PUT     rJ,$4
        POP     1,0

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
