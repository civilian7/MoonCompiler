{ A string literal in an array of const goes as vtUnicodeString where the default string is
  UnicodeString (as in Delphi), and as vtAnsiString otherwise; typed string constants keep their type. }
program taocunicodeliteral1;

{$mode delphiunicode}

const
  Untyped = 'untyped';
  TypedAnsi: AnsiString = 'typed';

function Kinds(const A: array of const): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(A) do
    Result := Result + Chr(Ord('a') + A[I].VType);
end;

function Text(const A: array of const): UnicodeString;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(A) do
    case A[I].VType of
      vtUnicodeString:
        Result := Result + UnicodeString(A[I].VUnicodeString);
      vtAnsiString:
        Result := Result + UnicodeString(AnsiString(A[I].VAnsiString));
    else
      Result := Result + '?';
    end;
end;

var
  U: UnicodeString;
  Expected: string;
begin
  U := 'u';
  Expected := Chr(Ord('a') + vtUnicodeString) + Chr(Ord('a') + vtUnicodeString) + Chr(Ord('a') + vtUnicodeString) +
    Chr(Ord('a') + vtAnsiString) + Chr(Ord('a') + vtUnicodeString);
  if Kinds(['abc', Untyped, U, TypedAnsi, '한글']) <> Expected then
    halt(1);
  if Text(['abc', Untyped, TypedAnsi, '']) <> 'abcuntypedtyped' then
    halt(2);
  writeln('ok');
end.
