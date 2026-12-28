program generic_constructor_value;
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}
{$mode delphi}

{ The constraint "constructor" alone takes a type that has no constructors, as dcc64 37.0 does:
  T.Create is the default value then. A record or an interface is refused by both. }

type
  TKind = (First, Second);
  TKinds = set of TKind;
  TItem = class
    Value: Integer;
    constructor Create;
  end;
  TMaker<T: constructor> = class
    class function Make: T; static;
  end;
  TUtil = class
    class function Renew<T: constructor>(const Old: T): T; static;
  end;

constructor TItem.Create;
begin
  Value := 7;
end;

class function TMaker<T>.Make: T;
begin
  Result := T.Create;
end;

class function TUtil.Renew<T>(const Old: T): T;
begin
  Result := Old;
  Result := T.Create();
end;

{$IFDEF REJECTED}
type
  TPlain = record A: Integer; end;
var
  Plain: TPlain;
{$ENDIF}
var
  Item: TItem;
begin
{$IFDEF REJECTED}
  Plain := TMaker<TPlain>.Make;
{$ENDIF}
  Item := TMaker<TItem>.Make;
  if Item.Value <> 7 then Halt(1);
  if TMaker<TObject>.Make.ClassName <> 'TObject' then Halt(2);
  if (TMaker<Integer>.Make <> 0) or (TUtil.Renew<Integer>(5) <> 0) then Halt(3);
  if (TUtil.Renew<string>('abc') <> '') or (TUtil.Renew<Double>(1.5) <> 0) then Halt(4);
  if (TUtil.Renew<TArray<Byte>>([1, 2]) <> nil) or (TUtil.Renew<Pointer>(Item) <> nil) then Halt(5);
  if (TUtil.Renew<TKind>(Second) <> First) or (TUtil.Renew<TKinds>([Second]) <> []) then Halt(6);
  WriteLn('GENERIC_CONSTRUCTOR_VALUE_OK');
end.
