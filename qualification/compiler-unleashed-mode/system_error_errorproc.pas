program system_error_errorproc;

{ Delphi: System.Error goes through ErrorProc, which SysUtils points at the code that raises the
  matching exception. The RTL called RunError, which halts ("Runtime error 201") without asking
  ErrorProc. }
{$mode unleashed}

uses
  SysUtils;

begin
  try
    Error(reRangeError);
  except
    on E: Exception do
      WriteLn(E.ClassName);
  end;
end.
