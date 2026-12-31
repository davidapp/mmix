% TAOCP Vol. 1 Fasc. 1, Section 1.4.2' Exercise 8 [26]
% Symmetric Coroutine Streaming Run-Length Encoder <-> Decoder Pipeline (via GO):
%   Encoder coroutine reads raw string "AAABBBBBBCCDDDD" and yields (count, char) pairs;
%   Decoder coroutine consumes each pair on demand and reconstructs the exact original string!
%   Prints RLE form "3A6B2C4D" and verifies exact decoded round-trip!

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.4.2'-8 [26] Coro RLE: ",0
Arr1    BYTE    " -> ",0
Arr2    BYTE    " (match=",0
End     BYTE    ")",10,0
Src     BYTE    "AAABBBBBBCCDDDD",0
RleOut  LOC     @+32
DecOut  LOC     @+32
NumBuf  LOC     @+16

        LOC     #100
Main    % Coroutine registers:
        %   $0 = EncPC, $1 = DecPC
        %   $2 = msgCnt (0=EOF), $3 = msgCh
        %   $4 = srcPtr, $5 = rlePtr, $6 = decPtr
        GETA    $0,Encoder
        LDA     $4,Src
        LDA     $5,RleOut
        LDA     $6,DecOut

% Decoder pulls (count, char) tokens from Encoder via GO
Decoder GO      $1,$0,0         % resume Encoder -> returns ($2=cnt, $3=ch)
        BZ      $2,DecDone
        % Append "<cnt><ch>" to RleOut
        ADDU    $7,$2,'0'
        STBU    $7,$5,0
        ADDU    $5,$5,1
        STBU    $3,$5,0
        ADDU    $5,$5,1
        % Expand <cnt> copies of <ch> into DecOut
1H      STBU    $3,$6,0
        ADDU    $6,$6,1
        SUB     $2,$2,1
        PBNZ    $2,1B
        JMP     Decoder

% Encoder reads runs from $4 (Src) and yields ($2=cnt, $3=ch) to Decoder
Encoder LDBU    $3,$4,0
        BZ      $3,EncEOF
        SET     $2,1            % run length = 1
        ADDU    $4,$4,1
2H      LDBU    $8,$4,0
        CMP     $255,$8,$3
        BNZ     $255,3F
        ADD     $2,$2,1
        ADDU    $4,$4,1
        JMP     2B
3H      GO      $0,$1,0         % yield ($2, $3) to Decoder
        JMP     Encoder
EncEOF  SET     $2,0
        GO      $0,$1,0
        JMP     EncEOF

DecDone SET     $7,0
        STBU    $7,$5,0
        STBU    $7,$6,0

        % Verify DecOut == Src byte by byte
        LDA     $7,Src
        LDA     $8,DecOut
        SET     $9,1            % match = 1
4H      LDBU    $10,$7,0
        LDBU    $11,$8,0
        CMP     $255,$10,$11
        BNZ     $255,NoMatch
        BZ      $10,Prt
        ADDU    $7,$7,1
        ADDU    $8,$8,1
        JMP     4B
NoMatch SET     $9,0

Prt     LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDA     $255,RleOut
        TRAP    0,Fputs,StdOut
        LDA     $255,Arr1
        TRAP    0,Fputs,StdOut
        LDA     $255,DecOut
        TRAP    0,Fputs,StdOut
        LDA     $255,Arr2
        TRAP    0,Fputs,StdOut
        ADDU    $9,$9,'0'
        LDA     $10,NumBuf
        STBU    $9,$10,0
        SET     $11,0
        STBU    $11,$10,1
        SET     $255,$10
        TRAP    0,Fputs,StdOut
        LDA     $255,End
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0
