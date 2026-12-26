program soft_keyword_name;
{ match, lock, trylock, defer and autofree are names where Delphi reads a
  name, and still keywords. Match, Lock and Trylock below are visible in
  the whole program, so the keyword forms are read next to them. }
{$mode unleashed}
{$APPTYPE CONSOLE}
{$modeswitch classicprocvars}

uses
  SysUtils;

type
  TWords = class
  private
    FTotal: Integer;
  public
    Defer: Integer;
    function Match(Arg1: Integer; Lock: Integer = 0): Integer;
    procedure TryLock(Match: Integer);
    procedure Autofree;
    procedure Run;
    property Total: Integer read FTotal write FTotal;
  end;

  TNames<T> = class
    function Match(A: T): Integer;
    procedure Run(K: T);
  end;

  TKeys<T> = class
    procedure Run(K: T);
  end;

  TNote = class
    destructor Destroy; override;
  end;

var
  Section: TRTLCriticalSection;
  Guard: Integer;

function Match(N: Integer): Integer;
begin
  Write('M');
  Result := N;
end;

procedure Lock(N: Integer);
begin
  Write('L', N);
end;

function Trylock(N: Integer): Boolean;
begin
  Write('T', N);
  Result := N > 1;
end;

destructor TNote.Destroy;
begin
  Write('~');
  inherited Destroy;
end;

function TWords.Match(Arg1, Lock: Integer): Integer;
begin
  Total := Total + Arg1 + Lock;
  Result := Arg1;
end;

procedure TWords.TryLock(Match: Integer);
begin
  if Match > 1 then
    Defer := Match * 2
  else
    Defer := -Match;
end;

procedure TWords.Autofree;
begin
  Write('A');
end;

procedure TWords.Run;
begin
  Match(1);
  Match(2, 3);
  Total := Match(4) + Match(5) - Match(6);
  if Match(7) = 7 then
    TryLock(8)
  else
    TryLock(1);
  Autofree;
  Defer := Defer + 1;
  case Match(2) of
    2: Write(' two');
  end;
  while Match(0) > 0 do
    Break;
  { the subject of the keyword is a call of the name }
  match Match(3) of
    3: Write(' three');
  end;
  match (Match(3)) of
    3: Write(' three');
  end;
  WriteLn(' ', Total, ' ', Defer, Match(9):3);
end;

function TNames<T>.Match(A: T): Integer;
begin
  Write('N');
  Result := SizeOf(A);
end;

procedure TNames<T>.Run(K: T);
var
  Value: Integer;
begin
  Match(K);
  &Match (K);
  case Match(K) of
    4: Write(' four');
    8: Write(' eight');
  end;
  match (Match(K)) of
    4: Write(' 4');
    8: Write(' 8');
  end;
  Value := match (Match(K)) of 4: 40; 8: 80; else 0;
  WriteLn(' ', Value, Match(K):3);
end;

procedure TKeys<T>.Run(K: T);
begin
  defer WriteLn(' deferred');
  match (SizeOf(K) > 4):
    Write(' big');
  else
    Write(' small');
  end;
  lock(Section) do
    Write(' locked');
  trylock(Section) do
    Write(' tried')
  else
    Write(' busy');
end;

procedure Keywords;
var
  A, X: Integer;
begin
  A := 3;
  match (A) of
    1: Write('one');
    3: Write('three');
  end;
  match (A + 1) * 2 of
    8: Write(' eight');
  end;
  match (A > 5): Write(' >5'); (A > 2): Write(' >2'); end;
  match all A of
    3: Write(' 3');
    1..5: Write(' 1..5');
  end;
  X := match (A) of 1: 5; 3: 6; else 7;
  Write(' ', X, match -A of -3: 1; else 2);
  case (match (A) of 3: 5; else 7) of
    5: Write(' five');
  end;
  lock(Guard) do
    Inc(Guard);
  trylock(Section) wait 5 do
    WriteLn(' ', Guard)
  else
    WriteLn(' busy');
end;

procedure Names;
begin
  Match(1);
  Lock(2);
  if Trylock(3) then
    Lock(4)
  else
    Trylock(1);
  if Match(5) = 5 then
    Match(-6);
  case Match(1) + 1 of
    2: Write(' two');
  end;
  begin
    var Match := 7;
    var Autofree: Integer := Match - 1;
    Autofree := Autofree + Match;
    Match := Match * 2;
    Write(' ', Match, ' ', Autofree);
    for Match in [1, 2] do
      Write(' ', Match);
  end;
  WriteLn;
end;

procedure Lifetime;
begin
  defer WriteLn(' end');
  var Note := autofree TNote.Create;
  var Defer := 5;
  Defer := Defer + 1;
  Write(Defer, Note <> nil);
end;

begin
  InitCriticalSection(Section);
  var Words := TWords.Create;
  Words.Run;
  with Words do
  begin
    Match(1);
    Defer := Match(3);
    WriteLn(Total, ' ', Defer);
  end;
  Words.Free;
  var Small := TNames<Integer>.Create;
  Small.Run(1);
  Small.Free;
  var Text := TNames<string>.Create;
  Text.Run('a');
  Text.Free;
  var Keys := TKeys<Int64>.Create;
  Keys.Run(1);
  Keys.Free;
  Keywords;
  Names;
  Lifetime;
end.
