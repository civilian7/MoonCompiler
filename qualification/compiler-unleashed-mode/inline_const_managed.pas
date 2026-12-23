program inline_const_managed;

{ An inline constant of a managed type whose value is known only at run time:
  its implicit initialization and finalization are no assignments to it (4032). }
{$mode unleashed}

type
  TGuard = class(TInterfacedObject)
    destructor Destroy; override;
  end;

var
  Freed: Integer;

destructor TGuard.Destroy;
begin
  Inc(Freed);
  inherited;
end;

function Twice(const Text: string): string;
begin
  Result := Text + Text;
end;

procedure Work(Count: Integer);
begin
  const Names: TArray<string> = ['a', Twice('b')];
  const Numbers: array of Integer = [Count, Count + 1];
  const Nothing: TArray<Integer> = [];
  const Joined: string = Twice(Names[1]);
  const Inferred = Twice('c');
  const Guard: IInterface = TGuard.Create;
  for var I := 1 to 2 do
  begin
    const Inner: string = Twice(Names[0]);
    Write(Inner, ' ');
  end;
  {$ifdef ASSIGN}
  Names := nil;
  {$endif}
  WriteLn(Length(Names), ' ', Numbers[1], ' ', Length(Nothing), ' ', Joined, ' ', Inferred, ' ', Guard <> nil);
end;

begin
  Work(4);
  Work(6);
  const Outside: string = Twice('d');
  WriteLn(Outside, ' ', Freed);
end.
