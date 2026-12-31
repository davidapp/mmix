% TAOCP Vol. 1 Fasc. 1, Section 1.3.2' - Hello, MMIX!
% Demonstrates LOC, GREG base addressing, LDA, and OS TRAP Fputs/Halt.

        LOC     Data_Segment
        GREG    @
Msg     BYTE    "Hello, MMIX World! (TAOCP Vol.1 Fasc.1)",10,0

        LOC     #100
Main    LDA     $255,Msg        % $255 <- address of Msg via GREG base
        TRAP    0,Fputs,StdOut  % write NUL-terminated string to StdOut
        SET     $255,0          % exit code = 0
        TRAP    0,Halt,0        % halt MMIX virtual machine
