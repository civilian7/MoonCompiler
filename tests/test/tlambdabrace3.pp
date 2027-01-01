{ %FAIL }
program tlambdabrace3;

{ begin inside of the braces ends with end }

{$mode unleashed}

uses
  SysUtils;

var
  P: TProc;
begin
  P := () => { begin WriteLn; } end;
end.
