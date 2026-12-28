program nested_open_string;
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}
{$mode delphi}

{ A nested routine that uses a "var ShortString", open array or array of const parameter of the routine around it:
  internal error 200409241 with optimization, because the hidden length parameter was kept in a register. }

procedure Append(var S: ShortString; const Tail: ShortString);

  procedure Add(Ch: AnsiChar);
  begin
    if Length(S) < High(S) then
    begin
      Inc(S[0]);
      S[Length(S)] := Ch;
    end;
  end;

var
  I: Integer;
begin
  for I := 1 to Length(Tail) do
    Add(Tail[I]);
end;

function Total(const Items: array of Integer): Integer;

  function From(I: Integer): Integer;
  begin
    if I > High(Items) then
      Result := 0
    else
      Result := Items[I] + From(I + 1);
  end;

begin
  Result := From(0);
end;

function Integers(const Items: array of const): Integer;

  function Matches(I: Integer): Boolean;
  begin
    Result := (I <= High(Items)) and (Items[I].VType = vtInteger);
  end;

var
  I: Integer;
begin
  Result := 0;
  for I := 0 to 9 do
    if Matches(I) then
      Inc(Result);
end;

type
  TProc = reference to procedure;

function Captured(const Items: TArray<Integer>; const S: ShortString): Integer;
var
  Sum: Integer;
  P: TProc;
begin
  Sum := 0;
  P := procedure

    procedure Add(I: Integer);
    begin
      Inc(Sum, Items[I] + Length(S));
    end;

    begin
      Add(0);
      Add(High(Items));
    end;
  P();
  Result := Sum;
end;

var
  Long: ShortString;
  Short: string[5];
begin
  Long := 'ab';
  Append(Long, 'cdefgh');
  Short := 'ab';
  Append(Short, 'c');
  if (Long <> 'abcdefgh') or (Short <> 'abc') then
    Halt(1);
  if (Total([1, 2, 3, 4]) <> 10) or (Total([]) <> 0) then
    Halt(2);
  if Integers([1, 'x', 2.5, 3]) <> 2 then
    Halt(3);
  if Captured([5, 6, 7], 'abc') <> 18 then
    Halt(4);
  WriteLn('NESTED_OPEN_STRING_OK');
end.
