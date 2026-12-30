program bare;

{ Without SysUtils there is no exception: the call ends the program. }

function NoFunction: Integer; cdecl; external 'nosuch' delayed;

begin
  WriteLn('before');
  WriteLn(NoFunction);
end.
