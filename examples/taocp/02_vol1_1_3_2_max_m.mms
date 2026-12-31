% TAOCP Vol. 1 Fasc. 1, Section 1.3.2' - Program M (Find the Maximum)
% Implements Algorithm 1.2.10M: finds maximum value m and largest index j in X[1..n].

j       IS      $0              % index of current maximum
m       IS      $1              % current maximum value
kk      IS      $2              % 8*k offset
xk      IS      $3              % X[k]
t       IS      $255            % temporary / TRAP argument

        LOC     Data_Segment
        GREG    @
X       OCTA    0               % X[0] unused (1-based TAOCP convention)
        OCTA    314,159,2653,589,7932,3846,2643,3832,7950,2884
N       IS      (@-X)/8-1       % n = 10 elements
LblMax  BYTE    "Max value = ",0
LblIdx  BYTE    ", index = ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    LDA     $4,X            % $4 <- base address of array X
        SET     $5,N            % $5 <- n (10)
        SL      kk,$5,3         % kk <- 8*n
        LDO     m,$4,kk         % m <- X[n]
        SET     j,$5            % j <- n
        JMP     3F              % enter TAOCP Program M loop

% --- Core TAOCP Program M loop ---
2H      LDO     xk,$4,kk        % xk <- X[k]
        CMP     t,xk,m          % compare X[k] with current max m
        PBNP    t,3F            % skip if X[k] <= m
        SET     m,xk            % new maximum found
        SR      j,kk,3          % j <- k
3H      SUB     kk,kk,8         % k <- k - 1
        PBP     kk,2B           % repeat while k > 0

% --- Print results ---
        LDA     $255,LblMax
        TRAP    0,Fputs,StdOut
        SET     $7,m
        PUSHJ   $6,PrintUInt
        LDA     $255,LblIdx
        TRAP    0,Fputs,StdOut
        SET     $7,j
        PUSHJ   $6,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% Subroutine PrintUInt($0 = unsigned integer)
PrintUInt PUT   rD,0            % clear high dividend rD for DIVU
        LDA     $1,NumBuf+30    % build digits right-to-left
        SET     $2,0
        STBU    $2,$1,1         % NUL terminator
1H      DIVU    $0,$0,10        % $0 = q, rR = digit
        GET     $3,rR
        ADDU    $3,$3,'0'
        STBU    $3,$1,0
        SUBU    $1,$1,1
        PBNZ    $0,1B
        ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
