% TAOCP Vol. 3, Section 6.1 Exercise 11 [19]
% Self-Organizing Linear Search: Move-to-Front (MTF) vs Static Order Comparison.
% Runs a 20-query skewed (Zipf-like) workload over 8 items {1..8} where items 7 and 8
% are hot at the tail of the initial list:
%   Static list incurs high probes; MTF adapts immediately and slashes total comparisons!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 6.1-11 [19] Self-Org List (20 queries): static_probes=",0
Mid1    BYTE    ", mtf_probes=",0
Mid2    BYTE    ", mtf_head=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Trace   OCTA    8,7,8,8,7,6,8,7,8,5,8,7,8,8,7,8,4,8,7,8
NTrace  IS      20
        GREG    @
StatLst OCTA    1,2,3,4,5,6,7,8
MtfLst  OCTA    1,2,3,4,5,6,7,8

        LOC     #100
Main    LDA     $0,Trace
        LDA     $1,StatLst
        LDA     $2,MtfLst
        SET     $3,0            % staticProbes
        SET     $4,0            % mtfProbes
        SET     $5,0            % q = 0..19

QLoop   SL      $6,$5,3
        LDO     $7,$0,$6        % target = Trace[q]

        % 1) Static linear search
        SET     $8,0
1H      ADD     $3,$3,1
        SL      $9,$8,3
        LDO     $10,$1,$9
        CMP     $255,$10,$7
        BZ      $255,2F
        ADD     $8,$8,1
        JMP     1B

2H      % 2) Move-to-Front linear search
        SET     $8,0
3H      ADD     $4,$4,1
        SL      $9,$8,3
        LDO     $10,$2,$9
        CMP     $255,$10,$7
        BZ      $255,4F
        ADD     $8,$8,1
        JMP     3B
4H      % Shift MtfLst[0..pos-1] right by 1, place target at MtfLst[0]
        SET     $11,$8
5H      BZ      $11,6F
        SUB     $12,$11,1
        SL      $13,$12,3
        LDO     $14,$2,$13
        SL      $13,$11,3
        STO     $14,$2,$13
        SUB     $11,$11,1
        JMP     5B
6H      STO     $7,$2,0

        ADD     $5,$5,1
        CMP     $255,$5,NTrace
        BN      $255,QLoop

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $7,$3
        PUSHJ   $6,PrintUInt
        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        SET     $7,$4
        PUSHJ   $6,PrintUInt
        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        LDO     $7,$2,0         % head of MTF list = 8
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
