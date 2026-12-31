% TAOCP Vol. 2, Section 3.3.2 Exercise 8 [22]
% Empirical Randomness Test: Runs-Up Distribution (lengths 1, 2, 3, 4, 5+).
% Generates 64 deterministic values via LCG X_{n+1} = (75*X_n + 74) mod 65537,
% partitions into maximal ascending runs, counts runs of length 1..4 and >=5,
% and verifies total elements accounted = 64!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 3.3.2-8 [22] Runs-Up (N=64): len1..5+ =",0
Sp      BYTE    " ",0
SumLbl  BYTE    ", total_elems=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
ModP    OCTA    65537
Counts  OCTA    0,0,0,0,0,0     % Counts[1..5]
        GREG    @
Seq     LOC     @+520           % 64 octas

        LOC     #100
Main    % Generate 64 LCG values into Seq[0..63]
        LDA     $0,Seq
        LDO     $1,ModP
        SET     $2,1234         % seed
        SET     $3,0
1H      MUL     $2,$2,75
        ADD     $2,$2,74
        PUT     rD,0
        DIVU    $255,$2,$1
        GET     $2,rR
        SL      $4,$3,3
        STO     $2,$0,$4
        ADD     $3,$3,1
        CMP     $255,$3,64
        BN      $255,1B

        % Scan maximal strictly-ascending runs
        LDA     $1,Counts
        SET     $2,0            % i = 0
        SET     $3,0            % total elems verified
2H      CMP     $255,$2,64
        BNN     $255,Done
        SET     $4,1            % runLen = 1
        SL      $5,$2,3
        LDO     $6,$0,$5        % prev = Seq[i]
        ADD     $2,$2,1
3H      CMP     $255,$2,64
        BNN     $255,EndRun
        SL      $5,$2,3
        LDO     $7,$0,$5        % cur = Seq[i]
        CMP     $255,$7,$6
        BNP     $255,EndRun     % run ends when cur <= prev
        SET     $6,$7
        ADD     $4,$4,1
        ADD     $2,$2,1
        JMP     3B
EndRun  ADD     $3,$3,$4        % total_elems += runLen
        SET     $8,$4
        CMP     $255,$8,5
        BNP     $255,4F
        SET     $8,5            % cap bucket at 5+
4H      SL      $5,$8,3
        LDO     $9,$1,$5
        ADD     $9,$9,1
        STO     $9,$1,$5
        JMP     2B

Done    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $4,1
5H      LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SL      $5,$4,3
        LDO     $7,$1,$5
        PUSHJ   $6,PrintUInt
        ADD     $4,$4,1
        CMP     $255,$4,5
        BNP     $255,5B

        LDA     $255,SumLbl
        TRAP    0,Fputs,StdOut
        SET     $7,$3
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
