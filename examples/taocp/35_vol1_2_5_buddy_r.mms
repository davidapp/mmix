% TAOCP Vol. 1, Section 2.5 - Algorithms R & S (Buddy System Memory Allocator)
% Manages a 256-byte arena (orders k = 4..8, block sizes 16..256 bytes) using
% Knuth's exact power-of-2 free lists AVAIL[k] and XOR buddy address L ^ (1 << k):
%   Algorithm R (Reserve): split smallest available order j >= k down to k
%   Algorithm S (Liberate): coalesce recursively with free buddy at L ^ (1 << k)
% Allocates 16, 32, 16, 64 -> frees in reverse/scrambled order -> verifies full
% coalescing back into 1 single 256-byte block at offset 0 (order 8)!

M       IS      8               % arena size = 2^8 = 256 bytes
TAG     IS      0               % byte 0: 1=free, 0=reserved
KVAL    IS      1               % byte 1: block order k
NEXT    IS      8               % octa: next free block offset (or -1)

        LOC     Data_Segment
        GREG    @
Avail   OCTA    -1,-1,-1,-1,-1,-1,-1,-1,0   % Avail[0..8]; Avail[8]=offset 0
Str1    BYTE    "2.5R Buddy alloc(16,32,16,64) offsets: ",0
Str2    BYTE    "2.5S After freeing all -> Avail[8]=",0
Str3    BYTE    " (coalesced=256B)",10,0
Sp      BYTE    " ",0
NL      BYTE    10,0
NumBuf  LOC     @+32

        GREG    @
Arena   LOC     @+256           % 256-byte buddy heap arena

        LOC     #100
Main    % Initialize initial 256-byte free block at offset 0 (TAG=1, KVAL=8, NEXT=-1)
        LDA     $0,Arena
        SET     $255,1; STBU $255,$0,TAG
        SET     $255,8; STBU $255,$0,KVAL
        NEG     $255,0,1; STO $255,$0,NEXT

        % Allocate 4 blocks: A=16(k=4), B=32(k=5), C=16(k=4), D=64(k=6)
        SET     $1,4; PUSHJ $0,BuddyAlloc   % $0 = offA (0)
        SET     $2,5; PUSHJ $1,BuddyAlloc   % $1 = offB (32)
        SET     $3,4; PUSHJ $2,BuddyAlloc   % $2 = offC (16)
        SET     $4,6; PUSHJ $3,BuddyAlloc   % $3 = offD (64)

        LDA     $255,Str1; TRAP 0,Fputs,StdOut
        SET     $5,$0; PUSHJ $4,PrintInt; LDA $255,Sp; TRAP 0,Fputs,StdOut
        SET     $5,$1; PUSHJ $4,PrintInt; LDA $255,Sp; TRAP 0,Fputs,StdOut
        SET     $5,$2; PUSHJ $4,PrintInt; LDA $255,Sp; TRAP 0,Fputs,StdOut
        SET     $5,$3; PUSHJ $4,PrintInt; LDA $255,NL; TRAP 0,Fputs,StdOut

        % Free in scrambled order: B(32), D(64), A(16), C(16) -> must coalesce to 256!
        SET     $5,$1; SET $6,5; PUSHJ $4,BuddyFree
        SET     $5,$3; SET $6,6; PUSHJ $4,BuddyFree
        SET     $5,$0; SET $6,4; PUSHJ $4,BuddyFree
        SET     $5,$2; SET $6,4; PUSHJ $4,BuddyFree

        LDA     $255,Str2; TRAP 0,Fputs,StdOut
        LDA     $4,Avail
        LDO     $6,$4,64        % Avail[8] (must be 0!)
        PUSHJ   $5,PrintInt
        LDA     $255,Str3; TRAP 0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% --- TAOCP Algorithm 2.5R: BuddyAlloc($0 = order k) -> offset in $0 (or -1) ---
BuddyAlloc LDA  $1,Avail
        LDA     $2,Arena
        SET     $3,$0           % R1: find smallest j >= k with Avail[j] != -1
