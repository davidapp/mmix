% TAOCP Vol. 4A, Section 7.2.1.1 - Algorithm G (Loopless Binary Gray Code)
% Generates all 2^4 = 16 4-bit binary reflected Gray codes using Knuth's exact
% parity-bit Algorithm G:
%   G1: a = 0, a_inf (parity) = 0
%   G2: visit a
%   G3: flip a_inf; if a_inf == 1 then j = 0 else j = tzcount(a) + 1
%   G4: if j == n terminate; flip bit j of a and repeat G2.

        LOC     Data_Segment
        GREG    @
N       IS      4
Hdr     BYTE    "TAOCP 7.2.1.1G (4-bit Gray Code):",10,0
Bits    BYTE    "0000",0
Sp      BYTE    " ",0
NL      BYTE    10,0

        LOC     #100
Main    LDA     $255,Hdr; TRAP 0,Fputs,StdOut
        SET     $0,0            % a = current 4-bit Gray code
        SET     $1,0            % a_inf = parity bit (0 or 1)
        SET     $2,0            % visited count
        LDA     $3,Bits

G2      % Format 4 bits MSB..LSB into Bits[0..3] and print
        SET     $4,3            % bit index 3..0
        SET     $5,0            % char pos 0..3
FmtLp   SRU     $6,$0,$4
        AND     $6,$6,1
        ADDU    $6,$6,'0'
        STBU    $6,$3,$5
        ADDU    $5,$5,1
        SUB     $4,$4,1
        PBNN    $4,FmtLp
        SET     $255,$3; TRAP 0,Fputs,StdOut

        ADDU    $2,$2,1
        AND     $7,$2,7         % newline every 8 codes, else space
        BZ      $7,1F
        LDA     $255,Sp; TRAP 0,Fputs,StdOut
        JMP     G3
1H      LDA     $255,NL; TRAP 0,Fputs,StdOut

G3      XOR     $1,$1,1         % flip parity a_inf
        BNZ     $1,G3Odd        % if a_inf == 1 -> j = 0
        % Even step: find j = index of rightmost 1-bit + 1
        SET     $8,0            % bit index k = 0
        SET     $9,$0           % copy of a
TzLp    BOD     $9,TzDone
        SRU     $9,$9,1
        ADDU    $8,$8,1
        JMP     TzLp
TzDone  ADDU    $8,$8,1         % j = k + 1
        JMP     G4
G3Odd   SET     $8,0            % j = 0

G4      CMP     $255,$8,N       % if j == N -> all 16 codes done!
        BZ      $255,Done
        SET     $10,1
        SLU     $10,$10,$8      % 1 << j
        XOR     $0,$0,$10       % flip bit j of a
        JMP     G2

Done    SET     $255,0
        TRAP    0,Halt,0
