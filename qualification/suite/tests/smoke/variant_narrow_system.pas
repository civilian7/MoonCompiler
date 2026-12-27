program variant_narrow_system;
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}
{$mode delphi}
{ The operators of System without the unit Variants: what fits is taken without
  a cast, what does not goes to the cast of the variant manager, an explicit
  cast never does. }
var
  Original, Custom: TVariantManager;
  Reads, Casts, CastType: Integer;
  Value: Variant;
  Ole: OleVariant;
  B: Byte;
  S: ShortInt;
  W: Word;
  I: SmallInt;

function ReadInteger(const V: Variant): LongInt;
begin
  Inc(Reads);
  Result := TVarData(V).VInteger;
end;

{ stands for the exception of Variants }
procedure Cast(var Dest: Variant; const Source: Variant; VarType: LongInt);
begin
  Inc(Casts);
  CastType := VarType;
  TVarData(Dest).VType := varEmpty;
  TVarData(Dest).VInteger := 9;
end;

procedure Check(Ok: Boolean; Line: Integer);
begin
  if not Ok then
    begin
      WriteLn('wrong at check ', Line);
      Halt(1);
    end;
end;

procedure Give(Number: LongInt; VarType: Word);
begin
  TVarData(Value).VType := VarType;
  TVarData(Value).VInteger := Number;
  TVarData(Ole).VType := VarType;
  TVarData(Ole).VInteger := Number;
  Reads := 0;
  Casts := 0;
  CastType := 0;
end;

begin
  GetVariantManager(Original);
  Custom := Original;
  Custom.VarToInt := @ReadInteger;
  Custom.VarCast := @Cast;
  Custom.VarCastOle := @Cast;
  SetVariantManager(Custom);

  Give(100, varInteger);
  B := Value; S := Value; W := Value; I := Value;
  Check((B = 100) and (S = 100) and (W = 100) and (I = 100) and (Casts = 0), 1);
  B := Ole; S := Ole; W := Ole; I := Ole;
  Check((B = 100) and (S = 100) and (W = 100) and (I = 100) and (Casts = 0), 2);

  Give(100, varError);
  B := Value; W := Ole;
  Check((B = 100) and (W = 100) and (Reads = 2) and (Casts = 0), 3);

  Give(70000, varInteger);
  B := Value; Check((B = 9) and (Casts = 1) and (CastType = varByte), 4);
  S := Value; Check((S = 9) and (Casts = 2) and (CastType = varShortInt), 5);
  W := Value; Check((W = 9) and (Casts = 3) and (CastType = varWord), 6);
  I := Value; Check((I = 9) and (Casts = 4) and (CastType = varSmallInt), 7);
  B := Ole; Check((B = 9) and (Casts = 5) and (CastType = varByte), 8);
  S := Ole; Check((S = 9) and (Casts = 6) and (CastType = varShortInt), 9);
  W := Ole; Check((W = 9) and (Casts = 7) and (CastType = varWord), 10);
  I := Ole; Check((I = 9) and (Casts = 8) and (CastType = varSmallInt), 11);

  Give(70000, varInteger);
  B := Byte(Value); S := ShortInt(Value); W := Word(Value); I := SmallInt(Value);
  Check((B = 112) and (S = 112) and (W = 4464) and (I = 4464) and (Casts = 0), 12);
  B := Byte(Ole); S := ShortInt(Ole); W := Word(Ole); I := SmallInt(Ole);
  Check((B = 112) and (S = 112) and (W = 4464) and (I = 4464) and (Casts = 0), 13);

  TVarData(Value).VType := varEmpty;
  TVarData(Ole).VType := varEmpty;
  SetVariantManager(Original);
  WriteLn('VARIANT_NARROW_SYSTEM_OK');
end.
