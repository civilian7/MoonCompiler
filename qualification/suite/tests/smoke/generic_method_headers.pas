program generic_method_headers;
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}
{$mode delphi}

{ Headers of generic methods whose parameters are specializations: as the element of an open array, and nested. }

type
  TArr<T> = array of T;
  TBox<T> = class Value: T; end;
  TOuter<T> = class end;

  { a parameter that is a generic of a generic, called from another generic method }
  TNestedCall = class
    class function DoWork<T>(Selector: TOuter<TBox<T>>; const Value: T): Integer; static;
    class function Work<T>(const Value: T): Integer; static;
  end;

  TUtil = class
    class function Join<T>(const A, B: TArr<T>): Integer; overload; static;
    class function Join<T>(const Arrays: array of TArr<T>): Integer; overload; static;
    class function Join<T>(const Boxes: array of TBox<T>): Integer; overload; static;
    class function Join<T>(const Items: array of T; Last: T): Integer; overload; static;
    class function One<T>(const Boxes: array of TBox<T>): Integer; static;
  end;
class function TUtil.Join<T>(const A, B: TArr<T>): Integer;
begin
  Result := 100 + Length(A) + Length(B);
end;
class function TUtil.Join<T>(const Arrays: array of TArr<T>): Integer;
var
  Item: TArr<T>;
begin
  Result := 200;
  for Item in Arrays do
    Inc(Result, Length(Item));
end;
class function TUtil.Join<T>(const Boxes: array of TBox<T>): Integer;
begin
  Result := 300 + Length(Boxes);
end;
class function TUtil.Join<T>(const Items: array of T; Last: T): Integer;
begin
  Result := 400 + Length(Items);
end;
class function TUtil.One<T>(const Boxes: array of TBox<T>): Integer;
begin
  Result := 500 + Length(Boxes);
end;
class function TNestedCall.DoWork<T>(Selector: TOuter<TBox<T>>; const Value: T): Integer;
begin
  Result := SizeOf(Value);
  if Selector <> nil then
    Inc(Result, 100);
end;

class function TNestedCall.Work<T>(const Value: T): Integer;
var
  Selector: TOuter<TBox<T>>;
begin
  Selector := TOuter<TBox<T>>.Create;
  Result := DoWork<T>(Selector, Value) + DoWork<TObject>(nil, nil);
  Selector.Free;
end;

procedure Check(Value, Wanted, Code: Integer);
begin
  if Value <> Wanted then
    Halt(Code);
end;

var
  A, B: TArr<Integer>;
  Box: TBox<Integer>;
begin
  SetLength(A, 2);
  SetLength(B, 3);
  Box := TBox<Integer>.Create;
  Check(TUtil.Join<Integer>(A, B), 105, 1);
  Check(TUtil.Join<Integer>([A, B, A]), 207, 2);
  Check(TUtil.Join<Integer>([Box, Box]), 302, 3);
  Check(TUtil.Join<Integer>([1, 2, 3], 4), 403, 4);
  Check(TUtil.One<Integer>([Box]), 501, 5);
  Check(TNestedCall.Work<Word>(1), 102 + SizeOf(TObject), 6);
  Box.Free;
  Writeln('GENERIC_METHOD_HEADERS_OK');
end.
