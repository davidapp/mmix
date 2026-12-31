% TAOCP Vol. 4A, Section 7.2.1.5 - Algorithm H (Set Partitions / Bell Numbers)
% Generates all B_4 = 15 set partitions of {1, 2, 3, 4} as restricted growth
% strings using Knuth's exact Algorithm 7.2.1.5H:
%   0000 0001 0010 0011 0012 0100 0101 0102 0110 0111 0112 0120 0121 0122 0123

        LOC     Data_Segment
        GREG    @
N       IS      4
A       OCTA    0,0,0,0,0       % 1-based a[1..4] = 0
B       OCTA    0,1,1,1,1       % 1-based b[1..4] = 1
Hdr     BYTE    "7.2.1.5H Set Partitions B(4)=15:",10,0
StrBuf  BYTE    "0000",0
Sp      BYTE    " ",0
NL      BYTE    10,0

        LOC     #100
Main    LDA     $255,Hdr; TRAP 0,Fputs,StdOut
        LDA     $0,A
        LDA     $1,B
        LDA     $2,StrBuf
        SET     $3,1            % m = 1
        SET     $4,0            % emitted count

% --- H2: Visit a[1..N] ---
H2      BZ      $4,1F
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
1H      ADDU    $4,$4,1
        LDO     $5,$0,8;  ADDU $5,$5,'0'; STBU $5,$2,0
        LDO     $5,$0,16; ADDU $5,$5,'0'; STBU $5,$2,1
        LDO     $5,$0,24; ADDU $5,$5,'0'; STBU $5,$2,2
        LDO     $5,$0,32; ADDU $5,$5,'0'; STBU $5,$2,3
        SET     $255,$2; TRAP 0,Fputs,StdOut

        LDO     $5,$0,32        % a[N]
        CMP     $255,$5,$3      % if a[N] == m goto H4
        BZ      $255,H4

% --- H3: Increase a[N] ---
        ADDU    $5,$5,1
        STO     $5,$0,32
        JMP     H2

% --- H4: Find largest j < N with a[j] != b[j] ---
H4      SET     $6,N-1          % j = N - 1
H4Lp    SLU     $7,$6,3
        LDO     $8,$0,$7        % a[j]
        LDO     $9,$1,$7        % b[j]
        CMP     $255,$8,$9
        BNZ     $255,H5
        SUB     $6,$6,1
        JMP     H4Lp

% --- H5: Increase a[j] (or terminate if j == 1) ---
H5      CMP     $255,$6,1
        BZ      $255,Done
        ADDU    $8,$8,1         % a[j] <- a[j] + 1
        STO     $8,$0,$7

% --- H6: Zero out a[j+1..N] and update b[j+1..N-1] and m ---
        SET     $3,$9           % m <- b[j] + (a[j] == b[j] ? 1 : 0)
        CMP     $255,$8,$9
        BNZ     $255,1F
        ADDU    $3,$3,1
1H      ADDU    $6,$6,1         % j <- j + 1
        SET     $10,0
H6Lp    CMP     $255,$6,N
        BNN     $255,H6End
        SLU     $7,$6,3
        STO     $10,$0,$7       % a[j] <- 0
        STO     $3,$1,$7        % b[j] <- m
        ADDU    $6,$6,1
        JMP     H6Lp
H6End   STO     $10,$0,32       % a[N] <- 0
        JMP     H2

Done    LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0
