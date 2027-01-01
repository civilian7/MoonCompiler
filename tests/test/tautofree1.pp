{ "var X: T := autofree ..." frees at the end of its block, as without the type }
{$mode unleashed}
program tautofree1;
uses SysUtils, Classes;

type
  TCnt = class
    class var Live: Integer;
    constructor Create; destructor Destroy; override;
  end;

constructor TCnt.Create; begin Inc(Live); end;
destructor TCnt.Destroy; begin Dec(Live); inherited; end;

procedure Check(Ok: Boolean; const What: string);
begin
  if not Ok then begin WriteLn('FAILED: ', What); Halt(1); end;
end;

procedure Run;
begin
  for var I := 1 to 3 do
  begin
    Check(TCnt.Live = 0, 'freed in the loop');
    var A: TCnt := autofree TCnt.Create;
    if I = 2 then Continue;
    Check(TCnt.Live = 1, 'alive in the loop');
  end;
  begin
    var B: TCnt := autofree TCnt.Create;
    var C := autofree TCnt.Create;
    Check(TCnt.Live = 2, 'alive in the block');
  end;
  Check(TCnt.Live = 0, 'freed after the block');
  var D: TCnt := autofree TCnt.Create;
  Check(TCnt.Live = 1, 'alive to the end');
end;

begin
  Run;
  Check(TCnt.Live = 0, 'freed after the routine');
end.
