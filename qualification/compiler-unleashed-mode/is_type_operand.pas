program is_type_operand;

{ "O is TFoo and B" is "(O is TFoo) and B", as in Delphi: a type on the right
  of "is" ends the test, and "and", "or", "xor", "=", "<>" and "in" take its
  result.  It was read as "O is (TFoo and B)" and did not compile.  The
  expected values are what Delphi 13 Win64 computes for this source.

  What is left of "is" is unchanged: "B and O is TFoo" is still
  "(B and O) is TFoo", an error here and in Delphi.  So is an operand that is
  not a type: "O is CV and B" with a class reference variable tests against
  "CV and B" (is_class_ref_operand.pas). }

{$ifdef FPC}{$mode delphi}{$endif}
{$APPTYPE CONSOLE}

uses
  {$ifdef FPC}SysUtils, Classes, Generics.Collections{$else}System.SysUtils, System.Classes, System.Generics.Collections{$endif};

type
  TAnyClass = class of TObject;

var
  Fails: Integer = 0;
  O, P: TObject;
  B, F: Boolean;
  N: Integer;
  CV: TAnyClass;

procedure Check(const Id: string; Got, Expected: Boolean);
begin
  if Got <> Expected then
  begin
    Inc(Fails);
    Writeln('FAIL ', Id);
  end;
end;

function Yes: Boolean;
begin
  Result := True;
end;

function InIf: Boolean;
begin
  Result := False;
  if O is TStringList and B then
    Result := True;
end;

function InWhile: Integer;
begin
  Result := 0;
  while O is TStringList and (Result < 3) do
    Inc(Result);
end;

function InUntil: Integer;
begin
  Result := 0;
  repeat
    Inc(Result);
  until O is TComponent or (Result = 4);
end;

begin
  O := TStringList.Create;
  P := TComponent.Create(nil);
  B := True;
  F := False;
  N := 1;
  CV := TStringList;

  Check('is-and', O is TStringList and B, True);
  Check('is-and-false', O is TStringList and F, False);
  Check('is-false-and', O is TComponent and B, False);
  Check('is-or', O is TComponent or B, True);
  Check('is-or-false', O is TComponent or F, False);
  Check('is-xor', O is TStringList xor B, False);
  Check('is-equal', O is TStringList = True, True);
  Check('is-equal-false', O is TStringList = False, False);
  Check('is-unequal', O is TStringList <> B, False);
  Check('is-in', O is TStringList in [True], True);
  Check('is-and-not', O is TStringList and not F, True);
  Check('is-and-and', O is TStringList and B and F, False);
  Check('is-and-or', O is TComponent and B or B, True);
  Check('is-or-and', O is TStringList or F and F, True);
  Check('is-and-call', O is TStringList and Yes, True);
  Check('is-and-paren', O is TStringList and (N = 1), True);
  Check('is-and-cast', O is TStringList and (O as TStringList).Sorted, False);
  Check('is-ancestor-and', O is TStrings and B, True);
  Check('is-generic-and', O is TList<Integer> and B, False);
  Check('as-is', O as TStrings is TStringList, True);
  Check('as-is-and', O as TStrings is TStringList and B, True);
  Check('if', InIf, True);
  Check('while', InWhile = 3, True);
  Check('until', InUntil = 4, True);

  { what compiled before means what it meant }
  Check('paren-and', (O is TStringList) and B, True);
  Check('paren-and-false', (O is TStringList) and F, False);
  Check('paren-both', (O is TStringList) and (P is TStringList), False);
  Check('paren-both-true', (O is TStringList) and (P is TComponent), True);
  Check('paren-or', (O is TComponent) or (P is TComponent), True);
  Check('not-paren', not (O is TStringList) and B, False);
  Check('not-paren-or', not (O is TComponent) or F, True);
  Check('paren-chain', (O is TStringList) and ((O as TStringList).Count = 0) and B, True);
  Check('class-variable', O is CV, True);
  Check('class-variable-paren', (O is CV) and B, True);
  Check('class-variable-other', P is CV, False);
  Check('plain', O is TStringList, True);
  Check('plain-false', P is TStringList, False);
  Check('equal-paren', B = (O is TStringList), True);

  Writeln('fails ', Fails);
end.
