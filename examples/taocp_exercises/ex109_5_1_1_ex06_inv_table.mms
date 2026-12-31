% TAOCP Vol. 3, Section 5.1.1 Exercise 6 [20]
% Inversion Table <-> Permutation Bijection (Knuth's Classic §5.1.1 Example!):
%   Given permutation a = [5, 9, 1, 8, 2, 6, 4, 7, 3]:
%     1) Compute inversion table b[1..9] where b[j] = #{elements > j to the left of j}:
%        b = [2, 3, 6, 4, 0, 2, 2, 1, 0], total inversions = 20!
%     2) Reconstruct exact permutation a from b alone by inserting n..1 at position b[j]!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 5.1.1-6 [20] InvTable b=[",0
Sp      BYTE    " ",0
M1      BYTE    "] (inv=",0
M2      BYTE    ") -> recon=[",0
End     BYTE    "]",10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
N       IS      9
Perm    OCTA    5,9,1,8,2,6,4,7,3
Inv     LOC     @+80            % Inv[1..9]
        GREG    @
Recon   LOC     @+80            % Recon[0..8]

        LOC     #100
Main    LDA     $0,Perm
        LDA     $1,Inv
        SET     $2,0            % total inversions

        % 1) For each j = 1..9: count elements > j appearing before j in Perm
        SET     $3,1            % j = 1..9
1H      SET     $4,0            % cnt = 0
        SET     $5,0            % i = 0..8
2H      SL      $6,$5,3
        LDO     $7,$0,$6        % Perm[i]
        CMP     $255,$7,$3
        BZ      $255,3F         % reached j!
        BN      $255,4F
        ADD     $4,$4,1         % Perm[i] > j -> cnt++
4H      ADD     $5,$5,1
        JMP     2B
3H      SL      $6,$3,3
        STO     $4,$1,$6        % Inv[j] = cnt
        ADD     $2,$2,$4
        ADD     $3,$3,1
        CMP     $255,$3,N
        BNP     $255,1B

        % 2) Reconstruct permutation from Inv[9..1]: insert j at index Inv[j] in Recon[0..len-1]
        LDA     $3,Recon
        SET     $4,0            % curLen = 0
        SET     $5,N            % j = 9 down to 1
5H      SL      $6,$5,3
        LDO     $7,$1,$6        % pos = Inv[j]
        % Shift Recon[pos..curLen-1] right by 1
        SET     $8,$4
6H      CMP     $255,$8,$7
        BNP     $255,7F
        SUB     $9,$8,1
        SL      $10,$9,3
        LDO     $11,$3,$10
        SL      $10,$8,3
        STO     $11,$3,$10
        SUB     $8,$8,1
        JMP     6B
7H      SL      $10,$7,3
        STO     $5,$3,$10       % Recon[pos] = j
        ADD     $4,$4,1
        SUB     $5,$5,1
        PBNZ    $5,5B

        % Print Inv[1..9], total inversions, and Recon[0..8]
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $5,1
8H      CMP     $255,$5,1
        BZ      $255,L81
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
L81     SL      $6,$5,3
        LDO     $8,$1,$6
        PUSHJ   $7,PrintUInt
        ADD     $5,$5,1
        CMP     $255,$5,N
        BNP     $255,8B

        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $8,$2
        PUSHJ   $7,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $5,0
9H      BZ      $5,L91
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
L91     SL      $6,$5,3
        LDO     $8,$3,$6
        PUSHJ   $7,PrintUInt
        ADD     $5,$5,1
        CMP     $255,$5,N
        BN      $255,9B

        LDA     $255,End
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
