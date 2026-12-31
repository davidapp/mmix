% TAOCP Vol. 1 Fasc. 1, Section 1.4.2' - Coroutines (In & Out)
% Knuth's classic character-decoding coroutine pair using symmetric GO jumps:
%   Coroutine In  : decodes run-length input (digit d + char c -> d+1 copies of c)
%   Coroutine Out : packs decoded chars into 3-char space-separated groups until '.'
% Example: "2A5B3C." -> "AAA BBB BBB CCC C."

inCo    IS      $0              % resume address of coroutine In
outCo   IS      $1              % resume address of coroutine Out
ch      IS      $2              % transferred character between In and Out
p       IS      $3              % In: input pointer
rep     IS      $4              % In: remaining repeat count
cnt     IS      $5              % Out: characters emitted in current 3-char group
outPtr  IS      $6              % Out: write pointer into OutBuf
t       IS      $255

        LOC     Data_Segment
        GREG    @
DefIn   BYTE    "2A5B3C.",0
OutBuf  LOC     @+256

        LOC     #100
Main    LDA     p,DefIn         % initialize In state
        LDA     outPtr,OutBuf   % initialize Out state
        SET     cnt,0
        GETA    inCo,In1        % entry point of coroutine In
        JMP     Out1            % start in coroutine Out

% --- Coroutine Out: requests chars from In, formats 3-char groups ---
Out1    GO      outCo,inCo,0    % switch to In -> returns next char in ch
        STBU    ch,outPtr,0
        ADDU    outPtr,outPtr,1
        CMP     t,ch,'.'        % period terminates stream
        BZ      t,Finish
        ADDU    cnt,cnt,1
        CMP     t,cnt,3
        PBN     t,Out1
        SET     cnt,0           % after 3 chars, check next char before spacing
        GO      outCo,inCo,0
        CMP     t,ch,'.'
        BZ      t,EmitDot
        SET     t,' '           % emit group separator space
        STBU    t,outPtr,0
        ADDU    outPtr,outPtr,1
        STBU    ch,outPtr,0     % emit the fetched char as 1st of next group
        ADDU    outPtr,outPtr,1
        SET     cnt,1
        JMP     Out1
EmitDot STBU    ch,outPtr,0
        ADDU    outPtr,outPtr,1

Finish  SET     t,10            % newline + NUL
        STBU    t,outPtr,0
        SET     t,0
        STBU    t,outPtr,1
        LDA     $255,OutBuf
        TRAP    0,Fputs,StdOut
        SET     $255,0
        TRAP    0,Halt,0

% --- Coroutine In: decodes "dC" -> (d+1) copies of C, yields each char via GO ---
In1     LDBU    ch,p,0          % read next raw byte
        ADDU    p,p,1
        BZ      ch,InEof        % safety guard if '.' missing
        CMP     t,ch,'0'
        BN      t,InSingle
        CMP     t,ch,'9'
        BP      t,InSingle
        SUBU    rep,ch,'0'      % rep = d (will emit d+1 copies total)
        LDBU    ch,p,0          % read repeated character
        ADDU    p,p,1
        BZ      ch,InEof
InRep   GO      inCo,outCo,0    % yield ch to Out
        SUB     rep,rep,1
        PBNN    rep,InRep       % emit rep+1 copies (rep = d, d-1, ..., 0)
        JMP     In1
InSingle GO     inCo,outCo,0    % yield single non-digit char
        JMP     In1
InEof   SET     ch,'.'
        GO      inCo,outCo,0
        JMP     InEof
