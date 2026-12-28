program typekind_mrecord_semantic;

{$mode delphiunicode}

{ tkMRecord, Delphi 10.4's kind of a record with management operators: a value
  of TTypeKind of its own, so that a set and a case may name it beside tkRecord.
  No type has it: such a record is tkRecord here. }

uses
  SysUtils, TypInfo, Rtti, Generics.Defaults, Generics.Collections;

type
  TManaged = record
    Value: Integer;
    class operator Initialize(out Dest: TManaged);
    class operator Finalize(var Dest: TManaged);
  end;

  TPlain = record
    Value: Integer;
  end;

class operator TManaged.Initialize(out Dest: TManaged);
begin
  Dest.Value := 7;
end;

class operator TManaged.Finalize(var Dest: TManaged);
begin
  Dest.Value := 0;
end;

procedure Check(Ok: Boolean; const What: string);
begin
  if not Ok then
  begin
    WriteLn('FAIL ', What);
    Halt(1);
  end;
end;

function Named(Kind: TTypeKind): string;
begin
  case Kind of
    tkRecord, tkMRecord:
      Result := 'record';
    tkInteger:
      Result := 'integer';
  else
    Result := 'other';
  end;
end;

var
  Values: TDictionary<TManaged, Integer>;
  Key: TManaged;
  Kind: TTypeKind;
  All: TTypeKinds;

begin
  Check(Named(PTypeInfo(TypeInfo(TManaged)).Kind) = 'record', 'case of a managed record');
  Check(Named(PTypeInfo(TypeInfo(TPlain)).Kind) = 'record', 'case of a record');
  Check(PTypeInfo(TypeInfo(TManaged)).Kind in [tkRecord, tkMRecord], 'set');
  Check(PTypeInfo(TypeInfo(TManaged)).Kind = tkRecord, 'kind of a managed record');
  Check(GetTypeKind(TManaged) = tkRecord, 'GetTypeKind');
  Check(tkMRecord <> tkRecord, 'a value of its own');
  Check(High(TTypeKind) = tkMRecord, 'the last one');
  Check(TypInfo.tkMRecord = System.tkMRecord, 'the name in TypInfo');
  Check(GetEnumName(TypeInfo(TTypeKind), Ord(tkMRecord)) = 'tkMRecord', 'its name');
  Check(GetEnumValue(TypeInfo(TTypeKind), 'tkMRecord') = Ord(tkMRecord), 'its value');
  Check((tkMRecord in tkAny) and (SizeOf(TTypeKind) = 1), 'the set of all');
  All := [];
  for Kind := Low(TTypeKind) to High(TTypeKind) do
    Include(All, Kind);
  Check(All = tkAny, 'every kind');
  Values := TDictionary<TManaged, Integer>.Create;
  Values.Add(Key, 3);
  Check(Values[Key] = 3, 'a managed record as a key');
  Values.Free;
  Check(TValue.From<TManaged>(Key).Kind = tkRecord, 'TValue');
  WriteLn('TYPEKIND_MRECORD_SEMANTIC_PASS');
end.
