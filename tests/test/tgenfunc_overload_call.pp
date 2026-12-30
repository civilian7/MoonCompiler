{ A generic method calls another overload of its own name (was: internal error 200612311) }
program tgenfunc_overload_call;
{$mode unleashed}
type
  TProcOf<C> = reference to procedure(AValue: C);
  TBox<T: class> = record
    function Add<C: class>(const AName: string): Integer; overload;
    function Add<C: class>(const AProc: TProcOf<C>): Integer; overload;
    function Add<C: class>(const AName: string; const AProc: TProcOf<C>): Integer; overload;
  end;

function TBox<T>.Add<C>(const AName: string): Integer;
begin
  Result := 1;
end;

function TBox<T>.Add<C>(const AProc: TProcOf<C>): Integer;
begin
  Result := Add<C>('', AProc);
end;

function TBox<T>.Add<C>(const AName: string; const AProc: TProcOf<C>): Integer;
begin
  AProc(nil);
  Result := 2;
end;

var
  Called: Integer;
begin
  var Box: TBox<TObject>;
  if Box.Add<TObject>(procedure(AValue: TObject) begin Inc(Called); end) <> 2 then
    Halt(1);
  if Called <> 1 then
    Halt(2);
end.
