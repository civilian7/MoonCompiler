program generic_self_type_unit;
{$ifdef FPC}{$mode unleashed}{$endif}
{$APPTYPE CONSOLE}
uses generic_self_type_base;
var X: TA<Integer>; R: TRec<Integer>;
begin X := TA<Integer>.Create; X.B := TB<Integer>.Create; X.B.D := TA<Word>.Create; X.B.D.V := 65535; X.C := MakeB; Writeln(X.B.D.V, ' ', X.C.V, ' ', X.C.D.V, ' ', SizeOf(X.C.V));
 R.Q := TA<Byte>.Create; R.Q.V := 4; R.H := TGen<Byte>.Create; R.H.Other := R.H; R.H.V := 11; Writeln(R.Q.V, ' ', R.H.Other.V); end.
