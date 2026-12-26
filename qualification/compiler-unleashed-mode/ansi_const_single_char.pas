program ansi_const_single_char;

{ One character outside ASCII as the initial value of an AnsiString constant:
  the same text and code page as in a constant of two characters. It was
  error 3293. }

type
  TRec = record
    Text: AnsiString;
    Number: Integer;
  end;
{$ifdef UNKNOWN_CODEPAGE}
  TOther = type AnsiString(949);

const
  Other: TOther = '가나';
{$endif}

const
  Letter = 'é';
  Items: array[0..2] of AnsiString = ('é', 'b', 'éx');
  One: AnsiString = '가';
  Named: AnsiString = Letter;
  Numbered: AnsiString = #$AC00;
  Utf8: UTF8String = 'é';
  Raw: RawByteString = 'é';
  Rec: TRec = (Text: '가'; Number: 1);
  List: array of AnsiString = ['é', '가'];
  OneByte: AnsiString = #$E9;

var
  Variable: AnsiString = 'é';

procedure Show(const AText: RawByteString);
var
  I: Integer;
begin
  Write(StringCodePage(AText), ':');
  for I := 1 to Length(AText) do
    Write(HexStr(Ord(AText[I]), 2));
  Write(' ');
end;

begin
  Show(Items[0]);
  Show(Items[1]);
  Show(Items[2]);
  Show(One);
  WriteLn;
  Show(Named);
  Show(Numbered);
  Show(Utf8);
  Show(Raw);
  Show(Rec.Text);
  WriteLn;
  Show(List[0]);
  Show(List[1]);
  Show(Variable);
  WriteLn;
  { a byte stays a byte }
  WriteLn(Length(OneByte), ' ', Ord(OneByte[1]));
end.
