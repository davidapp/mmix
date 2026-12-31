% TAOCP Vol. 3, Section 5.2.2 - Program R (Radix Exchange Sort / Binary Quicksort)
% Knuth's classic bit-level MSD sorting algorithm (Algorithm 5.2.2R):
% Partitions K[l..r] on bit b (from b = 9 down to 0, covering 0..1023) without
% any key-to-key comparisons, recursively sorting 0-bit left and 1-bit right!

        LOC     Data_Segment
        GREG    @
N       IS      16
Arr     OCTA    503,87,512,61,908,170,897,275,653,426,154,509,612,677,765,703
        GREG    @
Lbl     BYTE    "5.2.2R RadixExch: ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $1,Arr          % base (0-based)
        SET     $2,0            % l = 0
        SET     $3,N-1          % r = 15
        SET     $4,9            % bit b = 9 (2^9 = 512)
        PUSHJ   $0,RadixEx

        LDA     $255,Lbl; TRAP 0,Fputs,StdOut
        LDA     $0,Arr
        SET     $1,0
PrLp    SLU     $2,$1,3; LDO $11,$0,$2
        PUSHJ   $10,PrintUInt
        ADDU    $1,$1,1
        CMP     $255,$1,N
        BNN     $255,PrEnd
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
        JMP     PrLp
PrEnd   LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% --- TAOCP Algorithm 5.2.2R: RadixEx($0=base, $1=l, $2=r, $3=bit) ---
RadixEx CMP     $255,$1,$2      % if l >= r or bit < 0 -> return
        BNN     $255,RRet
        BN      $3,RRet
        GET     $4,rJ
        SET     $5,$1           % i = l
        SET     $6,$2           % j = r
        SET     $7,1; SLU $7,$7,$3   % mask = 1 << bit

PartLp  CMP     $255,$5,$6      % while i <= j
        BP      $255,RecSub
ScanI   CMP     $255,$5,$6
        BP      $255,ScanJ
        SLU     $8,$5,3; LDO $9,$0,$8
        AND     $255,$9,$7      % bit b of K[i] == 0?
        BNZ     $255,ScanJ
        ADDU    $5,$5,1
        JMP     ScanI
ScanJ   CMP     $255,$5,$6
        BP      $255,ChkSwp
        SLU     $10,$6,3; LDO $11,$0,$10
        AND     $255,$11,$7     % bit b of K[j] == 1?
        BZ      $255,ChkSwp
        SUB     $6,$6,1
        JMP     ScanJ
ChkSwp  CMP     $255,$5,$6
        BNN     $255,RecSub
        STO     $11,$0,$8       % swap K[i] <-> K[j]
        STO     $9,$0,$10
        ADDU    $5,$5,1
        SUB     $6,$6,1
        JMP     PartLp

RecSub  SUB     $12,$3,1        % nextBit = bit - 1
        % Recurse left [l .. j]
        SET     $14,$0; SET $15,$1; SET $16,$6; SET $17,$12
        PUSHJ   $13,RadixEx
        % Recurse right [i .. r]
        SET     $14,$0; SET $15,$5; SET $16,$2; SET $17,$12
        PUSHJ   $13,RadixEx
        PUT     rJ,$4
RRet    POP     0,0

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
