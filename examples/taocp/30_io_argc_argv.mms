% TAOCP MMIX Startup Convention: $0 = argc, $1 = argv in Pool_Segment
% Inspect Pool_Segment (#4000000000000000) in Memory tab to view argv[]!
% Also demonstrates TAOCP ';' multi-statement lines.

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Command-line arguments (argc = ",0
Close   BYTE    "):",10,0
Pre     BYTE    "  argv[",0
Mid     BYTE    "] = ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    SET     $2,$0           % $2 <- argc
        SET     $3,$1           % $3 <- argv pointer in Pool_Segment
        LDA     $255,Hdr; TRAP 0,Fputs,StdOut
        SET     $5,$2
        PUSHJ   $4,PrintUInt
        LDA     $255,Close; TRAP 0,Fputs,StdOut

        SET     $4,0            % i = 0
Loop    CMP     $255,$4,$2      % while i < argc
        PBNN    $255,Done
        LDA     $255,Pre; TRAP 0,Fputs,StdOut
        SET     $6,$4
        PUSHJ   $5,PrintUInt
        LDA     $255,Mid; TRAP 0,Fputs,StdOut
        SLU     $6,$4,3         % byte offset = 8 * i
        LDOU    $255,$3,$6      % load argv[i] string pointer
        BZ      $255,Next
        TRAP    0,Fputs,StdOut
Next    LDA     $255,NL; TRAP 0,Fputs,StdOut
        ADDU    $4,$4,1
        JMP     Loop
Done    SET     $255,0; TRAP 0,Halt,0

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
