{ Character constants of type WideChar in set constants.  A Pascal set has at
  most 256 elements, so such an element stands for its ordinal value: up to
  #255 the set is one of AnsiChar, however the constant is written, and a
  character is compared by its Unicode value, whatever the code page.
  Included by charset_constants_unleashed and charset_constants_delphi. }
uses
  SysUtils;

type
  W = WideChar;
  TNumbers = array of Integer;

const
  Alphabet = [W('a')..W('z'), W('A')..W('Z')];
  Plain = ['a'..'z', 'A'..'Z'];
  Digits = [W('0')..W('9')];
  Single = [W('x')];
  Mixed = ['a', W('b'), #$80, W(#$E9)..W(#$EB), 'é', #255];
  First = W('p');
  Named = [First, First..W('r')];
  Nothing = [];
  Joined = Alphabet + Digits + [W('_')];
  Without = Alphabet - [W('b')..W('z')] - Nothing;
  Common = Alphabet * [W('A')..W('C'), W('1')];
  Typed: TSysCharSet = [W('a')..W('c'), 'é', W(#$80)];
  TypedNamed: TSysCharSet = Alphabet;

var
  Failures: Integer;

procedure Check(const Name: string; Condition: Boolean);
begin
  if not Condition then
  begin
    WriteLn('FAIL ', Name);
    Inc(Failures);
  end;
end;

{ the elements, found by both ways of asking for every UTF-16 code unit }
function Elements(const Chars: TSysCharSet): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to $FFFF do
  begin
    if CharInSet(WideChar(I), Chars) then
      Result := Result + ' ' + IntToHex(I, 2);
    Check('in ' + IntToHex(I, 4), (WideChar(I) in Chars) = CharInSet(WideChar(I), Chars));
  end;
end;

function Kind(const Chars: TSysCharSet): string; overload;
begin
  Result := 'set';
end;

function Kind(const Numbers: TNumbers): string; overload;
begin
  Result := 'numbers';
end;

function Kind(const Text: string): string; overload;
begin
  Result := 'text';
end;

function Kind(C: Char): string; overload;
begin
  Result := 'char';
end;

var
  C: WideChar;
  I: Integer;
  Chars: TSysCharSet;
begin
  { named constants }
  for I := 0 to $FFFF do
  begin
    C := WideChar(I);
    Check('alphabet ' + IntToHex(I, 4), CharInSet(C, Alphabet) = ((I >= $41) and (I <= $5A) or (I >= $61) and (I <= $7A)));
    Check('alphabet in ' + IntToHex(I, 4), (C in Alphabet) = CharInSet(C, Alphabet));
    Check('mixed in ' + IntToHex(I, 4), (C in Mixed) = CharInSet(C, Mixed));
  end;
  Check('same as literals', Alphabet = Plain);
  Check('digits', Elements(Digits) = ' 30 31 32 33 34 35 36 37 38 39');
  Check('single', Elements(Single) = ' 78');
  Check('mixed', Elements(Mixed) = ' 61 62 80 E9 EA EB FF');
  Check('named element', Elements(Named) = ' 70 71 72');
  Check('empty', Elements(Nothing) = '');
  { typed constants }
  Check('typed', Elements(Typed) = ' 61 62 63 80 E9');
  Check('typed from named', TypedNamed = Plain);
  { written in place }
  Check('in place', Elements([W('a')..W('c'), W('é'), 'é', #$80]) = ' 61 62 63 80 E9');
  Check('in place literals', Elements(['a', #$80, 'é']) = ' 61 80 E9');
  Check('in place empty', Elements([]) = '');
  Check('charinset in place', CharInSet(W('b'), [W('a')..W('c')]) and not CharInSet(W('d'), [W('a')..W('c')]));
  C := 'é';
  Check('é in', (C in ['a', 'é']) and CharInSet(C, ['a', 'é']));
  C := 'e';
  Check('e not in', not (C in ['a', 'é']) and not CharInSet(C, ['a', 'é']));
  C := WideChar($0161);
  Check('low byte', not (C in ['a', 'é']) and not CharInSet(C, Alphabet));
  { expressions }
  Check('union', Elements(Joined) = Elements(Plain + ['0'..'9', '_']));
  Check('difference', Elements(Without) = ' 41 42 43 44 45 46 47 48 49 4A 4B 4C 4D 4E 4F 50 51 52 53 54 55 56 57 58 59 5A 61');
  Check('intersection', Elements(Common) = ' 41 42 43');
  Chars := Alphabet;
  Chars := Chars - ['c'..'z', 'A'..'Z'] + [W('é')];
  Include(Chars, '7');
  Check('variable', Elements(Chars) = ' 37 61 62 E9');
  Check('variable union', Elements(Chars + Digits - [W('7')..W('9')]) = ' 30 31 32 33 34 35 36 61 62 E9');
  { overloads }
  Check('overload named', Kind(Alphabet) = 'set');
  Check('overload literals', Kind(Plain) = 'set');
  Check('overload in place', Kind([W('a')..W('c')]) = 'set');
  Check('overload in place literals', Kind(['a', 'b']) = 'set');
  Check('overload numbers', Kind([1, 2]) = 'numbers');
  Check('overload text', Kind('ab') = 'text');
  Check('overload char', Kind(W('a')) = 'char');
  if Failures = 0 then
    WriteLn('CHARSET_CONSTANTS_OK')
  else
  begin
    WriteLn('CHARSET_CONSTANTS_FAILED ', Failures);
    Halt(1);
  end;
end.
