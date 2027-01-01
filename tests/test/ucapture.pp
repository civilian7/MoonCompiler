{$mode unleashed}
unit ucapture;
{ Collects what a test program writes and compares it with the expected text. }

interface

procedure StartCapture;
{ Halts with 1 and shows both texts if Expected is not what was written. }
procedure CheckCapture(const Expected: string);

implementation

uses
  SysUtils;

var
  FileName: string;

procedure StartCapture;
begin
  FileName := ChangeFileExt(ParamStr(0), '.captured');
  Assign(Output, FileName);
  Rewrite(Output);
end;

procedure CheckCapture(const Expected: string);
begin
  Close(Output);
  var Got := '';
  var F: TextFile;
  AssignFile(F, FileName);
  Reset(F);
  while not Eof(F) do
  begin
    var Line: string;
    ReadLn(F, Line);
    Got := Got + Line + #10;
  end;
  CloseFile(F);
  DeleteFile(FileName);
  Assign(Output, '');
  Rewrite(Output);
  if Got = Expected.Replace(#13, '') then
    Exit;
  WriteLn('expected:', #10, Expected, #10, 'got:', #10, Got);
  Halt(1);
end;

end.
