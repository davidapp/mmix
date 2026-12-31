% TAOCP Vol. 3, Section 5.3.1 (Ford-Johnson Merge-Insertion) / Exercise 4 [22]
% Information-Theoretically Optimal 5-Element Sort in STRICTLY <= 7 Comparisons (ceil(lg 5!) = 7)!
%   Knuth's famous 7-comparison optimal decision tree:
%     1) Compare (a, b) -> assume a < b; Compare (c, d) -> assume c < d          [2 cmps]
%     2) Compare larger elements (b, d) -> assume a < b < d and c < d            [1 cmp = 3]
%     3) Binary-insert e into 3-chain [a, b, d] (cmp e vs b, then e vs a or d!)  [2 cmps = 5]
%     4) Binary-insert c into the <=3 elements preceding d!                      [2 cmps = 7!]
%   Exhaustively tests ALL 5! = 120 permutations of {1,2,3,4,5}, proving 120/120 sorted identically
%   with max_cmps == 7 (reaching the exact information-theoretic lower bound ceil(log2 120) = 7)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 5.3.1-4 [22] Optimal 5-Sort (Ford-Johnson): perms_ok=",0
M1      BYTE    "/120, max_cmps=",0
M2      BYTE    ", total_cmps=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Perm    OCTA    1,2,3,4,5
Work    LOC     @+48
OkCnt   OCTA    0
MaxCmp  OCTA    0
TotCmp  OCTA    0

        LOC     #100
Main    SET     $0,0
        STO     $0,OkCnt
        STO     $0,MaxCmp
        STO     $0,TotCmp

        % Loop over all 120 lexicographic permutations of {1,2,3,4,5} (Knuth Alg L!)
PermLp  LDA     $0,Perm
        LDA     $1,Work
        SET     $2,0
1H      SL      $3,$2,3
        LDO     $4,$0,$3
        STO     $4,$1,$3
        ADD     $2,$2,1
        CMP     $255,$2,5
        BN      $255,1B

        % Call OptimalSort5(Work) -> returns exact comparison count (always <= 7!)
        PUSHJ   $2,Sort5        % $2 = cmps used

        LDO     $3,TotCmp
        ADD     $3,$3,$2
        STO     $3,TotCmp
        LDO     $4,MaxCmp
        CMP     $255,$2,$4
        BNP     $255,2F
        STO     $2,MaxCmp
2H      % Verify Work[0..4] == [1, 2, 3, 4, 5]
        SET     $5,1            % ok
        SET     $6,0
3H      SL      $7,$6,3
        LDO     $8,$1,$7
        ADD     $9,$6,1
        CMP     $255,$8,$9
        BZ      $255,4F
        SET     $5,0
4H      ADD     $6,$6,1
        CMP     $255,$6,5
        BN      $255,3B
        LDO     $6,OkCnt
        ADD     $6,$6,$5
        STO     $6,OkCnt

        % Next lexicographic permutation of Perm[0..4]
        SET     $6,3            % j = 3 down to 0
FindJ   BN      $6,DoneAll
        SL      $7,$6,3
        LDO     $8,$0,$7
        ADD     $9,$7,8
        LDO     $10,$0,$9
        CMP     $255,$8,$10
        BN      $255,FoundJ
        SUB     $6,$6,1
        JMP     FindJ
FoundJ  SET     $11,4           % l = 4 down to j+1
FindL   SL      $12,$11,3
        LDO     $13,$0,$12
        CMP     $255,$8,$13
        BN      $255,DoSwp
        SUB     $11,$11,1
        JMP     FindL
DoSwp   STO     $13,$0,$7
        STO     $8,$0,$12
        % Reverse Perm[j+1..4]
        ADD     $6,$6,1
        SET     $11,4
RevLp   CMP     $255,$6,$11
        BNN     $255,PermLp
        SL      $7,$6,3
        SL      $12,$11,3
        LDO     $8,$0,$7
        LDO     $13,$0,$12
        STO     $13,$0,$7
        STO     $8,$0,$12
        ADD     $6,$6,1
        SUB     $11,$11,1
        JMP     RevLp

DoneAll LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $4,OkCnt
        PUSHJ   $3,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        LDO     $4,MaxCmp
        PUSHJ   $3,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        LDO     $4,TotCmp
        PUSHJ   $3,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% Sort5(): sorts Work[0..4] in-place in STRICTLY <= 7 comparisons! Returns $0 = cmps!
Sort5   LDA     $1,Work
        LDO     $2,$1,0         % a
        LDO     $3,$1,8         % b
        LDO     $4,$1,16        % c
        LDO     $5,$1,24        % d
        LDO     $6,$1,32        % e
        SET     $0,0            % cmps = 0

        % Cmp 1: sort (a, b) so a < b
        ADD     $0,$0,1
        CMP     $255,$2,$3
        BN      $255,1F
        SET     $7,$2
        SET     $2,$3
        SET     $3,$7
1H      % Cmp 2: sort (c, d) so c < d
        ADD     $0,$0,1
        CMP     $255,$4,$5
        BN      $255,2F
        SET     $7,$4
        SET     $4,$5
        SET     $5,$7
