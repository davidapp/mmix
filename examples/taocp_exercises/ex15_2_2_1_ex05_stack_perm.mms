% TAOCP Vol. 1, Section 2.2.1 Exercise 5 [23]
% Stack-Sortable Permutation Recognizer (Knuth's Railroad Switching Yard):
%   Given target output permutation P[0..n-1] of 1..n, simulate pushing 1..n onto a
%   single stack and popping greedily whenever stack top == P[outIdx].
%   P is obtainable iff stack empties and all n elements match!
%   Tests: [3,2,5,6,4,1] -> 1 (valid), [3,1,2,4,5,6] -> 0 (contains 3-1-2), [2,3,1,5,6,4] -> 1.

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 2.2.1-5 [23] Stack-Permutable: [325641]=",0
Mid1    BYTE    ", [312456]=",0
Mid2    BYTE    ", [231564]=",0
NL      BYTE    10,0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
Perm1   OCTA    3,2,5,6,4,1
Perm2   OCTA    3,1,2,4,5,6
Perm3   OCTA    2,3,1,5,6,4
Stk     LOC     @+128

        LOC     #100
Main    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDA     $1,Perm1
        SET     $2,6
        PUSHJ   $0,CheckStackPerm
        SET     $1,$0
        PUSHJ   $0,PrintUInt

        LDA     $255,Mid1
        TRAP    0,Fputs,StdOut
        LDA     $1,Perm2
        SET     $2,6
        PUSHJ   $0,CheckStackPerm
        SET     $1,$0
        PUSHJ   $0,PrintUInt

        LDA     $255,Mid2
        TRAP    0,Fputs,StdOut
        LDA     $1,Perm3
        SET     $2,6
        PUSHJ   $0,CheckStackPerm
        SET     $1,$0
        PUSHJ   $0,PrintUInt

        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% CheckStackPerm($0 = permPtr, $1 = n) -> $0 = 1 if stack-obtainable else 0
CheckStackPerm LDA $2,Stk       % stack base
        SET     $3,0            % sp = 0
        SET     $4,1            % nextIn = 1..n
        SET     $5,0            % outIdx = 0..n-1
1H      CMP     $255,$5,$1
        BNN     $255,Ok
        SL      $6,$5,3
        LDO     $7,$0,$6        % target = perm[outIdx]
        % If stack non-empty and top == target, pop!
        BZ      $3,2F
        SUB     $8,$3,1
        SL      $8,$8,3
        LDO     $9,$2,$8        % top
        CMP     $255,$9,$7
        BNZ     $255,2F
        SUB     $3,$3,1         % pop
        ADD     $5,$5,1         % outIdx++
        JMP     1B
2H      % Otherwise must push nextIn <= n
        CMP     $255,$4,$1
        BP      $255,Fail
        SL      $8,$3,3
        STO     $4,$2,$8        % push nextIn
        ADD     $3,$3,1
        ADD     $4,$4,1
        JMP     1B
Ok      SET     $0,1
        POP     1,0
Fail    SET     $0,0
        POP     1,0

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
