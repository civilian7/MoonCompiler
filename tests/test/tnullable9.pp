program tnullable9;

{ %OPT=-Sew }

{ initial values of fields and short properties with a nullable type, a conditional value and a lambda in braces }

{$mode unleashed}

uses
  SysUtils;

type
  TPerson = class
  private
    FAge: Integer? = 5;
    FCode: string? = nil;
    FRate: Double? = 2;
    FPlain: Integer?;
    FSize: Integer = SizeOf(Pointer) = 8 ? 1 : 2;
  public
    property Age;
    property Code;
    property Rate;
    property Plain;
    property Size;
    property Auto: Integer? = 7;
  end;

  TBox<T> = class
    FValue: T? = nil;
    FCount: Integer? = 3;
  end;

procedure Check(Ok: Boolean; Nr: Integer);
begin
  if not Ok then
  begin
    WriteLn('failed ', Nr);
    Halt(1);
  end;
end;

begin
  var P := TPerson.Create;
  Check((P.Age = 5) and (P.Code = nil) and (P.Rate = 2.0) and (P.Plain = nil), 1);
  Check((P.Size = (SizeOf(Pointer) = 8 ? 1 : 2)) and (P.Auto = 7), 2);
  P.Age := nil;
  Check(not P.Age.HasValue, 3);
  var Run: TProc := () => { P.Age := 9; };
  Run();
  Check(P.Age.Value = 9, 4);
  P.Free;
  var B := TBox<Integer>.Create;
  Check((B.FValue = nil) and (B.FCount = 3), 5);
  B.Free;
end.
