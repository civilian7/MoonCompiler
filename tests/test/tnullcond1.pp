{$mode unleashed}
{$modeswitch classicprocvars}
{ `?.`, `?[`, `??` and `??=`: what is evaluated, how often, and the value }
program tnullcond1;

uses
  SysUtils, Classes;

type
  ENone = class(Exception);
  TNotify = procedure(Sender: TObject) of object;
  TRef = reference to function(X: Integer): Integer;

  TCity = class
    Name: string;
    Size: Integer;
    destructor Destroy; override;
  end;

  TCustomer = class
  private
    FCity: TCity;
    FNote: string;
    function GetItem(I: Integer): string;
    procedure SetNote(const AValue: string);
  public
    Next: TCustomer;
    Count: Integer;
    Values: array of Integer;
    OnChange: TNotify;
    function Home: TCity;
    procedure Touch;
    procedure Fire(Sender: TObject);
    function Add(A, B: Integer): Integer;
    property City: TCity read FCity write FCity;
    property Note: string read FNote write SetNote;
    property Items[I: Integer]: string read GetItem; default;
  end;

  IName = interface
    ['{7B0D1F5C-5B1B-4B0E-9E0C-3B8D8C7C1A11}']
    function Text: string;
  end;
  TName = class(TInterfacedObject, IName)
    function Text: string;
    destructor Destroy; override;
  end;

  TCache<T: class> = class
    Value: T;
    function Get(ADefault: T): T;
  end;

var
  Calls, Freed: Integer;

procedure Check(ACode: Integer; AOk: Boolean);
begin
  if not AOk then
  begin
    WriteLn('failed ', ACode);
    Halt(ACode);
  end;
end;

destructor TCity.Destroy;
begin
  Inc(Freed);
  inherited;
end;

function TCustomer.GetItem(I: Integer): string;
begin
  Result := 'item' + IntToStr(I);
end;

procedure TCustomer.SetNote(const AValue: string);
begin
  FNote := '<' + AValue + '>';
end;

function TCustomer.Home: TCity;
begin
  Inc(Calls);
  Result := FCity;
end;

procedure TCustomer.Touch;
begin
  Inc(Count);
end;

procedure TCustomer.Fire(Sender: TObject);
begin
  Inc(Count, 10);
end;

function TCustomer.Add(A, B: Integer): Integer;
begin
  Result := A + B;
end;

function TName.Text: string;
begin
  Result := 'name';
end;

destructor TName.Destroy;
begin
  Inc(Freed);
  inherited;
end;

function TCache<T>.Get(ADefault: T): T;
begin
  Value ??= ADefault;
  Result := Value ?? ADefault;
end;

function Give(AValue: TCustomer): TCustomer;
begin
  Inc(Calls);
  Result := AValue;
end;

function GiveText(const S: string): string;
begin
  Inc(Calls);
  Result := S;
end;

procedure Values;
var
  C, N: TCustomer;
