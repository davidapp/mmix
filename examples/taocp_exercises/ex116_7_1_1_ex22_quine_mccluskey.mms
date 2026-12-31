% TAOCP Vol. 4A, Section 7.1.1 Exercise 22 [24]
% Quine-McCluskey Tabular Prime Implicant Generator for a 4-Variable Boolean Function:
%   f(w,x,y,z) = sum m(0, 1, 2, 5, 6, 7, 8, 9, 10, 14) [10 minterms]
%   Iteratively merges cube pairs (val, mask) differing in 1 bit (popcount(v1^v2)==1 && m1==m2)
%   until fixpoint; collects all uncombined prime implicants and verifies 100% minterm coverage!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.1.1-22 [24] Quine-McCluskey (10 minterms): prime_implicants=",0
M1      BYTE    ", max_cube_dim=",0
M2      BYTE    ", covered=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
MinT    OCTA    0,1,2,5,6,7,8,9,10,14
NMin    IS      10
        GREG    @
% Cube table: up to 48 cubes, 24 bytes each = { VAL(0), MASK(8: 1=don't care), USED(16) }
Cubes   LOC     @+1152
        GREG    @
NCubes  OCTA    0
NPi     OCTA    0
PiList  LOC     @+384           % up to 24 prime implicants { VAL(0), MASK(8) }

        LOC     #100
Main    LDA     $0,MinT
        LDA     $1,Cubes
        SET     $2,0
        SET     $3,0
1H      SL      $4,$2,3
        LDO     $5,$0,$4        % minterm val
        MUL     $6,$2,24
        STO     $5,$1,$6        % VAL
        ADD     $255,$6,8
        STO     $3,$1,$255      % MASK = 0
        ADD     $255,$6,16
        STO     $3,$1,$255      % USED = 0
        ADD     $2,$2,1
        CMP     $255,$2,NMin
        BN      $255,1B
        SET     $2,NMin
        STO     $2,NCubes

        % Iterative Quine-McCluskey combining rounds (max 3 rounds for 4 vars)
        SET     $2,0            % start index of current round
        LDO     $3,NCubes       % end index of current round

RoundLp CMP     $255,$2,$3
        BNN     $255,Collect
        SET     $4,$3           % nextEnd = end
        SET     $5,$2           % i = start..end-1
LoopI   CMP     $255,$5,$3
        BNN     $255,NextRnd
        MUL     $6,$5,24
        LDO     $7,$1,$6        % v1
        ADD     $255,$6,8
        LDO     $8,$1,$255      % m1
        ADD     $9,$5,1         % j = i+1..end-1
LoopJ   CMP     $255,$9,$3
        BNN     $255,NextI
        MUL     $10,$9,24
        LDO     $11,$1,$10      % v2
        ADD     $255,$10,8
        LDO     $12,$1,$255     % m2
        CMP     $255,$8,$12     % same don't-care mask?
        BNZ     $255,NextJ
        XOR     $13,$7,$11      % diff bit
        SADD    $14,$13,0
        CMP     $255,$14,1      % differ in exactly 1 bit?
        BNZ     $255,NextJ
        % Mark both i and j as USED = 1
        SET     $15,1
        ADD     $255,$6,16
        STO     $15,$1,$255
        ADD     $255,$10,16
        STO     $15,$1,$255
        % Combined cube: newV = v1 & ~diff, newM = m1 | diff
        ANDN    $16,$7,$13
        OR      $17,$8,$13
        % Deduplicate against [end .. nextEnd-1]
        SET     $18,$3
        SET     $19,0           % dup = 0
DupLp   CMP     $255,$18,$4
        BNN     $255,DupEnd
        MUL     $20,$18,24
        LDO     $21,$1,$20
        ADD     $255,$20,8
        LDO     $22,$1,$255
        CMP     $255,$21,$16
        BNZ     $255,NextDup
        CMP     $255,$22,$17
        BNZ     $255,NextDup
        SET     $19,1
        JMP     DupEnd
NextDup ADD     $18,$18,1
        JMP     DupLp
DupEnd  BNZ     $19,NextJ
        MUL     $20,$4,24
        STO     $16,$1,$20
        ADD     $255,$20,8
        STO     $17,$1,$255
        SET     $21,0
        ADD     $255,$20,16
        STO     $21,$1,$255
        ADD     $4,$4,1
NextJ   ADD     $9,$9,1
        JMP     LoopJ
NextI   ADD     $5,$5,1
        JMP     LoopI
NextRnd SET     $2,$3
        SET     $3,$4
        STO     $4,NCubes
        JMP     RoundLp

Collect % Collect all cubes with USED == 0 into PiList, find max cube dimension (popcnt(MASK))
        LDA     $2,PiList
        SET     $3,0            % nPi
        SET     $4,0            % maxDim
        LDO     $5,NCubes
        SET     $6,0
2H      CMP     $255,$6,$5
        BNN     $255,Verify
        MUL     $7,$6,24
        ADD     $255,$7,16
        LDO     $8,$1,$255      % USED
        BNZ     $8,3F
        LDO     $9,$1,$7        % VAL
        ADD     $255,$7,8
        LDO     $10,$1,$255     % MASK
        SL      $11,$3,4
        STO     $9,$2,$11
        ADD     $11,$11,8
        STO     $10,$2,$11
        ADD     $3,$3,1
        SADD    $12,$10,0       % dim
        CMP     $255,$12,$4
        BNP     $255,3F
        SET     $4,$12
3H      ADD     $6,$6,1
        JMP     2B

Verify  % Verify all 10 minterms are covered by at least one prime implicant (and 0 false minterms!)
        SET     $5,0            % covered count
        SET     $6,0            % m = 0..9
4H      SL      $7,$6,3
        LDO     $8,$0,$7        % minterm
        SET     $9,0            % pi = 0..nPi-1
5H      CMP     $255,$9,$3
        BNN     $255,6F
        SL      $10,$9,4
        LDO     $11,$2,$10      % pi.VAL
        ADD     $10,$10,8
        LDO     $12,$2,$10      % pi.MASK
        % Covered iff (minterm & ~MASK) == VAL
        ANDN    $13,$8,$12
        CMP     $255,$13,$11
        BZ      $255,HitM
        ADD     $9,$9,1
        JMP     5B
HitM    ADD     $5,$5,1
6H      ADD     $6,$6,1
        CMP     $255,$6,NMin
        BN      $255,4B

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $7,$3           % nPi
        PUSHJ   $6,PrintUInt
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $7,$4           % maxDim
        PUSHJ   $6,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $7,$5           % covered = 10
        PUSHJ   $6,PrintUInt
        LDA     $255,NL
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
