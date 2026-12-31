% TAOCP Vol. 3, Section 5.1.4 Algorithm I / Exercise 10 [26]
% Robinson-Schensted-Knuth (RSK) Young Tableau Row-Bumping Insertion!
%   Inserts sequence [3, 1, 4, 1, 5, 9, 2, 6] into Young tableau P via Schensted bumping:
%     Row 0: 1 1 2 6   (length = 4 = Longest Non-Decreasing Subsequence!)
%     Row 1: 3 4 5 9?  Wait: let's verify exact RSK bumping:
%       3 -> [3]; 1 -> [1]/[3]; 4 -> [1,4]/[3]; 1 -> [1,1]/[3,4]; 5 -> [1,1,5]/[3,4];
%       9 -> [1,1,5,9]/[3,4]; 2 -> [1,1,2,9]/[3,4,5]; 6 -> [1,1,2,6]/[3,4,5,9]!
%     Shape lambda = (4, 4), LIS (LNDS) = 4, and top row = [1, 1, 2, 6]!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 5.1.4-10 [26] RSK Young Tableau: shape=[",0
Sp      BYTE    " ",0
M1      BYTE    "], row0=[",0
M2      BYTE    "], row1=[",0
End     BYTE    "]",10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Seq     OCTA    3,1,4,1,5,9,2,6
N       IS      8
        GREG    @
% Tableau P: up to 8 rows x 8 cols (64 octas = 512 bytes)
TabP    LOC     @+512
        GREG    @
RowLen  OCTA    0,0,0,0,0,0,0,0
NRows   OCTA    0

        LOC     #100
Main    LDA     $0,Seq
        LDA     $1,TabP
        LDA     $2,RowLen
        SET     $3,0            % idx = 0..7

InsLp   SL      $4,$3,3
        LDO     $5,$0,$4        % x = Seq[idx] to bump-insert
        SET     $6,0            % r = 0 (current row)

RowLp   SL      $7,$6,3
        LDO     $8,$2,$7        % len = RowLen[r]
        % Find first c in 0..len-1 with P[r][c] > x (strictly greater for RSK semistandard!)
        SET     $9,0            % c = 0
FindC   CMP     $255,$9,$8
        BNN     $255,AppendR
        SL      $10,$6,3        % r * 8
        ADD     $10,$10,$9      % r*8 + c
        SL      $10,$10,3
        LDO     $11,$1,$10      % P[r][c]
        CMP     $255,$11,$5
        BP      $255,BumpIt     % P[r][c] > x -> bump P[r][c] to row r+1!
        ADD     $9,$9,1
        JMP     FindC

BumpIt  STO     $5,$1,$10       % P[r][c] = x
        SET     $5,$11          % bumped element becomes new x
        ADD     $6,$6,1         % r++
        JMP     RowLp

AppendR SL      $10,$6,3
        ADD     $10,$10,$8
        SL      $10,$10,3
        STO     $5,$1,$10       % P[r][len] = x
        ADD     $8,$8,1
        STO     $8,$2,$7        % RowLen[r]++
        LDO     $11,NRows
        ADD     $12,$6,1
        CMP     $255,$12,$11
        BNP     $255,NextSeq
        STO     $12,NRows

NextSeq ADD     $3,$3,1
        CMP     $255,$3,N
        BN      $255,InsLp

        % Print shape [RowLen[0..NRows-1]], row0, row1
        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $3,NRows
        SET     $4,0
1H      BZ      $4,2F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
2H      SL      $5,$4,3
        LDO     $7,$2,$5
        PUSHJ   $6,PrintUInt
        ADD     $4,$4,1
        CMP     $255,$4,$3
        BN      $255,1B

        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        LDO     $3,$2,0         % RowLen[0]
        SET     $4,0
3H      BZ      $4,4F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
4H      SL      $5,$4,3
        LDO     $7,$1,$5
        PUSHJ   $6,PrintUInt
        ADD     $4,$4,1
        CMP     $255,$4,$3
        BN      $255,3B

        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        LDO     $3,$2,8         % RowLen[1]
        SET     $4,0
5H      BZ      $4,6F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
6H      ADD     $5,$4,8         % row 1 starts at index 8
        SL      $5,$5,3
        LDO     $7,$1,$5
        PUSHJ   $6,PrintUInt
        ADD     $4,$4,1
        CMP     $255,$4,$3
        BN      $255,5B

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
