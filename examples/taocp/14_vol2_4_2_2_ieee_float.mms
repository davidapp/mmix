% TAOCP Vol. 2, Sections 4.2.1-4.2.2 - IEEE-754 Float, FSQRT & Epsilon FEQLE
% Computes sqrt(2) via exact IEEE-754 FSQRT and via 6 Newton-Raphson iterations,
% then verifies approximate equality using TAOCP's FEQLE with epsilon rE = 1e-14.

        LOC     Data_Segment
        GREG    @
Two     OCTA    2.0
Half    OCTA    0.5
Scale   OCTA    1000000000.0    % 1e9 for fixed-point printing
Eps     OCTA    1e-14           % TAOCP epsilon rE
Msg1    BYTE    "FSQRT(2) * 1e9  = ",0
Msg2    BYTE    "Newton   * 1e9  = ",0
MsgEq   BYTE    "FEQLE(eps=1e-14): MATCH (1)",10,0
MsgNe   BYTE    "FEQLE(eps=1e-14): MISMATCH (0)",10,0
NL      BYTE    10,0
Buf     LOC     @+32

        LOC     #100
Main    LDO     $0,Two          % $0 = 2.0
        LDO     $1,Half         % $1 = 0.5
        FSQRT   $2,$0           % $2 = exact IEEE FSQRT(2.0)

        % 6 iterations of Newton-Raphson: x_{k+1} = 0.5 * (x_k + 2.0 / x_k)
        FLOT    $3,1            % x = 1.0
        SET     $4,6
1H      FDIV    $5,$0,$3        % 2.0 / x
        FADD    $5,$3,$5        % x + 2.0/x
        FMUL    $3,$5,$1        % 0.5 * (...)
        SUB     $4,$4,1
        PBP     $4,1B

        % Compare $2 and $3 with epsilon rE = 1e-14 using FEQLE
        LDO     $6,Eps
        PUT     rE,$6
        FEQLE   $7,$2,$3        % $7 = 1 iff |fsqrt - newton| <= eps * scale

        % Print scaled results (1414213562)
        LDO     $8,Scale
        LDA     $255,Msg1; TRAP 0,Fputs,StdOut
        FMUL    $9,$2,$8
        FIX     $11,$9
        PUSHJ   $10,PrintUInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        LDA     $255,Msg2; TRAP 0,Fputs,StdOut
        FMUL    $9,$3,$8
        FIX     $11,$9
        PUSHJ   $10,PrintUInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        BZ      $7,NotEq
        LDA     $255,MsgEq
        JMP     Done
NotEq   LDA     $255,MsgNe
Done    TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

PrintUInt PUT   rD,0
        LDA     $1,Buf+30
        SET     $2,0; STBU $2,$1,1
1H      DIVU    $0,$0,10
        GET     $3,rR; ADDU $3,$3,'0'
        STBU    $3,$1,0; SUBU $1,$1,1
        PBNZ    $0,1B
        ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