begin
  N := nil;
  C := TCustomer.Create;
  C.City := TCity.Create;
  C.City.Name := 'Seoul';
  C.City.Size := 9;
  Check(1, C?.City?.Name = 'Seoul');
  Check(2, N?.City?.Name = '');
  Check(3, N?.City = nil);
  Check(4, C?.City?.Size = 9);
  Check(5, N?.City?.Size = 0);
  Check(6, (C.Next?.City?.Name ?? 'none') = 'none');
  Check(7, C.Next?.City?.Name ?? 'none' = 'none');
  Check(8, C?.City?.Name ?? 'none' = 'Seoul');
  C.Next := TCustomer.Create;
  { the second link of the chain is the nil one }
  Check(9, C?.Next?.City?.Name ?? 'none' = 'none');
  Check(10, C?.Next?.City?.Size ?? -1 = -1);
  Check(11, C?.Next?.Count ?? -1 = 0);
  Check(12, N?.Add(1, 2) ?? 7 = 7);
  Check(13, C?.Add(1, 2) ?? 7 = 3);
  Check(14, N?.Count ?? 2 + 3 = 5);
  Check(15, C?[3] = 'item3');
  Check(16, N?[3] ?? 'no' = 'no');
  Check(17, C?.Values?[0] ?? 5 = 5);
  C.Values := [4];
  Check(18, C?.Values?[0] ?? 5 = 4);
  Calls := 0;
  Check(19, Give(C)?.Home?.Name = 'Seoul');
  Check(20, Calls = 2);
  Calls := 0;
  Check(21, Give(nil)?.Home?.Name = '');
  Check(22, Calls = 1);
  { the right side only when it is needed }
  Calls := 0;
  Check(23, C?.City?.Name ?? GiveText('x') = 'Seoul');
  Check(24, Calls = 0);
  Check(25, N?.City?.Name ?? GiveText('x') = 'x');
  Check(26, Calls = 1);
  Check(27, (N ?? C) = C);
  Check(28, (N ?? N ?? C) = C);
  Check(29, (N ?? C.Next ?? C) = C.Next);
  var Same := if N?.Count ?? 1 > 0 then 'a' else 'b';
  Check(30, Same = 'a');
  Check(31, $'{N?.City?.Name ?? 'nobody'}' = 'nobody');
  C.Next.Free;
  C.City.Free;
  C.Free;
end;

procedure Statements;
var
  C, N: TCustomer;
  E: TNotify;
  P: PInteger;
  Number: Integer;
  F: TRef;
begin
  N := nil;
  C := TCustomer.Create;
  N?.Touch;
  C?.Touch;
  Check(40, C.Count = 1);
  N?.Count := 5;
  C?.Count := 5;
  Check(41, C.Count = 5);
  N?.Note := GiveText('a');
  C?.Note := 'b';
  Check(42, C.Note = '<b>');
  C.OnChange?.(C);
  Check(43, C.Count = 5);
  C?.OnChange := C.Fire;
  C.OnChange?.(C);
  C?.OnChange?.Invoke(C);
  N?.OnChange?.(C);
  Check(44, C.Count = 25);
  E := nil;
  E?.(nil);
  E ??= C.Fire;
  E?.(nil);
  Check(45, C.Count = 35);
  E := C.OnChange ?? E;
  P := nil;
  Number := 3;
  Check(46, (P ?? @Number)^ = 3);
  P ??= @Number;
  Check(47, P^ = 3);
  F := nil;
  Check(48, F?.(2) ?? 9 = 9);
  F := function(X: Integer): Integer begin Result := X * 2 end;
  Check(49, F?.(2) ?? 9 = 4);
  C.City ??= TCity.Create;
  var City := C.City;
  C.City ??= TCity.Create;
  Check(50, C.City = City);
  Freed := 0;
  C.City?.Free;
  Check(51, Freed = 1);
  C.City := nil;
  N ??= C;
  Check(52, N = C);
  N := nil;
  try
    N := N ?? raise ENone.Create('none');
    Halt(53);
  except
    on ENone do ;
  end;
  try
    Check(54, (N?.Count ?? raise ENone.Create('none')) = 1);
    Halt(54);
  except
    on ENone do ;
  end;
  N?.Free;
  C?.Free;
end;

procedure Interfaces;
var
  A, B: IName;
  Cache: TCache<TCity>;
  City: TCity;
begin
  Check(60, A?.Text ?? '-' = '-');
  B := TName.Create;
  Check(61, A?.Text ?? B?.Text ?? '-' = 'name');
  A ??= B;
  Check(62, (A ?? B).Text = 'name');
  for var I := 1 to 3 do
    if (TName.Create as IName)?.Text ?? '' = '' then
      Halt(64);
  Cache := TCache<TCity>.Create;
  City := TCity.Create;
  Check(65, Cache.Get(City) = City);
  Check(66, Cache.Get(nil) = City);
  City.Free;
  Cache.Free;
end;

begin
  Values;
  Statements;
  Freed := 0;
  Interfaces;
  Check(67, Freed = 5);
end.
