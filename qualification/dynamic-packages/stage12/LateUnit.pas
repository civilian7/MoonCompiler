unit LateUnit;

{$mode delphi}

{ a package the host loads while it runs: its threadvars have places of their own - in the host's thread, in a
  thread that ran before the package came, in one made after - and what it added with AddExitProc runs as it goes }

interface

implementation

uses
  LateQuiet;

threadvar
  First: Integer;
  Second: Integer;
  Words: string;

var
  Seen: ShortString;

function Probe(AParameter: Pointer): PtrInt;
begin
  { zero at first in a thread of its own, and its own after that }
  Seen := 'thread ' + Chr(Ord('0') + First) + Chr(Ord('0') + Second);
  First := 5;
  Second := 6;
  Seen := Seen + ' ' + Chr(Ord('0') + First) + Chr(Ord('0') + Second);
  Result := 0;
end;

procedure AtExit;
begin
  WriteLn('exit procedure');
end;

var
  Thread: TThreadID;

initialization
  First := 1;
  Second := 2;
  Words := 'kept';
  WriteLn('late ', First, ' ', Second, ' ', Words, ' ', Pointer(@First) <> Pointer(@Second), ' ',
    Pointer(@First) <> Pointer(@InOutRes));
  WriteLn('quiet ', Bump, ' ', Bump, ' ', First, ' ', Second);
  Thread := BeginThread(Probe, nil);
  WaitForThreadTerminate(Thread, 0);
  CloseThread(Thread);
  WriteLn(Seen, ' main ', First, ' ', Second);
  AddExitProc(AtExit);

finalization
  WriteLn('late gone ', Words);

end.
