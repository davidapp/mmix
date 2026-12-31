% TAOCP Vol. 4A, Section 7.1.1 Exercise 30 [24]
% Post's Lattice & Boolean Function Clone Classifier (Monotone, Self-Dual, Affine, Horn, Krom!):
%   Given a 4-variable Boolean function as a 16-bit truth table tt (bit i = f(x3,x2,x1,x0)):
%     - Monotone:  forall a,b: (a & b) == a => f(a) <= f(b)
%     - Self-Dual: forall a: f(a) != f(15 ^ a)
%     - Affine:    forall a,b,c: f(a) ^ f(b) ^ f(c) == f(a ^ b ^ c)
%     - Horn:      forall a,b: f(a)==1 && f(b)==1 => f(a & b)==1  (closed under bitwise AND!)
%     - Krom:      forall a,b,c: f(a)==1 && f(b)==1 && f(c)==1 => f(maj(a,b,c))==1 (2-CNF!)
%   Classifies 4 iconic functions:
%     F1 = maj3(x0,x1,x2)  (#E8E8): Mono=1, SD=1, Aff=0, Horn=0, Krom=1 (mask #1B? bits: M,S,A,H,K!)
%     F2 = x0^x1^x2^x3     (#6996): Mono=0, SD=0, Aff=1, Horn=0, Krom=0
%     F3 = (x0 & x1)       (#8888): Mono=1, SD=0, Aff=0, Horn=1, Krom=1
%     F4 = (~x0 | ~x1)     (#7777): Mono=0, SD=0, Aff=0, Horn=1, Krom=1

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 7.1.1-30 [24] Post Boolean Clones (MSAHK): maj3=",0
M1      BYTE    ", parity4=",0
M2      BYTE    ", x0&x1=",0
M3      BYTE    ", ~x0|~x1=",0
NL      BYTE    10,0
StrBuf  LOC     @+16
        LOC     (@+7)&-8
% 16-bit truth tables (bit i = f(i), where x0=bit0, x1=bit1, x2=bit2, x3=bit3):
%   maj3(x0,x1,x2): true for 3,5,6,7 (nibble #E8) -> #E8E8
%   parity4: 0->0,1->1,2->1,3->0,4->1,5->0,6->0,7->1 -> low byte #96, high byte #69 -> #6996
%   x0 & x1: true iff (i & 3)==3 -> bits 3,7,11,15 -> #8888
%   ~x0 | ~x1: false iff (i & 3)==3 -> #7777
F_Maj3  OCTA    #E8E8
F_Par4  OCTA    #6996
F_And2  OCTA    #8888
F_Nand2 OCTA    #7777

        LOC     #100
Main    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDO     $1,F_Maj3
        PUSHJ   $0,PrintClass

        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        LDO     $1,F_Par4
        PUSHJ   $0,PrintClass

        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        LDO     $1,F_And2
        PUSHJ   $0,PrintClass

        LDA     $255,M3
        TRAP    0,Fputs,StdOut
        LDO     $1,F_Nand2
        PUSHJ   $0,PrintClass

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% PrintClass($0 = 16-bit truth table) — prints 5-char binary tag "MSAHK" (e.g., "11001")!
PrintClass SET  $1,1            % Mono
        SET     $2,1            % Self-Dual
        SET     $3,1            % Affine
        SET     $4,1            % Horn (closed under AND)
        SET     $5,1            % Krom (closed under bitwise majority!)

        % Check Self-Dual: forall a in 0..15, bit(a) != bit(15^a)
        SET     $6,0
1H      SRU     $7,$0,$6
        AND     $7,$7,1
        XOR     $8,$6,15
        SRU     $8,$0,$8
        AND     $8,$8,1
        CMP     $255,$7,$8
        BNZ     $255,2F
        SET     $2,0
2H      ADD     $6,$6,1
        CMP     $255,$6,16
        BN      $255,1B

        % Check Monotone & Horn over all pairs (a, b) in 0..15 x 0..15
        SET     $6,0
3H      SRU     $7,$0,$6
        AND     $7,$7,1         % fa
        SET     $8,0
4H      SRU     $9,$0,$8
        AND     $9,$9,1         % fb
        % Monotone: if (a & b) == a and fa > fb -> not monotone
        AND     $10,$6,$8
        CMP     $255,$10,$6
        BNZ     $255,5F
        CMP     $255,$7,$9
        BNP     $255,5F
        SET     $1,0
5H      % Horn: if fa==1 and fb==1 and f(a&b)==0 -> not Horn
        AND     $11,$7,$9
        BZ      $11,6F
        SRU     $12,$0,$10
        AND     $12,$12,1
        BNZ     $12,6F
        SET     $4,0
6H      ADD     $8,$8,1
        CMP     $255,$8,16
        BN      $255,4B
        ADD     $6,$6,1
        CMP     $255,$6,16
        BN      $255,3B

        % Check Affine & Krom over all triples (a, b, c) in 0..15^3 (4096 iters, instant!)
        SET     $6,0            % a
7H      SRU     $7,$0,$6
        AND     $7,$7,1         % fa
        SET     $8,0            % b
8H      SRU     $9,$0,$8
        AND     $9,$9,1         % fb
        SET     $10,0           % c
9H      SRU     $11,$0,$10
        AND     $11,$11,1       % fc
        % Affine: fa ^ fb ^ fc == f(a ^ b ^ c)
        XOR     $12,$6,$8
        XOR     $12,$12,$10
        SRU     $12,$0,$12
        AND     $12,$12,1
        XOR     $13,$7,$9
        XOR     $13,$13,$11
        CMP     $255,$12,$13
        BZ      $255,ChkKrom
        SET     $3,0
ChkKrom % Krom: if fa==1 && fb==1 && fc==1 -> f((a&b)|(a&c)|(b&c)) == 1
        AND     $12,$7,$9
        AND     $12,$12,$11
        BZ      $12,NxtC
        AND     $13,$6,$8
        AND     $14,$6,$10
        OR      $13,$13,$14
        AND     $14,$8,$10
        OR      $13,$13,$14     % maj(a,b,c)
        SRU     $13,$0,$13
        AND     $13,$13,1
        BNZ     $13,NxtC
        SET     $5,0
NxtC    ADD     $10,$10,1
        CMP     $255,$10,16
        BN      $255,9B
        ADD     $8,$8,1
        CMP     $255,$8,16
        BN      $255,8B
        ADD     $6,$6,1
        CMP     $255,$6,16
        BN      $255,7B

        % Format 5-char string "MSAHK"
        LDA     $15,StrBuf
        ADD     $1,$1,'0'
        STB     $1,$15,0
        ADD     $2,$2,'0'
        STB     $2,$15,1
        ADD     $3,$3,'0'
        STB     $3,$15,2
        ADD     $4,$4,'0'
        STB     $4,$15,3
        ADD     $5,$5,'0'
        STB     $5,$15,4
        SET     $6,0
        STB     $6,$15,5
        SET     $255,$15
        TRAP    0,Fputs,StdOut
        POP     0,0
