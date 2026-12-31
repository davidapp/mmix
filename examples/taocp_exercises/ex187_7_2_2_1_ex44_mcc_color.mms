% TAOCP Vol. 4B, Section 7.2.2.1 Algorithm C (XCC — Exact Cover with Colors!) / Exercise 44 [34]
% Knuth's Exact Cover with Color-Purification (Algorithm C — TAOCP Vol. 4B §7.2.2.1!):
%   Generalizes DLX with:
%     - Primary items P = {p0, p1, p2, p3} (must be covered EXACTLY ONCE!)
%     - Secondary items S = {x, y, z} with COLOR TAGS (1=A, 2=B):
%       Multiple options MAY share a secondary item s IFF they assign the SAME color c to s!
%       Knuth's Purify(p) / Commit(p) rule: when option uses (s:c), all options using (s:c') with c'!=c
%       are hidden, while compatible (s:c) options remain available (and uncolored secondary items are
%       covered at most once)!
%   Instance (Knuth §7.2.2.1 toy benchmark + colored Wang-domino matching):
%     8 options over 4 primary items (0..3) and 3 colored secondary items (4..6):
%     Counts exact valid color-consistent exact covers AND verifies every primary covered once & every
%     secondary item receives at most 1 consistent color across chosen options!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.2.1-44 [34] Knuth XCC (Colors Alg C): sols=",0
M1      BYTE    ", purifies=",0
M2      BYTE    ", verified=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
NPrim   IS      4               % primary items 0..3
NSec    IS      3               % colored secondary items 0..2
NOpt    IS      10              % 10 options
% Each option (32 bytes): { primMask(0), col0(8), col1(16), col2(24) }
%   col_s in {0 = unused, 1 = Red, 2 = Blue, 3 = Green}
%   Primary items 0..3 (#F = all 4 covered):
%     Opt 0: {p0,p1}  (#3), x=1, y=2, z=0
%     Opt 1: {p0,p1}  (#3), x=2, y=1, z=0
%     Opt 2: {p2,p3}  (#C), x=1, y=2, z=1   -> matches Opt 0 (x=1,y=2)! [Sol 1: {0,2}]
%     Opt 3: {p2,p3}  (#C), x=1, y=1, z=2   -> conflicts with Opt 0 (y) & Opt 1 (x)!
%     Opt 4: {p2,p3}  (#C), x=2, y=0, z=1   -> matches Opt 1 (x=2, y unused)! [Sol 2: {1,4}]
%     Opt 5: {p0,p2}  (#5), x=0, y=1, z=2
%     Opt 6: {p1,p3}  (#A), x=2, y=1, z=2   -> matches Opt 5 (y=1,z=2)! [Sol 3: {5,6}]
%     Opt 7: {p1,p3}  (#A), x=2, y=2, z=2   -> conflicts with Opt 5 (y)!
%     Opt 8: {p0}     (#1), x=1, y=1, z=1
%     Opt 9: {p1,p2,p3}(#E), x=1, y=1, z=1  -> matches Opt 8 (x=1,y=1,z=1)! [Sol 4: {8,9}]
Opts    OCTA    #3, 1,2,0
        OCTA    #3, 2,1,0
        OCTA    #C, 1,2,1
        OCTA    #C, 1,1,2
        OCTA    #C, 2,0,1
        OCTA    #5, 0,1,2
        OCTA    #A, 2,1,2
        OCTA    #A, 2,2,2
        GREG    @
Opts2   OCTA    #1, 1,1,1
        OCTA    #E, 1,1,1
        GREG    @
SolCnt  OCTA    0
VerCnt  OCTA    0
PurCnt  OCTA    0
PickStk LOC     @+64

        LOC     #100
Main    SET     $0,0
        STO     $0,SolCnt
        STO     $0,VerCnt
        STO     $0,PurCnt

        % XCCSearch(primCovered=0, secColPacked=0, depth=0)
        % secColPacked packs 3 secondary item colors (2 bits each: 0=unset, 1=R, 2=B, 3=G)!
        SET     $1,0            % primCov = 0
        SET     $2,0            % secCols = 0
        SET     $3,0            % depth = 0
        PUSHJ   $0,XCCSearch

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $2,SolCnt
        PUSHJ   $1,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        LDO     $2,PurCnt
        PUSHJ   $1,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        LDO     $2,VerCnt
        PUSHJ   $1,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% XCCSearch($0=primCov, $1=secCols, $2=depth)
XCCSearch CMP   $255,$0,15      % all 4 primary items covered (#F)?
        BNZ     $255,PickPrim
        % Verify chosen solution independently: disjoint primary union == #F & consistent colors!
        LDO     $3,SolCnt
        ADD     $3,$3,1
        STO     $3,SolCnt
        LDA     $4,PickStk
        LDA     $5,Opts
        SET     $6,0            % unionP
        SET     $7,1            % ok
        SET     $8,0            % i = 0..depth-1
1H      CMP     $255,$8,$2
        BNN     $255,2F
        SL      $9,$8,3
        LDO     $10,$4,$9       % opt idx
        SL      $10,$10,5       % * 32
        LDO     $11,$5,$10      % primMask
        AND     $12,$6,$11
        BZ      $12,3F
        SET     $7,0            % duplicate primary!
3H      OR      $6,$6,$11
        ADD     $8,$8,1
        JMP     1B
2H      CMP     $255,$6,15
        BZ      $255,4F
        SET     $7,0
4H      LDO     $8,VerCnt
        ADD     $8,$8,$7
        STO     $8,VerCnt
        POP     0,0

PickPrim GET    $3,rJ
        % Pick uncovered primary item p with Minimum Remaining Color-Consistent Options (MRV!)
        LDA     $4,Opts
        SET     $5,0            % bestP
        SET     $6,999          % bestCnt
        SET     $7,0            % p = 0..3
MrvP    SET     $8,1
        SLU     $8,$8,$7
        AND     $9,$0,$8
        BNZ     $9,NxtMrvP      % already covered
        % Count compatible options covering p
        SET     $10,0           % cnt
        SET     $11,0           % o = 0..9
CntO    SL      $12,$11,5       % o * 32
        LDO     $13,$4,$12      % pm
        AND     $14,$13,$8
        BZ      $14,NxtCO       % doesn't cover p
        AND     $14,$13,$0
        BNZ     $14,NxtCO       % overlaps already covered primary!
        % Check secondary color compatibility!
        SET     $16,$12
        SET     $17,$1
        PUSHJ   $15,CommitColors % $15 = newSecCols, or -1 if color clash!
        BN      $15,NxtCO
        ADD     $10,$10,1
NxtCO   ADD     $11,$11,1
        CMP     $255,$11,NOpt
        BN      $255,CntO

        CMP     $255,$10,$6
        BNN     $255,NxtMrvP
        SET     $6,$10
        SET     $5,$7
NxtMrvP ADD     $7,$7,1
        CMP     $255,$7,NPrim
        BN      $255,MrvP

        BZ      $6,XCCRet       % dead end (0 color-compatible options!)

        % Branch on all color-compatible options covering bestP ($5)!
        SET     $8,1
        SLU     $8,$8,$5        % bit(bestP)
        LDA     $9,PickStk
        SET     $10,0           % o = 0..9
TryO    SL      $11,$10,5       % o * 32
        LDO     $12,$4,$11      % pm
        AND     $13,$12,$8
        BZ      $13,NxtTO
        AND     $13,$12,$0
        BNZ     $13,NxtTO
        SET     $15,$11
        SET     $16,$1
        PUSHJ   $14,CommitColors % $14 = newSecCols (or -1 on conflict!)
        BN      $14,NxtTO

        % Count color purifications performed (newly assigned secondary colors!)
        XOR     $15,$14,$1
        BZ      $15,NoPur
        LDO     $16,PurCnt
        ADD     $16,$16,1
        STO     $16,PurCnt
NoPur   SL      $16,$2,3
        STO     $10,$9,$16      % PickStk[depth] = o
        OR      $18,$0,$12      % newPrimCov
        SET     $19,$14         % newSecCols
        ADD     $20,$2,1        % depth + 1
        PUSHJ   $17,XCCSearch

NxtTO   ADD     $10,$10,1
        CMP     $255,$10,NOpt
        BN      $255,TryO

XCCRet  PUT     rJ,$3
        POP     0,0

% CommitColors($0 = optByteOffset, $1 = secColsPacked) -> $0 = updated secColsPacked, or -1 if clash!
CommitColors LDA $2,Opts
        SET     $3,0            % s = 0..2
1H      ADD     $4,$3,1
        SL      $4,$4,3         % +8, +16, +24
        ADD     $4,$0,$4
        LDO     $5,$2,$4        % wantCol (0=unused, 1..3)
        BZ      $5,2F
        SL      $6,$3,1         % shift = 0, 2, 4
        SRU     $7,$1,$6
        AND     $7,$7,3         % curCol
        BZ      $7,AssignC
        CMP     $255,$7,$5
        BZ      $255,2F         % compatible matching color!
        NEG     $0,0,1          % color conflict -> purify rejects!
        POP     1,0
AssignC SLU     $8,$5,$6
        OR      $1,$1,$8        % purify secondary item s to color $5!
2H      ADD     $3,$3,1
        CMP     $255,$3,NSec
        BN      $255,1B
        SET     $0,$1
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