R1      CMP     $255,$3,M
        BP      $255,RFail
        SLU     $4,$3,3
        LDO     $5,$1,$4        % L = Avail[j]
        PBNN    $5,R2           % found free block at offset L!
        ADDU    $3,$3,1
        JMP     R1
R2      % Remove L from Avail[j]
        ADDU    $6,$2,$5        % &Arena[L]
        LDO     $7,$6,NEXT
        STO     $7,$1,$4        % Avail[j] <- NEXT(L)
        SET     $255,0; STBU $255,$6,TAG   % mark L reserved (TAG=0)
R3      CMP     $255,$3,$0      % R3: split required if j > k?
        BZ      $255,RDone
        SUB     $3,$3,1         % R4: j <- j - 1
        SET     $8,1; SLU $8,$8,$3
        ADDU    $9,$5,$8        % P = L + 2^j (upper buddy)
        ADDU    $10,$2,$9       % &Arena[P]
        SET     $255,1; STBU $255,$10,TAG
        STBU    $3,$10,KVAL
        SLU     $4,$3,3
        LDO     $7,$1,$4
        STO     $7,$10,NEXT     % push P onto Avail[j]
        STO     $9,$1,$4
        JMP     R3
RDone   STBU    $0,$6,KVAL
        SET     $0,$5
        POP     1,0
RFail   NEG     $0,0,1
        POP     1,0

% --- TAOCP Algorithm 2.5S: BuddyFree($0 = offset L, $1 = order k) ---
BuddyFree LDA   $2,Avail
        LDA     $3,Arena
S1Loop  CMP     $255,$1,M       % S1: if k == M cannot coalesce further
        BZ      $255,S3
        SET     $4,1; SLU $4,$4,$1
        XOR     $5,$0,$4        % P = L ^ (1 << k)  (Knuth's XOR buddy!)
        ADDU    $6,$3,$5        % &Arena[P]
        LDBU    $7,$6,TAG
        BZ      $7,S3           % buddy is reserved -> cannot coalesce
        LDBU    $8,$6,KVAL
        CMP     $255,$8,$1      % buddy has different order -> cannot coalesce
        BNZ     $255,S3

        % S2: Remove buddy P from Avail[k] singly-linked list
        SLU     $9,$1,3
        LDO     $10,$2,$9       % cur = Avail[k]
        CMP     $255,$10,$5
        BNZ     $255,FindPrev
        LDO     $11,$6,NEXT
        STO     $11,$2,$9       % Avail[k] <- NEXT(P)
        JMP     Coalesce
FindPrev ADDU   $12,$3,$10
        LDO     $11,$12,NEXT
        CMP     $255,$11,$5
        BZ      $255,Unlink
        SET     $10,$11
        JMP     FindPrev
Unlink  LDO     $13,$6,NEXT
        STO     $13,$12,NEXT

Coalesce CMP    $255,$5,$0      % combined block starts at min(L, P)
        BNN     $255,1F
        SET     $0,$5
1H      ADDU    $1,$1,1         % k <- k + 1
        JMP     S1Loop

S3      % Insert coalesced block (L, k) onto Avail[k]
        ADDU    $6,$3,$0        % &Arena[L]
        SET     $255,1; STBU $255,$6,TAG
        STBU    $1,$6,KVAL
        SLU     $9,$1,3
        LDO     $10,$2,$9
        STO     $10,$6,NEXT
        STO     $0,$2,$9
        POP     0,0

PrintInt PUT    rD,0
        LDA     $1,NumBuf+30
        SET     $2,0; STBU $2,$1,1
        SET     $4,0
        PBNN    $0,1F
        SET     $4,1; NEG $0,0,$0
1H      DIVU    $0,$0,10
        GET     $3,rR; ADDU $3,$3,'0'
        STBU    $3,$1,0; SUBU $1,$1,1
        PBNZ    $0,1B
        BZ      $4,2F
        SET     $3,'-'; STBU $3,$1,0; SUBU $1,$1,1
2H      ADDU    $255,$1,1
        TRAP    0,Fputs,StdOut
        POP     0,0
