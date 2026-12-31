program Whole;

{$modeswitch inlinevars}

// What every program needs, whichever system it was built on: the start files, threads, exceptions through the unwinder,
// text through cwstring, floating point constants written by a compiler that has no 80-bit type, RTTI.

uses
  cthreads,
  cwstring,
  SysUtils,
  Classes,
  Math,
  Generics.Collections,
  TypInfo;

type
  TColor = (Red, Green, Blue);

  TItem = class(TPersistent)
  private
    FColor: TColor;
    FName: string;
  published
    property Color: TColor read FColor write FColor;
    property Name: string read FName write FName;
  end;

  TWorker = class(TThread)
  protected
    procedure Execute; override;
  public
    Total: Int64;
  end;

threadvar
  Counter: Int64;

procedure TWorker.Execute;
begin
  for var I := 1 to 1000 do
    Inc(Counter, I);
  Total := Counter;
  raise EAbort.Create('from the thread');
end;

procedure Deep(ALevel: Integer);
begin
  try
    if ALevel = 0 then
      raise EConvertError.Create('deep');
    Deep(ALevel - 1);
  finally
    Inc(Counter);
  end;
end;

procedure Fault;
var
  P: PInteger;
begin
  P := nil;
  P^ := 1;
end;

const
  Tenth: Extended = 0.1;
  Big: Double = 1.7976931348623157e308;
  Small: Double = 4.9406564584124654e-324;

var
  Bits: Int64;

begin
  WriteLn('strings ', AnsiUpperCase('äß한글ñ'), ' ', Length(UTF8Encode('한글')), ' ', Format('%.3f|%8d|%s', [Pi, 42, 'x']));
  Bits := PInt64(@Big)^;
  WriteLn('floats ', Tenth = 0.1, ' ', IntToHex(Bits, 16), ' ', IntToHex(PInt64(@Small)^, 16), ' ', RoundTo(2.345, -2):0:2, ' ',
    Sin(0.5):0:15, ' ', Power(2, 0.5):0:15);
  try
    Deep(20);
  except
    on E: EConvertError do
      WriteLn('exception ', E.Message, ' ', Counter);
  end;
  try
    Fault;
  except
    on E: EAccessViolation do
      WriteLn('fault ', E.ClassName);
  end;
  var W := TWorker.Create(False);
  W.WaitFor;
  WriteLn('thread ', W.Total, ' ', Exception(W.FatalException).Message, ' ', Counter);
  W.Free;
  var Names := TDictionary<string, TList<Integer>>.Create;
  for var I := 0 to 99 do
  begin
    var Key := 'k' + IntToStr(I mod 7);
    if not Names.ContainsKey(Key) then
      Names.Add(Key, TList<Integer>.Create);
    Names[Key].Add(I);
  end;
  var Sum := 0;
  for var Pair in Names do
  begin
    Inc(Sum, Pair.Value.Count * Pair.Value.Last);
    Pair.Value.Free;
  end;
  Names.Free;
  WriteLn('generics ', Sum, ' ', PTypeInfo(TypeInfo(TList<Integer>))^.Name);
  var Item := TItem.Create;
  SetEnumProp(Item, 'Color', 'Blue');
  SetStrProp(Item, 'Name', '이름');
  WriteLn('rtti ', GetEnumProp(Item, 'Color'), ' ', Item.Name);
  Item.Free;
  WriteLn('end');
end.
