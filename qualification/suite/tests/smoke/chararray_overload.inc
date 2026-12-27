{ An array of characters passed where a string and a pointer to characters both match: the string of its width, as in
  Delphi. Another argument that converts better still decides. }

type
  TShortText = array[0..9] of Char;
  TLongText = array[0..299] of Char;
  TShortAnsi = array[0..9] of AnsiChar;
  TLongAnsi = array[0..299] of AnsiChar;
  TBox = record
    Left, Top: Integer;
  end;
  PBox = ^TBox;

var
  Failures: Integer = 0;

procedure Check(const What: string; Got, Wanted: Integer);
begin
  if Got <> Wanted then
  begin
    Writeln('FAIL ', What, ': ', Got, ', wanted ', Wanted);
    Inc(Failures);
  end;
end;

function Wide(const Value: string): Integer; overload; begin Result := Length(Value); end;
function Wide(Value: PWideChar): Integer; overload; begin Result := -1; end;

function OldWide(const Value: WideString): Integer; overload; begin Result := Length(Value); end;
function OldWide(Value: PWideChar): Integer; overload; begin Result := -1; end;

function Strings(const Value: WideString): Integer; overload; begin Result := -1; end;
function Strings(const Value: string): Integer; overload; begin Result := Length(Value); end;

function Ansi(Value: PAnsiChar): Integer; overload; begin Result := -1; end;
function Ansi(const Value: AnsiString): Integer; overload; begin Result := Length(Value); end;

function Every(Value: PAnsiChar): Integer; overload; begin Result := 1; end;
function Every(Value: PWideChar): Integer; overload; begin Result := 2; end;
function Every(const Value: string): Integer; overload; begin Result := 3; end;
function Every(const Value: AnsiString): Integer; overload; begin Result := 4; end;

{ the shape of Winapi.Windows.DrawText }
function Draw(Value: PWideChar; Count: Integer; var Area: TBox): Integer; overload; begin Result := 1; end;
function Draw(const Value: string; Count: Integer; var Area: TBox): Integer; overload; begin Result := 2; end;
function Draw(Value: PWideChar; Count: Integer; Area: PBox): Integer; overload; begin Result := 3; end;

function Counted(const Value: string; Count: Byte): Integer; overload; begin Result := 1; end;
function Counted(Value: PWideChar; Count: Integer): Integer; overload; begin Result := 2; end;

{ Two integer types beside the array: the string wins before the sign of the
  integer is looked at, in either order of the parameters. }
function Signed(Value: PWideChar; Count: Integer): Integer; overload; begin Result := 1; end;
function Signed(const Value: string; Count: Cardinal): Integer; overload; begin Result := 2; end;

function Large(Value: PWideChar; Count: Int64): Integer; overload; begin Result := 1; end;
function Large(const Value: string; Count: UInt64): Integer; overload; begin Result := 2; end;

function SignedAnsi(Value: PAnsiChar; Count: Integer): Integer; overload; begin Result := 1; end;
function SignedAnsi(const Value: AnsiString; Count: Cardinal): Integer; overload; begin Result := 2; end;

function CountFirst(Count: Int64; Value: PWideChar): Integer; overload; begin Result := 1; end;
function CountFirst(Count: UInt64; const Value: string): Integer; overload; begin Result := 2; end;

function Both(First, Second: PWideChar; Count: Integer): Integer; overload; begin Result := 1; end;
function Both(const First, Second: string; Count: Cardinal): Integer; overload; begin Result := 2; end;

{$IFDEF MSWINDOWS}
{ Delphi finds these ambiguous for a Byte; the choice made before stays. }
function OldSigned(const Value: WideString; Count: Integer): Integer; overload; begin Result := 1; end;
function OldSigned(const Value: string; Count: Cardinal): Integer; overload; begin Result := 2; end;
{$ENDIF}

function Crossed(First: PWideChar; const Second: string; Count: Integer): Integer; overload; begin Result := 1; end;
function Crossed(const First: string; Second: PWideChar; Count: Cardinal): Integer; overload; begin Result := 2; end;

