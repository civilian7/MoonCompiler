program host22;

{$mode delphi}
{$apptype console}

{ A package loaded while the program runs: the threadvars of its units get places (the program's table names
  only the units the program uses - they had none, each was the program's first threadvar), also in a thread that
  was running before; and its exit procedures run when it is unloaded, not at the program's end into an image that
  is gone. Twice: what the first round was given is not reused, the second has its own. }

uses
  Windows, SysUtils, Classes, SyncObjs;

type
  TEarly = class(TThread)
  protected
    procedure Execute; override;
  public
    Go, Done: TEvent;
    Package: HMODULE;
  end;

{ a thread whose block was made before the package came: the package's threadvars are in it too }
procedure TEarly.Execute;
type
  TBump = function: Integer;
var
  Bump: TBump;
begin
  while True do
  begin
    Go.WaitFor(INFINITE);
    Go.ResetEvent;
    if Package = 0 then
      Break;
    { LateQuiet's Bump, by the name the package exports it under }
    Bump := TBump(GetProcAddress(Package, 'LATEQUIET_$$_BUMP$$LONGINT'));
    if Assigned(Bump) then
      WriteLn('early thread ', Bump(), ' ', Bump())
    else
      WriteLn('early thread: Bump not found');
    Done.SetEvent;
  end;
end;

var
  Package: HMODULE;
  Early: TEarly;
  Round: Integer;
begin
  Early := TEarly.Create(True);
  Early.Go := TEvent.Create(nil, True, False, '');
  Early.Done := TEvent.Create(nil, True, False, '');
  Early.Start;
  for Round := 1 to 2 do
  begin
    Package := LoadPackage('LatePkg.fpl');
    Early.Package := Package;
    Early.Done.ResetEvent;
    Early.Go.SetEvent;
    Early.Done.WaitFor(INFINITE);
    UnloadPackage(Package);
    WriteLn('unloaded');
  end;
  Early.Package := 0;
  Early.Go.SetEvent;
  Early.WaitFor;
  Early.Free;
  WriteLn('host22 ok');
end.
