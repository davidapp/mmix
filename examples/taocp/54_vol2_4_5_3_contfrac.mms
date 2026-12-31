% TAOCP Vol. 2, Section 4.5.3 - Continued Fractions & Convergents
% 1) Expands Zu Chongzhi's famous pi approximation 355/113 = [3; 7, 16]
% 2) Expands 314159265/100000000 = [3; 7, 15, 1, 288, ...]
% 3) Reconstructs convergents p_k/q_k from [3; 7, 15, 1] -> recovers 355/113!

        LOC     Data_Segment
        GREG    @
PiNum   OCTA    314159265
PiDen   OCTA    100000000
Terms   OCTA    3,7,15,1,0      % convergent terms -> 355/113
S1      BYTE    "4.5.3 CF(355/113)    = [",0
S2      BYTE    "4.5.3 CF(3.14159265) = [",0
S3      BYTE    "4.5.3 Convergent [3,7,15,1] = ",0
Slash   BYTE    "/",0
Comma   BYTE    ", ",0
Close   BYTE    "]",10,0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    % 1) CF(355, 113) -> [3, 7, 16]
        LDA     $255,S1; TRAP 0,Fputs,StdOut
        SET     $1,355; SET $2,113; SET $3,10
        PUSHJ   $0,PrintCF
        LDA     $255,Close; TRAP 0,Fputs,StdOut

        % 2) CF(314159265, 100000000) first 6 terms -> [3, 7, 15, 1, 288, 1]
        LDA     $255,S2; TRAP 0,Fputs,StdOut
        LDO     $1,PiNum; LDO $2,PiDen; SET $3,6
        PUSHJ   $0,PrintCF
        LDA     $255,Close; TRAP 0,Fputs,StdOut

        % 3) Convergent recurrence: p_k = a_k*p_{k-1} + p_{k-2}, q_k = a_k*q_{k-1} + q_{k-2}
        LDA     $0,Terms
        SET     $1,0; SET $2,1  % p_{-2}=0, p_{-1}=1
        SET     $3,1; SET $4,0  % q_{-2}=1, q_{-1}=0
ConvLp  LDO     $5,$0,0         % a_k
        BZ      $5,ConvEnd
        ADDU    $0,$0,8
        MUL     $6,$5,$2; ADD $6,$6,$1   % p_k = a_k * p_{k-1} + p_{k-2}
        SET     $1,$2; SET $2,$6
        MUL     $7,$5,$4; ADD $7,$7,$3   % q_k = a_k * q_{k-1} + q_{k-2}
        SET     $3,$4; SET $4,$7
        JMP     ConvLp
ConvEnd LDA     $255,S3; TRAP 0,Fputs,StdOut
        SET     $9,$2; PUSHJ $8,PrintUInt
        LDA     $255,Slash; TRAP 0,Fputs,StdOut
        SET     $9,$4; PUSHJ $8,PrintUInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% PrintCF($0=a, $1=b, $2=maxTerms)
PrintCF GET     $3,rJ
        SET     $4,0
        PUT     rD,0
1H      BZ      $1,2F
        CMP     $255,$4,$2
        BNN     $255,2F
        BZ      $4,3F
        LDA     $255,Comma; TRAP 0,Fputs,StdOut
3H      ADDU    $4,$4,1
        DIVU    $5,$0,$1        % q = a / b, r = a mod b
        GET     $6,rR
        SET     $8,$5; PUSHJ $7,PrintUInt
        SET     $0,$1
        SET     $1,$6
        JMP     1B
2H      PUT     rJ,$3
        POP     0,0

PrintUInt PUT   rD,0
        LDA     $1,NumBuf+30
        SET     $2,0; STBU $2,$1,1
1H      DIVU    $0,$0,10
        GET     $3,rR; ADDU $3,$3,'0'
        STBU    $3,$1,0; SUBU $1,$1,1
        PBNZ    $0,1B
        ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
