{ %FAIL }
program tlambdabrace2;

{ a body in braces ends with a brace }

{$mode unleashed}

uses
  SysUtils;

var
  P: TProc;
begin
  P := () => { WriteLn; end;
end.
