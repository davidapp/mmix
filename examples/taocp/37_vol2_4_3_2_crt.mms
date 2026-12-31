% TAOCP Vol. 2, Section 4.3.2 - Chinese Remainder Theorem (Garner's Algorithm)
% Reconstructs x from pairwise-coprime residues (u1 mod m1, u2 mod m2, u3 mod m3)
% via Knuth's mixed-radix Garner formula:
%   v1 = u1,  v2 = ((u2 - v1) * inv(m1, m2)) mod m2,
%   v3 = ((u3 - (v1 + v2*m1)) * inv(m1*m2, m3)) mod m3,  x = v1 + v2*m1 + v3*m1*m2
% Tests:
%   1) Sun-Tzu classic: (2 mod 3, 3 mod 5, 2 mod 7)  -> 23
%   2) Second system  : (1 mod 7, 4 mod 11, 12 mod 13) -> 246

        LOC     Data_Segment
        GREG    @
S1      BYTE    "4.3.2 CRT Sun-Tzu (2%3, 3%5, 2%7)    = ",0
S2      BYTE    "4.3.2 CRT System  (1%7, 4%11, 12%13) = ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        LOC     #100
Main    % 1) Sun-Tzu: (2 mod 3, 3 mod 5, 2 mod 7) = 23
        LDA     $255,S1; TRAP 0,Fputs,StdOut
        SET     $1,2; SET $2,3; SET $3,2; SET $4,3; SET $5,5; SET $6,7
        PUSHJ   $0,Crt3
        SET     $2,$0; PUSHJ $1,PrintUInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut

        % 2) System: (1 mod 7, 4 mod 11, 12 mod 13) = 246
        LDA     $255,S2; TRAP 0,Fputs,StdOut
        SET     $1,1; SET $2,4; SET $3,12; SET $4,7; SET $5,11; SET $6,13
        PUSHJ   $0,Crt3
        SET     $2,$0; PUSHJ $1,PrintUInt
        LDA     $255,NL; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% ModInv($0=a, $1=m) -> multiplicative inverse of a mod m (brute search for small coprime m)
ModInv  PUT     rD,0
        SET     $2,1
1H      MUL     $3,$0,$2
        DIVU    $4,$3,$1
        GET     $4,rR
        CMP     $255,$4,1
        BZ      $255,2F
        ADDU    $2,$2,1
        JMP     1B
2H      SET     $0,$2
        POP     1,0

% --- TAOCP 4.3.2 Garner CRT: Crt3($0=u1,$1=u2,$2=u3,$3=m1,$4=m2,$5=m3) -> x in $0 ---
Crt3    GET     $6,rJ
        PUT     rD,0
        SET     $7,$0           % v1 = u1
        % inv12 = ModInv(m1, m2)
        SET     $9,$3; SET $10,$4; PUSHJ $8,ModInv
        % diff2 = (u2 - v1) mod m2 (ensure non-negative)
        SUB     $9,$1,$7
        DIV     $10,$9,$4       % TAOCP floor DIV -> rR in [0..m2-1]!
        GET     $9,rR
        MUL     $9,$9,$8        % diff2 * inv12
        DIVU    $10,$9,$4
        GET     $9,rR           % $9 = v2

        % partial = v1 + v2 * m1,  m12 = m1 * m2
        MUL     $10,$9,$3
        ADD     $10,$7,$10      % $10 = v1 + v2*m1
        MUL     $11,$3,$4       % $11 = m1 * m2
        % inv123 = ModInv(m12 mod m3, m3)
        DIVU    $13,$11,$5; GET $13,rR
        SET     $14,$5; PUSHJ $12,ModInv   % $12 = inv(m12, m3)
        % diff3 = (u3 - partial) mod m3 (using TAOCP floor DIV!)
        SUB     $13,$2,$10
        DIV     $14,$13,$5
        GET     $13,rR
        MUL     $13,$13,$12
        DIVU    $14,$13,$5
        GET     $13,rR          % $13 = v3

        % x = partial + v3 * m12
        MUL     $14,$13,$11
        ADD     $0,$10,$14
        PUT     rJ,$6
        POP     1,0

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
