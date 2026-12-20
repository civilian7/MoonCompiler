program tunleashedkeywordmember1;

{$mode unleashed}

{ A keyword of the unleashed mode (match, lock, autofree) is an ordinary name
  in Delphi code: after a point it names the member, as Delphi mode does for
  every reserved word (TParallel.For).  TRegEx.Match('a', 'a') stopped with
  "identifier expected but MATCH found".  The declaration in this mode still
  needs the escape (&Match); a unit in another mode declares it plainly. }

type
  TMatchResult = record
    Success: Boolean;
  end;

  TRx = record
    class function &Match(const S: string): TMatchResult; static;
    class function &Lock: Integer; static;
  end;

class function TRx.Match(const S: string): TMatchResult;
begin
  Result.Success := S = 'a';
end;

class function TRx.Lock: Integer;
begin
  Result := 7;
end;

var
  M: TMatchResult;
begin
  M := TRx.Match('a');
  if not M.Success then
    Halt(1);
  if TRx.Lock <> 7 then
    Halt(2);
  if not TRx.Match('a').Success then
    Halt(3);
  Writeln('ok');
end.
