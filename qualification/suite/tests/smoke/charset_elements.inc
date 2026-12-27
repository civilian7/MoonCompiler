{ WideChar elements of a set that are not constants: in a constructor, a
  range, Include and Exclude.  Up to #255 such an element is the one of its
  ordinal value, whatever the code page.  Above it there is no such element:
  a range check error with range checks, nothing is added without them.  Never
  is another character added in its place.
  Included by charset_elements_unleashed and charset_elements_delphi. }
uses
  SysUtils;

const
  All = [#0..#255];
  { with the low byte or the code page image of one of the others }
  Units: array[0..15] of Integer = (0, $2C, $3F, $41, $61, $65, $7F, $80, $E9,
    $EB, $FF, $100, $12C, $0141, $AC00, $FFFF);

type
  PHolder = ^THolder;
  THolder = record
    Chars: TSysCharSet;
    Calls: Integer;
    function Next: PHolder;
  end;

var
  Failures: Integer;
  Place, Trace: string;
  Holder: THolder;

function THolder.Next: PHolder;
begin
  Inc(Calls);
  Result := @Holder;
end;

procedure Check(const Name: string; Condition: Boolean);
begin
  if not Condition then
  begin
    WriteLn('FAIL ', Place, ' ', Name);
    Inc(Failures);
  end;
end;

procedure Same(const Name: string; const Chars, Expected: TSysCharSet);
begin
  Check(Name, Chars = Expected);
end;

{ the expected sets are built from AnsiChar elements }
function Range(First, Last: Integer): TSysCharSet;
var
  I: Integer;
begin
  Result := [];
  for I := First to Last do
    if I <= $FF then
      Include(Result, AnsiChar(I));
end;

function Copied(const Chars: TSysCharSet): TSysCharSet;
begin
  Result := Chars;
end;

function Traced(C: WideChar): WideChar;
begin
  Trace := Trace + ' ' + IntToHex(Ord(C), 2);
  Result := C;
end;

function FirstOf(const Chars: TSysCharSet): WideChar;
var
  I: Integer;
begin
  Result := #0;
  for I := 255 downto 0 do
    if AnsiChar(I) in Chars then
      Result := WideChar(I);
end;

{$R-}
procedure Unchecked;
const
  Checked = False;
  Prefix = 'unchecked ';
{$I charset_elements_forms.inc}

{$R+}
procedure RangeChecked;
const
  Checked = True;
  Prefix = 'checked ';
{$I charset_elements_forms.inc}
{$R-}

{ an AnsiChar element keeps its byte }
procedure ByteChars;
var
  I: Integer;
  C: AnsiChar;
  Chars: TSysCharSet;
begin
  for I := 0 to 255 do
  begin
    Place := 'byte ' + IntToHex(I, 2);
    C := AnsiChar(I);
    Chars := [C];
    Check('one', (WideChar(I) in Chars) and (Chars - [C] = []) and (C in [C, 'a']));
    Chars := [];
    Include(Chars, C);
    Check('include', Chars = [C]);
    Exclude(Chars, C);
    Check('exclude', Chars = []);
    Check('range', [C..#255] = Range(I, 255));
  end;
end;

{ a constant given to Include and Exclude }
procedure Constants;
var
  Chars: TSysCharSet;
begin
  Place := 'constant';
  Chars := ['e'];
  Include(Chars, 'é');
  Include(Chars, WideChar(#$80));
  Same('include', Chars, ['e', #$80, #$E9]);
  Exclude(Chars, 'é');
  Same('exclude', Chars, ['e', #$80]);
end;

{ a set of a few characters has no other elements either }
procedure SmallSets;
type
  TLetters = set of AnsiChar('a')..AnsiChar('d');
var
  Letters, Others: TLetters;
  C: WideChar;
begin
  Place := 'small';
  Letters := ['a'];
  Others := ['a'..'d'];
  for C := 'c' to #$3FF do
  begin
    Include(Letters, C);
    Exclude(Others, C);
  end;
  Check('include', Letters = ['a', 'c', 'd']);
  Check('exclude', Others = ['a', 'b']);
end;

begin
  SmallSets;
  Unchecked;
  RangeChecked;
  ByteChars;
  Constants;
  if Failures = 0 then
    WriteLn('CHARSET_ELEMENTS_OK')
  else
  begin
    WriteLn('CHARSET_ELEMENTS_FAILED ', Failures);
    Halt(1);
  end;
end.
