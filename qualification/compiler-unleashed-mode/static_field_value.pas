program static_field_value;
{$ifdef FPC}{$mode unleashed}{$endif}
{$APPTYPE CONSOLE}

{ A class var is not stored in the record: the class vars here have the type of
  their own record or a type with a string, the values are copied, returned and
  finalized as if there were none. }

uses
  SysUtils;

type
  TItem = class(TInterfacedObject)
    destructor Destroy; override;
  end;

  TSpan = record
    T: Int64;
    class var FZero: TSpan;
    class var FTable: array[0..1] of TSpan;
  end;

  TOuter = record
    A: string;
    Span: TSpan;
    I: IInterface;
  end;

  TNamed = record
    A, B: Integer;
    class var FName: string;
    class var FOuter: TOuter;
  end;

  TBox<T> = record
    Value: T;
    class var FEmpty: TBox<T>;
  end;

  TPair = record
    Left: TBox<string>;
    Right: TBox<Integer>;
  end;

  TLink = record
    class var FFirst: TLink;
    var Name: string;
    Next: TArray<TLink>;
  end;

  { asks whether the record is managed while its last field is read }
  THook = record
    Id: Integer;
    OnCall: reference to function(const H: THook; Step: Integer): THook;
  end;

  TWatch = record
    Id: Integer;
    class var OnCall: reference to procedure(const W: TWatch);
    var Name: string;
  end;

var
  Dead: Integer;

destructor TItem.Destroy;
begin
  Inc(Dead);
  inherited;
end;

function MakeOuter(N: Integer): TOuter;
begin
  Result := Default(TOuter);
  Result.A := 'a' + IntToStr(N);
  Result.Span.T := N;
  Result.I := TItem.Create;
end;

function MakeNamed(N: Integer): TNamed;
begin
  Result.A := N;
  Result.B := N + 1;
end;

function MakePair(N: Integer): TPair;
begin
  Result.Left.Value := IntToStr(N);
  Result.Right.Value := N;
end;

function MakeLink(N: Integer): TLink;
begin
  Result := Default(TLink);
  Result.Name := 'l' + IntToStr(N);
  if N > 0 then
    Result.Next := [MakeLink(N - 1), MakeLink(0)];
end;

procedure Outer;
begin
  TSpan.FZero.T := 100;
  TSpan.FTable[1] := TSpan.FZero;
  var Value := MakeOuter(1);
  for var I := 2 to 5 do
    Value := MakeOuter(I);
  var List: TArray<TOuter> := [Value, MakeOuter(6)];
  List[0] := MakeOuter(7);
  Writeln(Value.A, ' ', Value.Span.T, ' ', List[0].A, List[1].A, ' ', TSpan.FTable[1].T, ' ', Dead);
end;

procedure Hook;
begin
  var Item: IInterface := TItem.Create;
  var A, B: THook;
  A.Id := 1;
  A.OnCall := function(const H: THook; Step: Integer): THook
    begin
      Result := H;
      if Item <> nil then
        Inc(Result.Id, Step);
    end;
  for var I := 1 to 4 do
  begin
    B := A.OnCall(A, I);
    A := B;
  end;
  Writeln(B.Id, ' ', IsManagedType(THook), ' ', SizeOf(THook));
end;

begin
  Writeln(SizeOf(TSpan), ' ', SizeOf(TOuter), ' ', SizeOf(TNamed), ' ', SizeOf(TPair), ' ', SizeOf(TLink));
  Writeln(IsManagedType(TSpan), ' ', IsManagedType(TOuter), ' ', IsManagedType(TNamed), ' ', IsManagedType(TPair),
    ' ', IsManagedType(TLink), ' ', IsManagedType(TWatch));
  Outer;
  Writeln(Dead);

  TNamed.FOuter := MakeOuter(8);
  TNamed.FName := TNamed.FOuter.A;
  var Named := MakeNamed(3);
  Named := MakeNamed(4);
  Writeln(Named.A, Named.B, ' ', TNamed.FName);
  TNamed.FOuter := Default(TOuter);

  TBox<string>.FEmpty.Value := 'none';
  var Pair := MakePair(5);
  Pair := MakePair(6);
  Writeln(Pair.Left.Value, Pair.Right.Value, ' ', TBox<string>.FEmpty.Value, TBox<Integer>.FEmpty.Value);

  TLink.FFirst := MakeLink(2);
  var Link := MakeLink(1);
  Link := TLink.FFirst;
  Writeln(Link.Name, Link.Next[0].Name, Link.Next[0].Next[1].Name);

  Hook;
  var Watch: TWatch;
  Watch.Id := 9;
  Watch.Name := 'w';
  TWatch.OnCall := procedure(const W: TWatch)
    begin
      Writeln(W.Name, W.Id);
    end;
  TWatch.OnCall(Watch);
  Writeln(Dead);
end.
