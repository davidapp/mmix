% TAOCP Vol. 1 Fasc. 1, Section 1.3.2' Exercise 22 [26]
% 5-Card Poker Hand Evaluator & Classifier:
%   Card encoding: suit = c >> 4 (0..3), rank = c & 15 (2..14 where 14=Ace).
%   Classifies all 9 standard poker hand categories (8=StraightFlush .. 0=HighCard),
%   including Wheel Straight (A-2-3-4-5)!
%   Evaluates 9 canonical test hands -> exact expected rank vector: 8 7 6 5 4 3 2 1 0!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.2'-22 [26] Poker Hand Eval (SF..HC): ",0
M1      BYTE    " (exact_9of9=",0
End     BYTE    ")",10,0
Sp      BYTE    " ",0
NumBuf  LOC     @+32
        LOC     (@+7)&-8
% 9 canonical hands (5 cards each = 45 octas; card = suit*16 + rank, rank 2..14)
% H0: Royal/Straight Flush (10s,Js,Qs,Ks,As) -> 8
% H1: Four of a Kind (7c,7d,7h,7s,Kc) -> 7
% H2: Full House (9c,9d,9h,4s,4c) -> 6
% H3: Flush (2h,5h,9h,Jh,Ah) -> 5
% H4: Wheel Straight (Ac,2d,3h,4s,5c) -> 4
% H5: Three of a Kind (Qd,Qh,Qs,8c,3d) -> 3
% H6: Two Pair (Jc,Jd,6h,6s,2c) -> 2
% H7: One Pair (Kc,Kd,10h,5s,2d) -> 1
% H8: High Card (Ac,Qd,9h,6s,2c) -> 0
Hands   OCTA    #0A,#0B,#0C,#0D,#0E
        OCTA    #07,#17,#27,#37,#0D
        OCTA    #09,#19,#29,#34,#04
        OCTA    #22,#25,#29,#2B,#2E
        OCTA    #0E,#12,#23,#34,#05
        OCTA    #1C,#2C,#3C,#08,#13
        GREG    @
Hands2  OCTA    #0B,#1B,#26,#36,#02
        OCTA    #0D,#1D,#2A,#35,#12
        OCTA    #0E,#1C,#29,#36,#02
Cnt     LOC     @+128           % rank frequency table Cnt[0..15]

        LOC     #100
Main    LDA     $255,Hdr
        TRAP    0,Fputs,StdOut

        LDA     $0,Hands
        SET     $1,0            % h = 0..8
        SET     $2,1            % allMatch = 1
1H      MUL     $3,$1,40        % 5 * 8 bytes per hand
        ADD     $5,$0,$3
        PUSHJ   $4,EvalHand     % $4 = category 0..8

        BZ      $1,2F
        LDA     $255,Sp
        TRAP    0,Fputs,StdOut
2H      SET     $6,$4
        PUSHJ   $5,PrintUInt

        SET     $7,8
        SUB     $7,$7,$1        % expected = 8 - h
        CMP     $255,$4,$7
        BZ      $255,3F
        SET     $2,0
3H      ADD     $1,$1,1
        CMP     $255,$1,9
        BN      $255,1B

        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        SET     $6,$2
        PUSHJ   $5,PrintUInt
        LDA     $255,End
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% EvalHand($0 = ptr to 5 card octas) -> $0 = category (8=SF,7=4K,6=FH,5=Fl,4=St,3=3K,2=2P,1=1P,0=HC)
EvalHand LDA    $1,Cnt
        SET     $2,0
        SET     $3,0
1H      SL      $4,$2,3
        STO     $3,$1,$4
        ADD     $2,$2,1
        CMP     $255,$2,16
        BN      $255,1B

        SET     $4,1            % isFlush = 1
        LDO     $5,$0,0
        SRU     $5,$5,4         % suit0
        SET     $6,0            % rankMask (bit r set if rank r present)
        SET     $2,0
2H      SL      $7,$2,3
        LDO     $8,$0,$7
        SRU     $9,$8,4         % suit
        CMP     $255,$9,$5
        BZ      $255,3F
        SET     $4,0            % not flush
3H      AND     $10,$8,15       % rank 2..14
        SL      $11,$10,3
        LDO     $12,$1,$11
        ADD     $12,$12,1
        STO     $12,$1,$11
        SET     $13,1
        SLU     $13,$13,$10
        OR      $6,$6,$13
        ADD     $2,$2,1
        CMP     $255,$2,5
        BN      $255,2B

        % Check straight: 5 distinct bits, either (max-min==4) or wheel #403C (bits 14,5,4,3,2)
        SET     $7,0            % isStraight
        SADD    $8,$6,0
        CMP     $255,$8,5
        BNZ     $255,NoSt
        SET     $9,#403C        % A,5,4,3,2
        CMP     $255,$6,$9
        BZ      $255,IsSt
        % Shift rankMask right until LSB == 1; straight iff result == 31 (#1F)
        SET     $10,$6
4H      AND     $11,$10,1
        BNZ     $11,5F
        SRU     $10,$10,1
        JMP     4B
5H      CMP     $255,$10,31
        BNZ     $255,NoSt
IsSt    SET     $7,1

NoSt    % Count multiplicity frequencies: n4, n3, n2
        SET     $8,0            % n4
        SET     $9,0            % n3
        SET     $10,0           % n2
        SET     $2,2
6H      SL      $11,$2,3
        LDO     $12,$1,$11
        CMP     $255,$12,4
        BNZ     $255,7F
        ADD     $8,$8,1
7H      CMP     $255,$12,3
        BNZ     $255,8F
        ADD     $9,$9,1
8H      CMP     $255,$12,2
        BNZ     $255,9F
        ADD     $10,$10,1
9H      ADD     $2,$2,1
        CMP     $255,$2,15
        BN      $255,6B

        % Classify
        AND     $255,$4,$7
        BZ      $255,Chk4K
        SET     $0,8
        POP     1,0
Chk4K   BZ      $8,ChkFH
        SET     $0,7
        POP     1,0
ChkFH   AND     $255,$9,$10
        BZ      $255,ChkFl
        SET     $0,6
        POP     1,0
ChkFl   BZ      $4,ChkSt
        SET     $0,5
        POP     1,0
ChkSt   BZ      $7,Chk3K
        SET     $0,4
        POP     1,0
Chk3K   BZ      $9,Chk2P
        SET     $0,3
        POP     1,0
Chk2P   CMP     $255,$10,2
        BNZ     $255,Chk1P
        SET     $0,2
        POP     1,0
Chk1P   BZ      $10,RetHC
        SET     $0,1
        POP     1,0
RetHC   SET     $0,0
        POP     1,0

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
