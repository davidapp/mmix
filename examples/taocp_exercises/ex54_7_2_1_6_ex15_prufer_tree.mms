% TAOCP Vol. 4A, Section 7.2.1.6 Exercise 15 / Vol. 1 §2.3.4.4 [24]
% Prufer Code <-> Labeled Tree Bijection (Cayley's n^{n-2} Formula):
%   1) Decode Prufer code [4, 4, 4, 5] on n=6 labeled vertices {1..6} into 5 tree edges:
%      (1-4), (2-4), (3-4), (4-5), (5-6)
%   2) Re-encode the adjacency matrix back into Prufer code by repeatedly pruning the
%      smallest-label leaf, recovering exact [4, 4, 4, 5]!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.2.1.6-15 [24] Prufer [4,4,4,5] -> edges:",0
Sp      BYTE    " ",0
Dash    BYTE    "-",0
Mid     BYTE    " -> re-encoded:",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
N       IS      6
Code    OCTA    4,4,4,5         % length n-2 = 4
        GREG    @
Deg     LOC     @+64            % Deg[1..6]
ReCode  LOC     @+64            % Re-encoded Prufer code [0..3]
        GREG    @
% 7x7 adjacency matrix Adj[u*7 + v] (49 octas = 392 bytes)
Adj     LOC     @+400

        LOC     #100
Main    % Zero Adj[0..48] and init Deg[1..6] = 1
        LDA     $0,Adj
        SET     $1,0
        SET     $2,0
1H      SL      $3,$1,3
        STO     $2,$0,$3
        ADD     $1,$1,1
        CMP     $255,$1,49
        BN      $255,1B

        LDA     $1,Deg
        SET     $2,1
        SET     $3,1
2H      SL      $4,$2,3
        STO     $3,$1,$4        % Deg[v] = 1
        ADD     $2,$2,1
        CMP     $255,$2,N
        BNP     $255,2B

        % Increment Deg[Code[i]] for i=0..3
        LDA     $2,Code
        SET     $3,0
3H      SL      $4,$3,3
        LDO     $5,$2,$4
        SL      $6,$5,3
        LDO     $7,$1,$6
        ADD     $7,$7,1
        STO     $7,$1,$6
        ADD     $3,$3,1
        CMP     $255,$3,N-2
        BN      $255,3B

        LDA     $255,Hdr
        TRAP    0,Fputs,StdOut

        % Decode 4 edges from Code[0..3]
        SET     $3,0            % i = 0..3
DecLp   SL      $4,$3,3
        LDO     $5,$2,$4        % v = Code[i]
        % Find smallest leaf u in 1..6 with Deg[u] == 1
        SET     $6,1
FindL1  SL      $7,$6,3
        LDO     $8,$1,$7
        CMP     $255,$8,1
        BZ      $255,GotL1
        ADD     $6,$6,1
        JMP     FindL1
GotL1   % Add undirected edge (u=$6, v=$5), decrement Deg[u] and Deg[v]
        SET     $8,0
        STO     $8,$1,$7        % Deg[u] = 0
        SL      $8,$5,3
        LDO     $9,$1,$8
        SUB     $9,$9,1
        STO     $9,$1,$8        % Deg[v]--
        MUL     $9,$6,7
        ADD     $9,$9,$5
        SL      $9,$9,3
        SET     $10,1
        STO     $10,$0,$9       % Adj[u][v] = 1
        MUL     $9,$5,7
        ADD     $9,$9,$6
        SL      $9,$9,3
        STO     $10,$0,$9       % Adj[v][u] = 1
        % Print edge u-v
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $12,$6
        PUSHJ   $11,PrintUInt
        LDA     $255,Dash
        TRAP    0,Fputs,StdOut
        SET     $12,$5
        PUSHJ   $11,PrintUInt

        ADD     $3,$3,1
        CMP     $255,$3,N-2
        BN      $255,DecLp

        % Connect the final two vertices with Deg == 1
        SET     $5,0            % u
        SET     $6,0            % v
        SET     $3,1
4H      SL      $4,$3,3
        LDO     $7,$1,$4
        CMP     $255,$7,1
        BNZ     $255,5F
        BNZ     $5,GotV
        SET     $5,$3
        JMP     5F
GotV    SET     $6,$3
5H      ADD     $3,$3,1
        CMP     $255,$3,N
        BNP     $255,4B
        % Add edge (u=$5, v=$6)
        MUL     $9,$5,7
        ADD     $9,$9,$6
        SL      $9,$9,3
        SET     $10,1
        STO     $10,$0,$9
        MUL     $9,$6,7
        ADD     $9,$9,$5
        SL      $9,$9,3
        STO     $10,$0,$9
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $12,$5
        PUSHJ   $11,PrintUInt
        LDA     $255,Dash
        TRAP    0,Fputs,StdOut
        SET     $12,$6
        PUSHJ   $11,PrintUInt

        % Now RE-ENCODE tree Adj back into Prufer code!
        % First compute exact vertex degrees from Adj
        SET     $3,1
6H      SET     $4,0            % deg
        SET     $5,1
7H      MUL     $6,$3,7
        ADD     $6,$6,$5
        SL      $6,$6,3
        LDO     $7,$0,$6
        ADD     $4,$4,$7
        ADD     $5,$5,1
        CMP     $255,$5,N
        BNP     $255,7B
        SL      $6,$3,3
        STO     $4,$1,$6
        ADD     $3,$3,1
        CMP     $255,$3,N
        BNP     $255,6B

        LDA     $255,Mid
        TRAP    0,Fputs,StdOut
        SET     $3,0            % step 0..3
EncLp   % Find smallest u in 1..6 with Deg[u] == 1
        SET     $4,1
FindL2  SL      $5,$4,3
        LDO     $6,$1,$5
        CMP     $255,$6,1
        BZ      $255,GotL2
        ADD     $4,$4,1
        JMP     FindL2
GotL2   % Find unique neighbor v of u in Adj
        SET     $5,1
FindN   MUL     $6,$4,7
        ADD     $6,$6,$5
        SL      $6,$6,3
        LDO     $7,$0,$6
        BNZ     $7,GotN
        ADD     $5,$5,1
        JMP     FindN
GotN    % Remove edge (u, v), Deg[u]=0, Deg[v]--
        SET     $8,0
        STO     $8,$0,$6
        MUL     $6,$5,7
        ADD     $6,$6,$4
        SL      $6,$6,3
        STO     $8,$0,$6
        SL      $6,$4,3
        STO     $8,$1,$6
        SL      $6,$5,3
        LDO     $9,$1,$6
        SUB     $9,$9,1
        STO     $9,$1,$6
        % Print neighbor v (next Prufer digit)
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
        SET     $11,$5
        PUSHJ   $10,PrintUInt

        ADD     $3,$3,1
        CMP     $255,$3,N-2
        BN      $255,EncLp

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
