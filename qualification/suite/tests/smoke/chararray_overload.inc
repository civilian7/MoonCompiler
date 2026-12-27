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
begin
  ShortText := 'abc';
  LongText := 'abcd';
  ShortAnsi := 'abc';
  LongAnsi := 'abcd';
  Number := 1;
  Small := 1;

  Check('string or PWideChar', Wide(ShortText), 3);
  Check('string or PWideChar, long', Wide(LongText), 4);
  Check('WideString or PWideChar', OldWide(ShortText), 3);
  Check('string or WideString', Strings(ShortText), 3);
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

  if Failures > 0 then
    Halt(1);
  Writeln('CHARARRAY_OVERLOAD_OK');
end.