function OpenWide(const Value: array of Char): Integer; begin Result := Wide(Value); end;
function OpenOldWide(const Value: array of Char): Integer; begin Result := OldWide(Value); end;
function OpenAnsi(const Value: array of AnsiChar): Integer; begin Result := Ansi(Value); end;

var
  ShortText: TShortText;
  LongText: TLongText;
  ShortAnsi: TShortAnsi;
  LongAnsi: TLongAnsi;
  Area: TBox;
  Number: Integer;
  Small: Byte;
  Medium: Word;
  Unsigned: Cardinal;
begin
  ShortText := 'abc';
  LongText := 'abcd';
  ShortAnsi := 'abc';
  LongAnsi := 'abcd';
  Number := 1;
  Small := 1;
  Medium := 1;
  Unsigned := 1;

  Check('string or PWideChar', Wide(ShortText), 3);
  Check('string or PWideChar, long', Wide(LongText), 4);
  Check('WideString or PWideChar', OldWide(ShortText), 3);
  {$IFDEF MSWINDOWS}
  { elsewhere WideString is UnicodeString }
  Check('string or WideString', Strings(ShortText), 3);
  {$ENDIF}
  Check('AnsiString or PAnsiChar, long', Ansi(LongAnsi), 4);
  Check('open array', OpenWide(ShortText), 3);
  Check('open array, WideString', OpenOldWide(ShortText), 3);
  Check('open array of AnsiChar', OpenAnsi(ShortAnsi), 3);
  Check('all four, Char', Every(ShortText), 3);
  Check('all four, AnsiChar', Every(LongAnsi), 4);

  Check('var record', Draw(LongText, Number, Area), 2);
  Check('pointer to record', Draw(LongText, Number, @Area), 3);
  Check('PWideChar', Draw(PWideChar(@LongText[0]), Number, Area), 1);

  Check('the other argument decides: Integer', Counted(ShortText, Number), 2);
  Check('the other argument decides: Byte', Counted(ShortText, Small), 1);

  Check('Integer or Cardinal: Byte', Signed(ShortText, Small), 2);
  Check('Integer or Cardinal: Word', Signed(ShortText, Medium), 2);
  Check('Integer or Cardinal: Integer', Signed(ShortText, Number), 1);
  Check('Integer or Cardinal: Cardinal', Signed(ShortText, Unsigned), 2);
  Check('Integer or Cardinal: PWideChar', Signed(PWideChar(@ShortText[0]), Small), 1);
  Check('Int64 or UInt64: Byte', Large(ShortText, Small), 2);
  Check('Int64 or UInt64: Word', Large(ShortText, Medium), 2);
  Check('Int64 or UInt64: Cardinal', Large(ShortText, Unsigned), 2);
  Check('Int64 or UInt64: Int64', Large(ShortText, Int64(Number)), 1);
  Check('Int64 or UInt64: UInt64', Large(ShortText, UInt64(Number)), 2);
  { these two keep the choice made before; Delphi calls string, UInt64 }
  Check('Int64 or UInt64: Integer', Large(ShortText, Number), 1);
  Check('Int64 or UInt64: 5', Large(ShortText, 5), 1);
  Check('Integer or Cardinal, AnsiChar: Byte', SignedAnsi(LongAnsi, Small), 2);
  Check('Integer or Cardinal, AnsiChar: Word', SignedAnsi(LongAnsi, Medium), 2);
  Check('Integer or Cardinal, short AnsiChar', SignedAnsi(ShortAnsi, Small), 1);
  Check('Int64 or UInt64 first: Byte', CountFirst(Small, ShortText), 2);
  Check('Int64 or UInt64 first: Cardinal', CountFirst(Unsigned, ShortText), 2);
  Check('two arrays: Byte', Both(ShortText, LongText, Small), 2);
  Check('two arrays that disagree: Byte', Crossed(ShortText, ShortText, Small), 1);
  {$IFDEF MSWINDOWS}
  Check('two strings, Integer or Cardinal: Byte', OldSigned(ShortText, Small), 1);
  Check('two strings, Integer or Cardinal: Word', OldSigned(ShortText, Medium), 1);
  {$ENDIF}

  if Failures > 0 then
    Halt(1);
  Writeln('CHARARRAY_OVERLOAD_OK');
end.
