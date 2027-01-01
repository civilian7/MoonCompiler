{ %FAIL }
program tlambda9;

{ only some of the parameters are left out }

{$mode unleashed}

uses
  SysUtils;

var
  F: TFunc<Integer, Integer, Integer>;
begin
  F := (A) => A;
end.
