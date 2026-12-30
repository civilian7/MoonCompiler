program host;

{ Functions imported "delayed" on x86_64-linux: built as one program and with
  DelayUnit in a package. }

uses
  cthreads, SysUtils, Classes, DelayUnit;

type
  TRace = function(Value: Integer): Integer; cdecl;

  TRacer = class(TThread)
  public
    Bad: Integer;
    procedure Execute; override;
  end;

function snprintf(Buffer: PAnsiChar; Size: NativeUInt; Format: PAnsiChar): Integer; cdecl; varargs;
  external 'libc.so.6' delayed;

function Race1(Value: Integer): Integer; cdecl; external 'sales' delayed;
function Race2(Value: Integer): Integer; cdecl; external 'sales' delayed;
function Race3(Value: Integer): Integer; cdecl; external 'sales' delayed;
function Race4(Value: Integer): Integer; cdecl; external 'sales' delayed;
function Race5(Value: Integer): Integer; cdecl; external 'sales' delayed;
function Race6(Value: Integer): Integer; cdecl; external 'sales' delayed;
function Race7(Value: Integer): Integer; cdecl; external 'sales' delayed;
function Race8(Value: Integer): Integer; cdecl; external 'sales' delayed;
function Race9(Value: Integer): Integer; cdecl; external 'sales' delayed;
function Race10(Value: Integer): Integer; cdecl; external 'sales' delayed;

const
  Races: array[0..9] of TRace = (Race1, Race2, Race3, Race4, Race5, Race6, Race7, Race8, Race9, Race10);
  Racers = 16;

var
  Arrived: array[0..9] of Integer;

{ every thread waits until all are at the same function, then calls it for the first time }
procedure TRacer.Execute;
var
  I: Integer;
begin
  for I := 0 to High(Races) do
  begin
    InterlockedIncrement(Arrived[I]);
    while InterlockedCompareExchange(Arrived[I], 0, -1) < Racers do
      ;
    if Races[I](I * 10) <> I * 10 + 1 then
      Inc(Bad);
  end;
end;

function Loaded(const Name: string): Boolean;
var
  Maps: TStringList;
begin
  Maps := TStringList.Create;
  try
    Maps.LoadFromFile('/proc/self/maps');
    Result := Pos(Name, Maps.Text) > 0;
  finally
    Maps.Free;
  end;
end;

type
  TIntFunction = function: Integer;

procedure Expect(const Title: string; Call: TIntFunction; const Library_, Symbol: string);
var
  Before, After: Int64;
  Turn, Returned: Integer;
begin
  Before := Length(Title) * 1000003;
  After := Before;
  for Turn := 1 to 2 do
    try
      try
        Returned := Call();
        WriteLn(Title, ': returned ', Returned);
      finally
        Inc(After);
      end;
    except
      on E: EExternalException do
        WriteLn(Title, ': ', Pos(Library_, E.Message) > 0, ' ', Pos(Symbol, E.Message) > 0);
    end;
  WriteLn(Title, ' after: ', After - Before);
end;

function CallNoLibrary: Integer;
begin
  Result := NoLibrary(1);
end;

function CallNoSymbol: Integer;
begin
  Result := NoSymbol;
end;

function CallByNumber: Integer;
begin
  Result := ByNumber;
end;

{ a caller with Microsoft's convention keeps RSI and RDI, which the helper's own code uses }
function MsCaller(A, B: Int64): Int64; ms_abi_default;
var
  I: Integer;
begin
  Result := 0;
  for I := 1 to 3 do
    Result := Result + A * I + B;
  try
    Result := Result + NoLibrary(Integer(A));
  except
    on E: EExternalException do
      Result := Result * 10 + A + B;
  end;
end;

var
  Buffer: array[0..99] of AnsiChar;
  Threads: array[1..Racers] of TRacer;
  I, Bad: Integer;
  Count: function: Integer; cdecl;
begin
  WriteLn('loaded before: ', Loaded('libsales.so'));
  WriteLn('sum ', SalesSum(1, 2, 3, 4, 5, 6, 7, 8, 1, 2, 3, 4, 5, 6, 7, 8, 9):0:3);
  WriteLn('sum ', SalesSum(1, 2, 3, 4, 5, 6, 7, 8, 1, 2, 3, 4, 5, 6, 7, 8, 9):0:3);
  WriteLn('loaded after: ', Loaded('libsales.so'));
  WriteLn('ms ', SalesMs(1, 2, 3, 4, 5, 0.25):0:2, ' ', SalesMs(5, 4, 3, 2, 1, 0.5):0:2);
  Count := SalesCount;
  WriteLn('count ', SalesCount, ' ', Count(), ' ', UnitCount, ' ', CountLater);
  I := snprintf(Buffer, SizeOf(Buffer), '%d %.2f %s %.1f', 7, Double(1.25), PAnsiChar('text'), Double(2.5));
  WriteLn('varargs ', I, ' ', string(AnsiString(Buffer)));
  Expect('library', CallNoLibrary, 'nosuch.dll', 'NoFunction');
  Expect('unit library', UnitNoLibrary, 'nosuch.dll', 'NoFunction');
  Expect('symbol', CallNoSymbol, 'sales', 'SalesMissing');
  Expect('number', CallByNumber, 'sales', '#5');
  WriteLn('ms caller ', MsCaller(3, 4));

  for I := 1 to Racers do
    Threads[I] := TRacer.Create(False);
  Bad := 0;
  for I := 1 to Racers do
  begin
    Threads[I].WaitFor;
    Inc(Bad, Threads[I].Bad);
    Threads[I].Free;
  end;
  WriteLn('threads ', Bad);
  WriteLn('delayed ok');
end.
