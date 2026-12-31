% TAOCP Vol. 1 Fasc. 1, Section 1.3.2' Exercise 25 [22]
% Byte/Bit-Packing Stream Codec: RFC 4648 Base64 Encoder & Round-Trip Decoder in Pure MMIXAL!
%   Packs 3 input octets (24 bits) into four 6-bit Base64 symbols with '=' padding,
%   then decodes the Base64 stream back to bytes and verifies byte-for-byte identity!
%   Input: "TAOCP MMIX!" (11 bytes -> 16 Base64 chars "VEFPO1AgTU1JWCEx" -> verify!)

        LOC     Data_Segment
        GREG    @
Hdr     BYTE    "Ex 1.3.2'-25 [22] Base64: '",0
M1      BYTE    "' -> '",0
M2      BYTE    "' -> roundtrip_ok=",0
NL      BYTE    10,0
B64Tbl  BYTE    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
Plain   BYTE    "TAOCP MMIX!",0
PlainN  IS      11
        GREG    @
EncBuf  LOC     @+64
DecBuf  LOC     @+64
DecTbl  LOC     @+128           % ASCII -> 6-bit value (255 = invalid)
        GREG    @
NumBuf  LOC     @+32

        LOC     #100
Main    % 1) Encode Plain (11 bytes) -> EncBuf
        LDA     $1,Plain
        SET     $2,PlainN
        LDA     $3,EncBuf
        PUSHJ   $0,B64Encode    % $0 = encoded length (16)

        % 2) Build reverse lookup table DecTbl[0..127]
        LDA     $1,DecTbl
        SET     $2,0
        SET     $3,255
1H      STB     $3,$1,$2
        ADD     $2,$2,1
        CMP     $255,$2,128
        BN      $255,1B
        LDA     $4,B64Tbl
        SET     $2,0
2H      LDBU    $5,$4,$2
        STB     $2,$1,$5
        ADD     $2,$2,1
        CMP     $255,$2,64
        BN      $255,2B

        % 3) Decode EncBuf ($0 bytes) -> DecBuf
        LDA     $2,EncBuf
        SET     $3,$0
        LDA     $4,DecBuf
        PUSHJ   $1,B64Decode    % $1 = decoded length

        % 4) Verify DecLen == PlainN and byte-for-byte equality
        SET     $2,1
        CMP     $255,$1,PlainN
        BZ      $255,3F
        SET     $2,0
        JMP     DoneCmp
3H      LDA     $3,Plain
        LDA     $4,DecBuf
        SET     $5,0
4H      LDBU    $6,$3,$5
        LDBU    $7,$4,$5
        CMP     $255,$6,$7
        BZ      $255,5F
        SET     $2,0
5H      ADD     $5,$5,1
        CMP     $255,$5,PlainN
        BN      $255,4B

DoneCmp LDA     $255,Hdr
        TRAP    0,Fputs,StdOut
        LDA     $255,Plain
        TRAP    0,Fputs,StdOut
        LDA     $255,M1
        TRAP    0,Fputs,StdOut
        LDA     $255,EncBuf
        TRAP    0,Fputs,StdOut
        LDA     $255,M2
        TRAP    0,Fputs,StdOut
        SET     $4,$2
        PUSHJ   $3,PrintUInt
        LDA     $255,NL
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% B64Encode($0=src, $1=len, $2=dst) -> $0=outLen (null-terminated)
B64Encode LDA   $3,B64Tbl
        SET     $4,0            % in idx
        SET     $5,0            % out idx
1H      CMP     $255,$4,$1
        BNN     $255,EncEnd
        SUB     $6,$1,$4        % rem = len - i
        LDBU    $7,$0,$4        % b0
        SET     $8,0            % b1
        SET     $9,0            % b2
        CMP     $255,$6,2
        BN      $255,2F
        ADD     $10,$4,1
        LDBU    $8,$0,$10
2H      CMP     $255,$6,3
        BN      $255,3F
        ADD     $10,$4,2
        LDBU    $9,$0,$10
3H      SLU     $11,$7,16
        SLU     $12,$8,8
        OR      $11,$11,$12
        OR      $11,$11,$9      % 24-bit triple

        % c0 = (t >> 18) & 63
        SRU     $12,$11,18
        AND     $12,$12,63
        LDBU    $13,$3,$12
        STB     $13,$2,$5
        ADD     $5,$5,1

        % c1 = (t >> 12) & 63
        SRU     $12,$11,12
        AND     $12,$12,63
        LDBU    $13,$3,$12
        STB     $13,$2,$5
        ADD     $5,$5,1

        % c2 = rem>=2 ? tbl[(t>>6)&63] : '='
        SET     $13,'='
        CMP     $255,$6,2
        BN      $255,4F
        SRU     $12,$11,6
        AND     $12,$12,63
        LDBU    $13,$3,$12
4H      STB     $13,$2,$5
        ADD     $5,$5,1

        % c3 = rem>=3 ? tbl[t&63] : '='
        SET     $13,'='
        CMP     $255,$6,3
        BN      $255,5F
        AND     $12,$11,63
        LDBU    $13,$3,$12
5H      STB     $13,$2,$5
        ADD     $5,$5,1

        ADD     $4,$4,3
        JMP     1B
EncEnd  SET     $13,0
        STB     $13,$2,$5
        SET     $0,$5
        POP     1,0

% B64Decode($0=src, $1=len, $2=dst) -> $0=outLen
B64Decode LDA   $3,DecTbl
        SET     $4,0            % in idx
        SET     $5,0            % out idx
1H      ADD     $6,$4,3
        CMP     $255,$6,$1
        BNN     $255,DecEnd
        LDBU    $7,$0,$4
        LDBU    $7,$3,$7        % v0
        ADD     $8,$4,1
        LDBU    $8,$0,$8
        LDBU    $8,$3,$8        % v1
        ADD     $9,$4,2
        LDBU    $10,$0,$9       % raw c2
        ADD     $11,$4,3
        LDBU    $12,$0,$11      % raw c3
        SET     $13,0
        CMP     $255,$10,'='
        BZ      $255,2F
        LDBU    $13,$3,$10      % v2
2H      SET     $14,0
        CMP     $255,$12,'='
        BZ      $255,3F
        LDBU    $14,$3,$12      % v3
3H      SLU     $15,$7,18
        SLU     $16,$8,12
        OR      $15,$15,$16
        SLU     $16,$13,6
        OR      $15,$15,$16
        OR      $15,$15,$14     % 24-bit triple

        SRU     $16,$15,16
        STB     $16,$2,$5
        ADD     $5,$5,1
        CMP     $255,$10,'='
        BZ      $255,4F
        SRU     $16,$15,8
        STB     $16,$2,$5
        ADD     $5,$5,1
        CMP     $255,$12,'='
        BZ      $255,4F
        STB     $15,$2,$5
        ADD     $5,$5,1
4H      ADD     $4,$4,4
        JMP     1B
DecEnd  SET     $16,0
        STB     $16,$2,$5
        SET     $0,$5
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
