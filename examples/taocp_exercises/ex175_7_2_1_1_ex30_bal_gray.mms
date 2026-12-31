% TAOCP Vol. 4A, Section 7.2.1.1 Exercise 30 [26]
% Balanced 4-Bit Gray Code Generator & Uniform Transition-Count Auditor (Bhat-Savage / Knuth!):
%   Standard Binary Reflected 4-bit Gray Code flips bits [b0,b1,b2,b3] unequally: [8, 4, 2, 2] times!
%   Balanced 4-Bit Gray Code is a cyclic Hamiltonian tour of Q_4 where EVERY coordinate bit flips
%   EXACTLY 16/4 = 4 times: transition counts = [4, 4, 4, 4]!
%   Constructs the canonical balanced 4-bit Gray code dynamically via Knuth's backtracking / transition
%   sequence, audits ALL 16 states unique (bitmask == #FFFF), ALL 16 cyclic steps Hamming-distance == 1,
%   AND compares exact transition histograms: std=[8 4 2 2] vs bal=[4 4 4 4]!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.1.1-30 [26] Balanced 4-Bit Gray: std=[",0
M1      BYTE    "] | bal=[",0
M2      BYTE    "] (cyc_ok=",0
End     BYTE    ")",10,0
Sp      BYTE    " ",0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% Backtracking search finds the lexicographically first balanced cyclic 4-bit Gray code starting at 0!
% Path[0..15] = sequence of 4-bit codewords, FlipCnt[0..3] = flips per bit (each capped at 4!)
StdCnt  OCTA    0,0,0,0
BalCnt  OCTA    0,0,0,0
Path    LOC     @+128
        GREG    @
Found   OCTA    0

        LOC     #100
Main    % 1) Measure transition histogram of standard Binary Reflected 4-bit Gray code g(k) = k ^ (k>>1)
        LDA     $0,StdCnt
        SET     $1,0
1H      SRU     $2,$1,1
        XOR     $2,$1,$2        % g(k)
        ADD     $3,$1,1
        AND     $3,$3,15
        SRU     $4,$3,1
        XOR     $4,$3,$4        % g((k+1)%16)
        XOR     $5,$2,$4        % single changed bit!
        SET     $6,0
2H      SRU     $7,$5,$6
        AND     $7,$7,1
        BNZ     $7,3F
        ADD     $6,$6,1
        JMP     2B
3H      SL      $8,$6,3
        LDO     $9,$0,$8
        ADD     $9,$9,1
        STO     $9,$0,$8
        ADD     $1,$1,1
        CMP     $255,$1,16
        BN      $255,1B

        % 2) Search for a balanced cyclic 4-bit Gray code (each bit flips <= 4 times -> exact [4,4,4,4]!)
        LDA     $1,Path
        SET     $2,0
        STO     $2,$1,0         % Path[0] = 0
        STO     $2,Found
        % DFS(step=1, cur=0, usedMask=1)
        SET     $4,1            % step = 1
        SET     $5,0            % cur = 0
        SET     $6,1            % usedMask = (1<<0)
        PUSHJ   $3,FindBal

        % 3) Independently audit the found Path[0..15]: all 16 distinct + all 16 cyclic steps Hamming-1 + BalCnt==[4,4,4,4]!
        SET     $2,0            % seenMask
        SET     $3,1            % cycOk = 1
        LDA     $4,BalCnt
        SET     $5,0
        STO     $5,$4,0
        STO     $5,$4,8
        STO     $5,$4,16
        STO     $5,$4,24

        SET     $5,0
4H      SL      $6,$5,3
        LDO     $7,$1,$6        % u = Path[i]
        SET     $8,1
        SLU     $8,$8,$7
        OR      $2,$2,$8
        ADD     $9,$5,1
        AND     $9,$9,15
        SL      $9,$9,3
        LDO     $10,$1,$9       % v = Path[(i+1)%16]
        XOR     $11,$7,$10
        SADD    $12,$11,0
        CMP     $255,$12,1
        BZ      $255,5F
        SET     $3,0            % not Hamming-1!
