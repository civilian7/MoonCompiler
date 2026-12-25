program is_class_ref_operand;

{ Must not compile: the operand of "is" is a class reference variable, not a
  type, so "and" belongs to it and "O is CV and B" tests against "CV and B",
  as in Delphi (E2015).  Only a type ends the test (is_type_operand.pas). }

{$ifdef FPC}{$mode delphi}{$endif}
{$APPTYPE CONSOLE}

type
  TAnyClass = class of TObject;

var
  O: TObject;
  B: Boolean;
  CV: TAnyClass;

begin
  O := TObject.Create;
  B := True;
  CV := TObject;
  if O is CV and B then
    Writeln('yes');
end.