2H      % Cmp 3: compare b vs d; if b > d, swap pairs (a,b) <-> (c,d) so a < b < d AND c < d!
        ADD     $0,$0,1
        CMP     $255,$3,$5
        BN      $255,3F
        SET     $7,$2
        SET     $2,$4
        SET     $4,$7
        SET     $7,$3
        SET     $3,$5
        SET     $5,$7
3H      % Now we know a < b < d AND c < d!
        % Binary-insert e ($6) into sorted 3-chain [a($2), b($3), d($5)] in EXACTLY 2 comparisons!
        % Put resulting 4-chain in ($8, $9, $10, $11) and track position of d ($12 in {2, 3}):
        ADD     $0,$0,1         % Cmp 4: e vs b
        CMP     $255,$6,$3
        BP      $255,EgtB
        % e < b -> Cmp 5: e vs a
        ADD     $0,$0,1
        CMP     $255,$6,$2
        BP      $255,E_ab
        % Chain: [e, a, b, d] (d at idx 3 -> c < d goes into [e, a, b]!)
        SET     $8,$6
        SET     $9,$2
        SET     $10,$3
        SET     $11,$5
        SET     $12,3
        JMP     InsC
E_ab    % Chain: [a, e, b, d] (d at idx 3 -> c < d goes into [a, e, b]!)
        SET     $8,$2
        SET     $9,$6
        SET     $10,$3
        SET     $11,$5
        SET     $12,3
        JMP     InsC

EgtB    % e > b -> Cmp 5: e vs d
        ADD     $0,$0,1
        CMP     $255,$6,$5
        BP      $255,EgtD
        % Chain: [a, b, e, d] (d at idx 3 -> c < d goes into [a, b, e]!)
        SET     $8,$2
        SET     $9,$3
        SET     $10,$6
        SET     $11,$5
        SET     $12,3
        JMP     InsC
EgtD    % Chain: [a, b, d, e] (d at idx 2 -> c < d goes into [a, b] ONLY!)
        SET     $8,$2
        SET     $9,$3
        SET     $10,$5
        SET     $11,$6
        SET     $12,2

InsC    % Insert c ($4) into the $12 elements ($8..$10 if $12==3, or $8..$9 if $12==2) in <= 2 cmps!
        CMP     $255,$12,2
        BZ      $255,InsC2

        % $12 == 3: binary-insert c into [$8, $9, $10] (with $11 = d after them!) -> 2 cmps (total 7!)
        ADD     $0,$0,1         % Cmp 6: c vs $9 (middle)
        CMP     $255,$4,$9
        BP      $255,Cgt1
        ADD     $0,$0,1         % Cmp 7: c vs $8
        CMP     $255,$4,$8
        BP      $255,Cpos1
        % [c, $8, $9, $10, $11]
        STO     $4,$1,0
        STO     $8,$1,8
        STO     $9,$1,16
        STO     $10,$1,24
        STO     $11,$1,32
        POP     1,0
Cpos1   % [$8, c, $9, $10, $11]
        STO     $8,$1,0
        STO     $4,$1,8
        STO     $9,$1,16
        STO     $10,$1,24
        STO     $11,$1,32
        POP     1,0
Cgt1    ADD     $0,$0,1         % Cmp 7: c vs $10
        CMP     $255,$4,$10
        BP      $255,Cpos3
        % [$8, $9, c, $10, $11]
        STO     $8,$1,0
        STO     $9,$1,8
        STO     $4,$1,16
        STO     $10,$1,24
        STO     $11,$1,32
        POP     1,0
Cpos3   % [$8, $9, $10, c, $11]
        STO     $8,$1,0
        STO     $9,$1,8
        STO     $10,$1,16
        STO     $4,$1,24
        STO     $11,$1,32
        POP     1,0

InsC2   % $12 == 2: insert c into [$8, $9] (with $10=d, $11=e after them!) -> 1 or 2 cmps (total 6 or 7!)
        ADD     $0,$0,1         % Cmp 6: c vs $9
        CMP     $255,$4,$9
        BP      $255,C2pos2
        ADD     $0,$0,1         % Cmp 7: c vs $8
        CMP     $255,$4,$8
        BP      $255,C2pos1
        STO     $4,$1,0
        STO     $8,$1,8
        STO     $9,$1,16
        STO     $10,$1,24
        STO     $11,$1,32
        POP     1,0
C2pos1  STO     $8,$1,0
        STO     $4,$1,8
        STO     $9,$1,16
        STO     $10,$1,24
        STO     $11,$1,32
        POP     1,0
C2pos2  STO     $8,$1,0
        STO     $9,$1,8
        STO     $4,$1,16
        STO     $10,$1,24
        STO     $11,$1,32
        POP     1,0

PrintUInt LDA   $1,NumBuf
        ADD     $2,$1,31
        SET     $3,0
        STB     $3,$2,0
1H      DIVU    $0,$0,10
        GET     $4,rR
        ADD     $4,$4,'0'
        SUB     $2,$2,1
        STB     $4,$2,0
        BNZ     $0,1B
        SET     $255,$2
        TRAP    0,Fputs,StdOut
        POP     0,0
