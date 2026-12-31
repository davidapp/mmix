% TAOCP Vol. 3, Section 5.2.3 - Program H (Heapsort, Floyd / Williams / Knuth)
% Exact implementation of TAOCP Algorithm 5.2.3H on Knuth's 16-key Chapter 5 array:
%   Phase 1 (l = floor(N/2)+1 down to 1): bottom-up max-heap construction
%   Phase 2 (r = N down to 2): extract max root to K[r] and sift-down

        LOC     Data_Segment
        GREG    @
N       IS      16
Arr     OCTA    0,503,87,512,61,908,170,897,275,653,426,154,509,612,677,765,703
        GREG    @
Lbl     BYTE    "5.2.3H Heapsort : ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $0,Arr          % base (1-based)
        % H1: Initialize l <- floor(N/2) + 1, r <- N
        SET     $1,N
        SRU     $1,$1,1
        ADDU    $1,$1,1         % l = 9
        SET     $2,N            % r = 16

H2      CMP     $255,$1,1       % if l > 1 -> heap creation phase
        BNP     $255,H2Ext
        SUB     $1,$1,1         % l <- l - 1
        SLU     $4,$1,3
        LDO     $3,$0,$4        % K <- K[l]
        JMP     H3

H2Ext   SLU     $4,$2,3         % extraction phase: K <- K[r], K[r] <- K[1]
        LDO     $3,$0,$4
        LDO     $5,$0,8         % K[1]
        STO     $5,$0,$4        % K[r] <- K[1]
        SUB     $2,$2,1         % r <- r - 1
        CMP     $255,$2,1       % if r == 1: K[1] <- K and terminate!
        BNZ     $255,H3
        STO     $3,$0,8
        JMP     Done

% --- H3-H8: Sift-down K starting at j <- l ---
H3      SET     $6,$1           % j <- l
H4      SET     $7,$6           % i <- j
        SLU     $6,$6,1         % j <- 2*j (left child)
        CMP     $255,$6,$2      % compare j vs r
        BZ      $255,H6         % j == r -> only left child exists
        BP      $255,H8         % j > r  -> leaf reached!
        % H5: Compare children K[j] vs K[j+1], pick larger
        SLU     $8,$6,3
        LDO     $9,$0,$8        % K[j]
        ADDU    $10,$8,8
        LDO     $11,$0,$10      % K[j+1]
        CMP     $255,$9,$11
        BNN     $255,H6         % K[j] >= K[j+1]
        ADDU    $6,$6,1         % j <- j + 1 (right child is larger)
H6      SLU     $8,$6,3
        LDO     $9,$0,$8        % K[j] (larger child)
        CMP     $255,$3,$9      % if K >= K[j] goto H8
        BNN     $255,H8
        % H7: Promote larger child up: K[i] <- K[j]
        SLU     $12,$7,3
        STO     $9,$0,$12
        JMP     H4
H8      SLU     $12,$7,3        % K[i] <- K
        STO     $3,$0,$12
        JMP     H2

Done    LDA     $255,Lbl; TRAP 0,Fputs,StdOut
        LDA     $1,Arr; SET $2,N
        PUSHJ   $0,PrintArr
        SET     $255,0
        TRAP    0,Halt,0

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
