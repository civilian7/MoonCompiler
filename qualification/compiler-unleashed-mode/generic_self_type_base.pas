unit generic_self_type_base;

{ Generic types that name each other and themselves, for generic_self_type_unit. }
{$ifdef FPC}{$mode unleashed}{$endif}
interface
type
  TB<T> = class;
  TA<T> = class B: TB<T>; V: T; C: TB<Byte>; end;
  TB<T> = class A: TA<T>; D: TA<Word>; V: T; end;
  TGen<T> = class Other: TGen<Byte>; V: T; end;
  TRec<T> = record Q: TA<Byte>; V: T; H: TGen<Byte>; end;
function MakeB: TB<Byte>;
implementation
function MakeB: TB<Byte>; begin Result := TB<Byte>.Create; Result.V := 5; Result.D := TA<Word>.Create; Result.D.V := 300; end;
end.
