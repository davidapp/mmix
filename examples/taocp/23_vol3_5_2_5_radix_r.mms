% TAOCP Vol. 3, Section 5.2.5 - Program R (Radix Distribution Sort)
% LSD Radix Sort (base 16, 3 passes for 12-bit keys 0..4095) using counting
% prefix sums (distribution counting) on Knuth's classic 16-key Chapter 5 array!

        LOC     Data_Segment
        GREG    @
N       IS      16
BufA    OCTA    503,87,512,61,908,170,897,275,653,426,154,509,612,677,765,703
        GREG    @
BufB    LOC     @+128
        GREG    @
Cnt     LOC     @+128           % 16 bucket counts/offsets (16 octas)
        GREG    @
Lbl     BYTE    "5.2.5R RadixSort: ",0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $0,BufA         % src
        LDA     $1,BufB         % dst
        LDA     $2,Cnt          % 16-bucket table
        SET     $3,0            % bit shift = 0, 4, 8 (3 hex nibbles)

PassLp  CMP     $255,$3,12
        BNN     $255,Done
        % Clear Cnt[0..15]
        SET     $4,0
        SET     $12,0
ClrLp   SLU     $5,$4,3
        STO     $12,$2,$5
        ADDU    $4,$4,1
        CMP     $255,$4,16
        PBN     $255,ClrLp

        % Count frequencies of nibble (key >> shift) & 15
        SET     $4,0
CntLp   SLU     $5,$4,3
        LDO     $6,$0,$5
        SRU     $6,$6,$3
        AND     $6,$6,#f        % bucket b = 0..15
        SLU     $7,$6,3
        LDO     $8,$2,$7
        ADDU    $8,$8,1
        STO     $8,$2,$7
        ADDU    $4,$4,1
        CMP     $255,$4,N
        PBN     $255,CntLp

        % Exclusive prefix sums: Cnt[b] <- start index of bucket b
        SET     $4,0
        SET     $9,0            % running total
PreLp   SLU     $5,$4,3
        LDO     $8,$2,$5        % count[b]
        STO     $9,$2,$5        % start[b] = total
        ADDU    $9,$9,$8        % total += count[b]
        ADDU    $4,$4,1
        CMP     $255,$4,16
        PBN     $255,PreLp

        % Stable scatter into dst
        SET     $4,0
ScatLp  SLU     $5,$4,3
        LDO     $6,$0,$5        % key
        SRU     $7,$6,$3
        AND     $7,$7,#f        % bucket b
        SLU     $7,$7,3
        LDO     $8,$2,$7        % pos = Cnt[b]
        SLU     $10,$8,3
        STO     $6,$1,$10       % dst[pos] <- key
        ADDU    $8,$8,1
        STO     $8,$2,$7        % Cnt[b]++
        ADDU    $4,$4,1
        CMP     $255,$4,N
        PBN     $255,ScatLp

        % Swap src <-> dst, advance shift by 4
        SET     $11,$0; SET $0,$1; SET $1,$11
        ADDU    $3,$3,4
        JMP     PassLp

Done    LDA     $255,Lbl; TRAP 0,Fputs,StdOut
        SET     $1,$0; SET $2,N
        PUSHJ   $0,PrintArr0
        SET     $255,0
        TRAP    0,Halt,0

PrintArr0 GET   $2,rJ
        SET     $3,0
1H      SLU     $4,$3,3
        LDO     $6,$0,$4
        PUSHJ   $5,PrintUInt
        ADDU    $3,$3,1
        CMP     $255,$3,$1
        BNN     $255,2F
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
        JMP     1B
2H      LDA     $255,NL; TRAP 0,Fputs,StdOut
        PUT     rJ,$2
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
