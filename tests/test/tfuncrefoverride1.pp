program tfuncrefoverride1;

{$mode delphi}
{$modeswitch functionreferences}

{ a method that overrides, finishes, reintroduces or leaves abstract one of its
  ancestor converts to a method reference: Invoke got the method's own
  directives with its signature (Error: There is no method in an ancestor
  class to be overridden: "Invoke;") }

type
  TWork = reference to procedure;
  TSum = reference to function(A, B: Integer): Integer;

  TBase = class
    procedure Apply; virtual; abstract;
    procedure Last; virtual;
    procedure Fresh; virtual;
    function Sum(A, B: Integer): Integer; virtual;
    class procedure Shared; virtual;
    procedure RunBase;
  end;

  TChild = class(TBase)
    procedure Apply; override;
    procedure Last; override; final;
    procedure Fresh; reintroduce; virtual;
    function Sum(A, B: Integer): Integer; override;
    class procedure Shared; override;
    procedure RunChild;
  end;

  TGrandChild = class(TChild)
    procedure Apply; override;
  end;

var
  Trace: string;

procedure Call(const AWork: TWork);
begin
  AWork();
end;

function Compute(const ASum: TSum): Integer;
begin
  Result := ASum(3, 4);
end;

procedure TBase.Last;
begin
  Trace := Trace + 'l';
end;

procedure TBase.Fresh;
begin
  Trace := Trace + 'f';
end;

function TBase.Sum(A, B: Integer): Integer;
begin
  Result := A + B;
end;

class procedure TBase.Shared;
begin
  Trace := Trace + 's';
end;

procedure TBase.RunBase;
begin
  Call(Apply);
  Call(Fresh);
end;

procedure TChild.Apply;
begin
  Trace := Trace + 'A';
end;

procedure TChild.Last;
begin
  Trace := Trace + 'L';
end;

procedure TChild.Fresh;
begin
  Trace := Trace + 'F';
end;

function TChild.Sum(A, B: Integer): Integer;
begin
  Result := A * B;
end;

class procedure TChild.Shared;
begin
  Trace := Trace + 'S';
end;

procedure TChild.RunChild;
begin
  Call(Apply);
  Call(Last);
  Call(Fresh);
  Call(Shared);
  if Compute(Sum) <> 12 then
    Halt(2);
end;

procedure TGrandChild.Apply;
begin
  Trace := Trace + 'G';
end;

var
  Child: TChild;
  Work: TWork;
begin
  Child := TChild.Create;
  Child.RunBase;
  Child.RunChild;
  Work := Child.Apply;
  Work();
  Child.Free;
  { the call stays virtual }
  Child := TGrandChild.Create;
  Child.RunChild;
  Child.Free;
  if Trace <> 'AfALFSAGLFS' then
  begin
    WriteLn(Trace);
    Halt(1);
  end;
end.