5H      SET     $13,0
6H      SRU     $14,$11,$13
        AND     $14,$14,1
        BNZ     $14,7F
        ADD     $13,$13,1
        JMP     6B
7H      SL      $14,$13,3
        LDO     $15,$4,$14
        ADD     $15,$15,1
        STO     $15,$4,$14
        ADD     $5,$5,1
        CMP     $255,$5,16
        BN      $255,4B

        SET     $6,#FFFF
        CMP     $255,$2,$6
        BZ      $255,8F
        SET     $3,0            % missing codeword!

8H      LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        SET     $5,0
9H      BZ      $5,P1
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
P1      SL      $6,$5,3
        LDO     $8,$0,$6
        PUSHJ   $7,PrintUInt
        ADD     $5,$5,1
        CMP     $255,$5,4
        BN      $255,9B

        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $5,0
P2      BZ      $5,P3
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
P3      SL      $6,$5,3
        LDO     $8,$4,$6
        PUSHJ   $7,PrintUInt
        ADD     $5,$5,1
        CMP     $255,$5,4
        BN      $255,P2

        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $8,$3
        PUSHJ   $7,PrintUInt
        LDA     $255,End
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% FindBal($0=step, $1=cur, $2=usedMask) — DFS with transition cap <= 4 per bit!
FindBal LDO     $3,Found
        BNZ     $3,FBRet
        CMP     $255,$0,16
        BN      $255,TryBits
        % Base case step==16: cur must be Hamming-1 from 0 (i.e. popcount(cur)==1) and its bit cnt < 4!
        SADD    $4,$1,0
        CMP     $255,$4,1
        BNZ     $255,FBRet
        SET     $5,0
1H      SRU     $6,$1,$5
        AND     $6,$6,1
        BNZ     $6,2F
        ADD     $5,$5,1
        JMP     1B
2H      LDA     $6,BalCnt
        SL      $7,$5,3
        LDO     $8,$6,$7
        CMP     $255,$8,3       % final closing flip makes count == 4!
        BNZ     $255,FBRet
        SET     $9,1
        STO     $9,Found
        POP     0,0

TryBits GET     $3,rJ
        LDA     $4,BalCnt
        LDA     $5,Path
        SET     $6,0            % bit b = 0..3
BitLp   LDO     $7,Found
        BNZ     $7,FBDone
        SL      $8,$6,3
        LDO     $9,$4,$8        % BalCnt[b]
        CMP     $255,$9,4
        BNN     $255,NextB      % cap at 4 flips!
        SET     $10,1
        SLU     $10,$10,$6
        XOR     $11,$1,$10      % nxt = cur ^ (1<<b)
        SET     $12,1
        SLU     $12,$12,$11
        AND     $13,$2,$12
        BNZ     $13,NextB       % already visited!

        % Take step!
        ADD     $9,$9,1
        STO     $9,$4,$8
        SL      $14,$0,3
        STO     $11,$5,$14      % Path[step] = nxt

        ADD     $16,$0,1
        SET     $17,$11
        OR      $18,$2,$12
        PUSHJ   $15,FindBal

        LDO     $7,Found
        BNZ     $7,FBDone
        % Undo BalCnt[b]
        LDO     $9,$4,$8
        SUB     $9,$9,1
        STO     $9,$4,$8
NextB   ADD     $6,$6,1
        CMP     $255,$6,4
        BN      $255,BitLp
FBDone  PUT     rJ,$3
FBRet   POP     0,0

PrintUInt LDA   $1,NumBuf
        ADD     $2,$1,31
        SET     $3,0
        STB     $3,$2,0
1H      DIVU    $0,$0,10
        GET     $4,rR
        ADD     $4,$4,'0'
        SUB     $2,$2,1
        STB     $4,$2,0
        BNZ     $0,1B
        SET     $255,$2
        TRAP    0,Fputs,StdOut
        POP     0,0
