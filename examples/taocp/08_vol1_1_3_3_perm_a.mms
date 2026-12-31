% TAOCP Vol. 1, Section 1.3.3 - Program A (Multiply Permutations in Cycle Form)
% Multiplies Knuth's exact TAOCP 1.3.3 cycle product (left-to-right):
%   (acfg)(bcd)(aed)(fade)(bgfae)  ==>  (adg)(ceb)
% Uses bit 7 (#80) tagging to track visited elements and omits singleton cycles.

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "TAOCP 1.3.3 Program A: (acfg)(bcd)(aed)(fade)(bgfae) = ",0
Work    BYTE    "(acfg)(bcd)(aed)(fade)(bgfae)",0
WLen    IS      @-Work-1
OutBuf  LOC     @+64

        LOC     #100
Main    LDA     $0,Work         % base of working cycle string
        SET     $1,WLen         % length of Work
        LDA     $2,OutBuf       % write cursor into OutBuf

% --- Step A2 (Open): find next untagged letter 'a'..'z' ---
Open    SET     $3,0            % i = 0
FindLp  CMP     $255,$3,$1
        BNN     $255,Done
        LDBU    $4,$0,$3        % ch = Work[i]
        CMP     $255,$4,'a'
        BN      $255,FindNxt
        CMP     $255,$4,'z'
        BNP     $255,FoundStart % untagged lowercase letter found!
FindNxt ADDU    $3,$3,1
        JMP     FindLp

FoundStart SET  $5,$4           % start = ch
        SET     $6,$4           % cur   = ch
        SET     $7,$2           % outSave = outPtr (for singleton rewind)
        SET     $8,1            % cycleLen = 1
        SET     $255,'('
        STBU    $255,$2,0
        STBU    $5,$2,1
        ADDU    $2,$2,2

% --- Step A3-A5: follow cur left-to-right across all cycles ---
Follow  SET     $9,0            % j = 0
        SET     $10,0           % cycHead
ScanLp  CMP     $255,$9,$1
        BNN     $255,EndScan
        LDBU    $11,$0,$9       % raw = Work[j]
        CMP     $255,$11,'('
        BNZ     $255,ChkMatch
        LDBU    $10,$0,$9       % advance past '('
        ADDU    $9,$9,1
        LDBU    $10,$0,$9
        AND     $10,$10,#7f     % cycHead = Work[j] & 0x7F
        JMP     ScanLp          % check this very first element too!

ChkMatch AND    $12,$11,#7f     % untagged char
        CMP     $255,$12,$6     % matches cur?
        BNZ     $255,ScanNxt
        % Match! Tag Work[j] |= #80
        OR      $11,$11,#80
        STBU    $11,$0,$9
        % Next char in cycle is Work[j+1] unless Work[j+1] == ')'
        ADDU    $13,$9,1
        LDBU    $14,$0,$13
        CMP     $255,$14,')'
        BZ      $255,WrapHead
        AND     $6,$14,#7f      % cur <- next element in cycle
        JMP     SkipCyc
WrapHead SET    $6,$10          % cur <- cycHead
        % Advance j past closing ')' so we don't re-match inside same cycle
SkipCyc ADDU    $9,$9,1
        CMP     $255,$9,$1
        BNN     $255,EndScan
        LDBU    $14,$0,$9
        CMP     $255,$14,')'
        BNZ     $255,SkipCyc
ScanNxt ADDU    $9,$9,1
        JMP     ScanLp

EndScan CMP     $255,$6,$5      % returned to start?
        BZ      $255,CloseCyc
        STBU    $6,$2,0         % emit cur to current output cycle
        ADDU    $2,$2,1
        ADDU    $8,$8,1         % cycleLen++
        JMP     Follow

CloseCyc CMP    $255,$8,1       % singleton cycle?
        BP      $255,KeepCyc
        SET     $2,$7           % rewind outPtr to drop singleton
        JMP     Open
KeepCyc SET     $255,')'
        STBU    $255,$2,0
        ADDU    $2,$2,1
        JMP     Open

Done    SET     $255,10
        STBU    $255,$2,0
        SET     $255,0
        STBU    $255,$2,1
        LDA     $255,Hdr; TRAP 0,Fputs,StdOut
        LDA     $255,OutBuf; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0
