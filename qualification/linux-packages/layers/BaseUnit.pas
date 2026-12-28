unit BaseUnit;

interface

uses
  SysUtils, Generics.Collections;

resourcestring
  SGreeting = 'hello';

type
  IGreet = interface
    ['{5C3A2B7E-0D44-4E3E-9B57-6C0C2F1E9A11}']
    function Greet(const AName: string): string;
  end;

  EBase = class(Exception);

  TAnimal = class
  private
    FLegs: TArray<Integer>;
  public
    constructor Create; virtual;
    function Sound: string; virtual;
    function Describe: string;
    procedure Fail(const AWhere: string);
    property Legs: TArray<Integer> read FLegs;
  end;

  TAnimalClass = class of TAnimal;

  TBox<T> = class
  private
    FItems: TList<T>;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(const AValue: T);
    function Count: Integer;
    function Last: T;
  end;

var
  Created: Integer;

threadvar
  PerThread: Integer;

{ runs AProc: what it raises passes through a finally and an except of this unit }
function Guarded(const AProc: TProc): string;
function Numbers(ACount: Integer): TArray<Integer>;
function Total(const AValues: TArray<Integer>): Integer;
function Greeting: string;

implementation

uses
  Trace;

constructor TAnimal.Create;
begin
  inherited Create;
  SetLength(FLegs, 4);
  Inc(Created);
end;

function TAnimal.Sound: string;
begin
  Result := '...';
end;

function TAnimal.Describe: string;
begin
  Result := ClassName + ' says ' + Sound;
end;

procedure TAnimal.Fail(const AWhere: string);
begin
  raise EBase.CreateFmt('%s failed in %s', [ClassName, AWhere]);
end;

constructor TBox<T>.Create;
begin
  inherited Create;
  FItems := TList<T>.Create;
end;

destructor TBox<T>.Destroy;
begin
  FItems.Free;
  inherited;
end;

procedure TBox<T>.Add(const AValue: T);
begin
  FItems.Add(AValue);
end;

function TBox<T>.Count: Integer;
begin
  Result := FItems.Count;
end;

function TBox<T>.Last: T;
begin
  Result := FItems[FItems.Count - 1];
end;

function Guarded(const AProc: TProc): string;
var
  Cleaned: Boolean;
begin
  Result := 'nothing raised';
  Cleaned := False;
  try
    try
      AProc();
    finally
      Cleaned := True;
    end;
  except
    on E: EBase do
      Result := 'EBase ' + E.Message;
    on E: EConvertError do
      Result := 'EConvertError';
    on E: Exception do
      Result := 'other ' + E.ClassName + ' ' + E.Message;
  end;
  if not Cleaned then
    Result := Result + ' (finally did not run)';
end;

function Numbers(ACount: Integer): TArray<Integer>;
var
  I: Integer;
begin
  SetLength(Result, ACount);
  for I := 0 to ACount - 1 do
    Result[I] := I + 1;
end;

function Total(const AValues: TArray<Integer>): Integer;
var
  Value: Integer;
begin
  Result := 0;
  for Value in AValues do
    Inc(Result, Value);
end;

function Greeting: string;
begin
  Result := SGreeting;
end;

initialization
  Note('base');
finalization
  WriteLn('final base');
end.
