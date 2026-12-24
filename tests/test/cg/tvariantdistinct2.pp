program tvariantdistinct2;

{ a Variant goes into a distinct string type (TCaption = type string) as into the string it is made of, and back;
  a user's own operator goes first }

{$ifdef FPC}{$mode delphi}{$endif}

uses
  Variants;

type
  TCap = type string;
  TSecondCap = type TCap;
  TAnsiCap = type AnsiString;
  TWideCap = type WideString;
  TShortCap = type ShortString;
  TOwn = record
    Value: Integer;
    class operator Implicit(const AValue: TOwn): TCap;
  end;
  TBox = class
  private
    FCaption: TCap;
    procedure SetCaption(const AValue: TCap);
  public
    property Caption: TCap read FCaption write SetCaption;
  end;

var
  OwnCalls: Integer;

class operator TOwn.Implicit(const AValue: TOwn): TCap;
begin
  Inc(OwnCalls);
  Result := 'own';
end;

procedure TBox.SetCaption(const AValue: TCap);
begin
  FCaption := AValue + '!';
end;

procedure Check(ACondition: Boolean; ACode: Integer);
begin
  if not ACondition then
  begin
    Writeln('failed ', ACode);
    Halt(ACode);
  end;
end;

function Taken(const AValue: TCap): Integer;
begin
  Result := Length(AValue);
end;

function Picked(const AValue: TCap): Integer; overload;
begin
  Result := 1;
end;

function Picked(AValue: Integer): Integer; overload;
begin
  Result := 2;
end;

{ the string itself goes before a distinct type of it, in either order }
function First(const AValue: string): Integer; overload;
begin
  Result := 1;
end;

function First(const AValue: TCap): Integer; overload;
begin
  Result := 2;
end;

function Later(const AValue: TCap): Integer; overload;
begin
  Result := 2;
end;

function Later(const AValue: string): Integer; overload;
begin
  Result := 1;
end;

function Pair(const AValue: TCap; ACount: Integer): Integer; overload;
begin
  Result := 2;
end;

function Pair(const AValue: string; ACount: Integer): Integer; overload;
begin
  Result := 1;
end;

function Given(const AValue: OleVariant): TCap;
begin
  Result := AValue;
end;

var
  Ole: OleVariant;
  Plain: Variant;
  Cap: TCap;
  Second: TSecondCap;
  Ansi: TAnsiCap;
  Wide: TWideCap;
  Short: TShortCap;
  Own: TOwn;
  Box: TBox;
begin
  Ole := 'abc';
  Plain := 12;
  Cap := Ole;
  Check(Cap = 'abc', 1);
  Cap := Plain;
  Check(Cap = '12', 2);
  Second := Ole;
  Check(Second = 'abc', 3);
  Ansi := Ole;
  Check(Ansi = 'abc', 4);
  Wide := Ole;
  Check(Wide = 'abc', 5);
  Short := Ole;
  Check(Short = 'abc', 6);
  Check(Taken(Ole) = 3, 7);
  Check(Taken(Plain) = 2, 8);
  Check(Given(Plain) = '12', 9);
  Cap := TCap(Ole);
  Check(Cap = 'abc', 10);
  Plain := Cap;
  Check(VarType(Plain) = varUString, 11);
  Check(string(Plain) = 'abc', 12);
  Ole := Second;
  Check(string(Ole) = 'abc', 13);
  Cap := Own;
  Check((Cap = 'own') and (OwnCalls = 1), 14);
  Box := TBox.Create;
  Box.Caption := Plain;
  Check(Box.Caption = 'abc!', 15);
  Box.Free;
  Check(Picked(Cap) = 1, 16);
  Check((First(Plain) = 1) and (Later(Plain) = 1) and (Pair(Plain, 5) = 1), 17);
  Check((First(Cap) = 2) and (Later(Cap) = 2) and (Pair(Cap, 5) = 2), 18);
  Writeln('ok');
end.
