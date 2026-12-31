% TAOCP Vol. 4A, Section 7.2.1.3 Algorithm R / Exercise 12 [26]
% Revolving-Door (Minimal-Change) Combination Generator for C(n=5, t=3) = 10:
%   Generates every 3-subset of {0,1,2,3,4} such that consecutive combinations
%   differ by swapping EXACTLY ONE element (Hamming distance == 2 on bitmasks)!
%   Independently verifies popcount(mask[i] ^ mask[i-1]) == 2 for every step!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.1.3-12 [26] Revolving-Door C(5,3):",0
Sp      BYTE    " ",0
Mid     BYTE    " (n=",0
Mid2    BYTE    ", all_hamming2=",0
End     BYTE    ")",10,0
NumBuf  LOC     @+32
SubStr  BYTE    "000",0
        LOC     (@+7)&-8
N       IS      5
T       IS      3
% c[1..t+1]: c[1..t] = 0..t-1, sentinel c[t+1] = n
C       OCTA    0,0,1,2,5

        LOC     #100
Main    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDA     $0,C
        LDA     $1,SubStr
        SET     $2,0            % count = 0
        SET     $3,0            % prevMask = 0
        SET     $4,1            % allHam2 = 1

R2      % Visit current combination c[1..3] and check Hamming distance == 2 from prevMask
        SET     $5,0            % curMask
        SET     $6,1
1H      SL      $7,$6,3
        LDO     $8,$0,$7        % val = c[j] in 0..4
        SET     $9,1
        SLU     $9,$9,$8
        OR      $5,$5,$9
        ADDU    $8,$8,'0'
        SUB     $9,$6,1
        STBU    $8,$1,$9
        ADD     $6,$6,1
        CMP     $255,$6,T
        BNP     $255,1B

        BZ      $2,SkipChk
        XOR     $6,$5,$3
        SADD    $6,$6,0         % Hamming distance
        CMP     $255,$6,2
        BZ      $255,SkipChk
        SET     $4,0
SkipChk SET     $3,$5
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $255,$1
        TRAP    0,Fputs,StdOut
        ADD     $2,$2,1

        % TAOCP Vol. 4A §7.2.1.3 Algorithm R (for odd t = 3):
        % R3 (odd t): if c[1] + 1 < c[2], c[1]++ and goto R2; else j = 2, goto R4
        LDO     $6,$0,8         % c[1]
        LDO     $7,$0,16        % c[2]
        ADD     $8,$6,1
        CMP     $255,$8,$7
        BNN     $255,R3Else
        STO     $8,$0,8         % c[1] += 1
        JMP     R2
R3Else  SET     $5,2            % j = 2

R4      % Try to decrease c[j]: if c[j] >= j, c[j] = c[j-1], c[j-1] = j-2, goto R2
        SL      $6,$5,3
        LDO     $7,$0,$6        % c[j]
        CMP     $255,$7,$5
        BN      $255,R5
        SUB     $8,$6,8
        LDO     $9,$0,$8        % c[j-1]
        STO     $9,$0,$6        % c[j] = c[j-1]
        SUB     $9,$5,2         % j - 2
        STO     $9,$0,$8        % c[j-1] = j - 2
        JMP     R2

R5      % Try to increase c[j]: j++; if c[j] + 1 < c[j+1] (with j<=t): c[j-1]=c[j], c[j]++, goto R2
        ADD     $5,$5,1         % j++
        CMP     $255,$5,T
        BP      $255,Done
        SL      $6,$5,3
        LDO     $7,$0,$6        % c[j]
        ADD     $8,$6,8
        LDO     $9,$0,$8        % c[j+1]
        ADD     $10,$7,1
        CMP     $255,$10,$9
        BNN     $255,R5Next
        SUB     $8,$6,8
        STO     $7,$0,$8        % c[j-1] = c[j]
        STO     $10,$0,$6       % c[j] = c[j] + 1
        JMP     R2
R5Next  ADD     $5,$5,1
        CMP     $255,$5,T
        BNP     $255,R4

Done    LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        SET     $6,$2
        PUSHJ   $5,PrintUInt
        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        SET     $6,$4
        PUSHJ   $5,PrintUInt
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
