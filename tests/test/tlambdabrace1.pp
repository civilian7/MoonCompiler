program tlambdabrace1;

{ X => { ... }: the body of a lambda in braces, between comments, directives and interpolated strings }

{$mode unleashed}

uses
  SysUtils;

type
  TRun = reference to procedure;

var
  Total: Integer;

procedure Check(Ok: Boolean; Nr: Integer);
begin
  if not Ok then
  begin
    WriteLn('failed ', Nr);
    Halt(1);
  end;
end;

procedure Run(P: TRun);
begin
  P();
end;

function Apply(X: Integer; F: TFunc<Integer, Integer>): Integer;
begin
  Result := F(X);
end;

function Say(X: Integer; F: TFunc<Integer, string>): string;
begin
  Result := F(X);
end;

type
  TBox<T> = class
    class function Pass(const X: T; F: TFunc<T, T>): T;
  end;

class function TBox<T>.Pass(const X: T; F: TFunc<T, T>): T;
begin
  var G: TFunc<T, T> := Y => { Result := F(Y); { both } };
  Result := G(X);
end;

{$IFDEF NEVER}
procedure Skipped;
begin
  Run(() => { Inc(Total); {$IFDEF ALSO} Foo; {$ENDIF} });
  Run(() =>   { Total := 1;
{$ELSE}
procedure Kept;
begin
  Inc(Total);
end;
{$ENDIF}

procedure Test;
begin
  Run(() => { Inc(Total); });
  Check(Total = 1, 1);
  Run(() => {});
  Run(() => { { only a comment } });
  Run(() => {
      // a brace in a line comment: }
      Inc(Total); { one } Inc(Total); (* } *)
      Kept;
      {$IFDEF NEVER}
      Total := 100;
      {$ELSE}
      Inc(Total, 10);
      {$ENDIF}
    });
  Check(Total = 14, 2);
  Check(Apply(3, X => { Result := X * 2; }) = 6, 3);
  Check(Apply(3, X => { if X > 2 then Exit(1); Result := 2 }) = 1, 4);
  { nested, with the other forms inside }
  Check(Apply(3, X => {
    Result := Apply(X, Y => { Result := Y + 1; }) + Apply(X, Z => Z * 10);
    for var I := 1 to 2 do
    begin
      Result += I;
    end;
    case X of
      3: Result += 100;
    end;
  }) = 137, 5);
  Check(Apply(3, X => begin Result := Apply(X, Y => { Exit(Y); }); end) = 3, 6);
  { strings with braces }
  Check(Say(7, X => { Result := $'{X} {X:3} {{{X + 1}}}'; }) = '7   7 {8}', 7);
  Check($'a{Say(7, X => { Result := $'<{X}>'; })}b' = 'a<7>b', 8);
  Check(Say(1, X => { Result := '}' + X.ToString + '{'; }) = '}1{', 9);
  { a comment: on the next line, behind another comment or a directive }
  Check(Apply(2, X =>
    { Result := X; }
    X) = 2, 10);
  Check(Apply(2, X => (* one *) { two } X + 1) = 3, 11);
  Check(Apply(2, X => // one
    { two } X + 2) = 4, 17);
  Check(Apply(2, X => {$IFDEF NEVER} 1 {$ELSE} { two } X + 3 {$ENDIF}) = 5, 16);
  Check(Apply(2, X => (* here *) X) = 2, 12);
  { assigned; the two forms of a comment around the name }
  var F: TFunc<Integer, Integer, Integer> := (A { one }, B) => {
    Result := A - B;
  };
  Check(F(5, 3) = 2, 13);
  Check((Total > 0 ? Apply(1, X => { Result := X; }) : 0) = 1, 14);
  Check(TBox<string>.Pass('a', X => { Result := X + 'b'; }) = 'ab', 15);
end;

begin
  Test;
end.
