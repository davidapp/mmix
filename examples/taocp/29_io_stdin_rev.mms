% TAOCP OS TRAP Showcase - Interactive StdIn String Reversal (Fgets / Fputs)
% Reads a line from StdIn via TRAP 0,Fgets,StdIn, reverses it in place,
% and prints the reversed string via TRAP 0,Fputs,StdOut.

        LOC     Data_Segment
        GREG    @
InBuf   LOC     @+128
ArgRead OCTA    InBuf,128       % {buffer, maxSize} for Fgets
LblIn   BYTE    "Input : ",0
LblOut  BYTE    "Output: ",0
NL      BYTE    10,0

        LOC     #100
Main    LDA     $255,ArgRead
        TRAP    0,Fgets,StdIn   % $255 <- bytes read (or -1 on EOF)
        BN      $255,Done
        SET     $0,$255         % $0 = len
        LDA     $1,InBuf        % $1 = buf

        % Strip trailing newline if present
        BZ      $0,Show
        SUBU    $2,$0,1
        LDBU    $3,$1,$2
        CMP     $4,$3,10
        BNZ     $4,Show
        SET     $3,0
        STBU    $3,$1,$2
        SET     $0,$2

Show    LDA     $255,LblIn; TRAP 0,Fputs,StdOut
        SET     $255,$1; TRAP 0,Fputs,StdOut
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        % Reverse bytes in-place: left=$2 (0), right=$3 (len-1)
        SET     $2,0
        SUB     $3,$0,1
RevLoop CMP     $4,$2,$3
        BNN     $4,PrintOut
        LDBU    $5,$1,$2
        LDBU    $6,$1,$3
        STBU    $6,$1,$2
        STBU    $5,$1,$3
        ADDU    $2,$2,1
        SUB     $3,$3,1
        JMP     RevLoop

PrintOut LDA    $255,LblOut; TRAP 0,Fputs,StdOut
        SET     $255,$1; TRAP 0,Fputs,StdOut
        LDA     $255,NL; TRAP 0,Fputs,StdOut
Done    SET     $255,0
        TRAP    0,Halt,0
