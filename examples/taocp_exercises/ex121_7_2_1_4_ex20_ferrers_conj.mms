% TAOCP Vol. 4A, Section 7.2.1.4 Exercise 20 [25]
% Ferrers / Young Diagram Conjugate Partition Involution & Hook-Length Formula!
%   Given partition lambda = [5, 4, 2, 1] of n = 12:
%     1) Conjugate lambda' (transpose rows/cols) = [4, 3, 2, 2, 1] (sum = 12)
%     2) Conjugate(lambda') == lambda (involution check = 1!)
%     3) Compute Hook-Length product prod h(i,j) and Standard Young Tableaux count f^lambda = 12! / prod h(i,j)!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.1.4-20 [25] Ferrers [5,4,2,1]': [",0
Sp      BYTE    " ",0
M1      BYTE    "], invol_ok=",0
M2      BYTE    ", SYT_count=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Lam     OCTA    5,4,2,1         % 4 parts, sum = 12
NLam    IS      4
Conj    LOC     @+64            % up to 8 parts
Conj2   LOC     @+64

        LOC     #100
Main    % 1) Conj = Conjugate(Lam, 4) -> returns len = 5 ([4, 3, 2, 2, 1])
        LDA     $1,Lam
        SET     $2,NLam
        LDA     $3,Conj
        PUSHJ   $0,Conjugate    % $0 = 5

        % 2) Conj2 = Conjugate(Conj, 5) -> must equal Lam!
        LDA     $2,Conj
        SET     $3,$0
        LDA     $4,Conj2
        PUSHJ   $1,Conjugate    % $1 = 4

        SET     $2,1            % invol_ok = 1
        CMP     $255,$1,NLam
        BNZ     $255,BadInv
        LDA     $3,Lam
        LDA     $4,Conj2
        SET     $5,0
1H      SL      $6,$5,3
        LDO     $7,$3,$6
        LDO     $8,$4,$6
        CMP     $255,$7,$8
        BZ      $255,2F
BadInv  SET     $2,0
        JMP     HookCalc
2H      ADD     $5,$5,1
        CMP     $255,$5,NLam
        BN      $255,1B

HookCalc % 3) Frame-Robinson-Thrall Hook-Length Formula: f^lambda = 12! / prod_{i,j} (lam[i] - j + conj[j] - i - 1)
        % Compute 12! = 479001600
        SET     $3,1
        SET     $4,2
3H      MUL     $3,$3,$4
        ADD     $4,$4,1
        CMP     $255,$4,12
        BNP     $255,3B         % $3 = 12!

        % Compute hook product across all 12 cells (i=0..3, j=0..Lam[i]-1)
        LDA     $4,Lam
        LDA     $5,Conj
        SET     $6,1            % hookProd = 1
        SET     $7,0            % i = 0..3
4H      SL      $8,$7,3
        LDO     $9,$4,$8        % Lam[i]
        SET     $10,0           % j = 0..Lam[i]-1
5H      SL      $11,$10,3
        LDO     $12,$5,$11      % Conj[j]
        % hook(i,j) = (Lam[i] - j) + (Conj[j] - i) - 1
        SUB     $13,$9,$10
        ADD     $13,$13,$12
        SUB     $13,$13,$7
        SUB     $13,$13,1
        MUL     $6,$6,$13
        ADD     $10,$10,1
        CMP     $255,$10,$9
        BN      $255,5B
        ADD     $7,$7,1
        CMP     $255,$7,NLam
        BN      $255,4B

        DIV     $3,$3,$6        % $3 = f^lambda = 12! / hookProd

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDA     $4,Conj
        SET     $5,0
6H      BZ      $5,7F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
7H      SL      $6,$5,3
        LDO     $8,$4,$6
        PUSHJ   $7,PrintUInt
        ADD     $5,$5,1
        CMP     $255,$5,$0
        BN      $255,6B

        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $8,$2
        PUSHJ   $7,PrintUInt
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $8,$3
        PUSHJ   $7,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% Conjugate($0 = inPtr, $1 = inLen, $2 = outPtr) -> $0 = outLen (= in[0])
Conjugate LDO   $3,$0,0         % outLen = max part = in[0]
        SET     $4,0            % col j = 0..outLen-1
1H      SET     $5,0            % cnt = #{i : in[i] > j}
        SET     $6,0
2H      SL      $7,$6,3
        LDO     $8,$0,$7
        CMP     $255,$8,$4
        BNP     $255,3F
        ADD     $5,$5,1
3H      ADD     $6,$6,1
        CMP     $255,$6,$1
        BN      $255,2B
        SL      $7,$4,3
        STO     $5,$2,$7
        ADD     $4,$4,1
        CMP     $255,$4,$3
        BN      $255,1B
        SET     $0,$3
        POP     1,0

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
