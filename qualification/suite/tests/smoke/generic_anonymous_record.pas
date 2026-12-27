program generic_anonymous_record;
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}
{$mode delphi}

uses
  generic_anonymous_record_unit;

type
  TWord = TOuter<Word>;
  TText = TOuter<string>;

  TStrict = class
  strict private type
    TInner = Word;
  public
    function Local(const AValue: Word): Word;
  end;

{ a strict private type is known in the types of the class's methods }
function TStrict.Local(const AValue: Word): Word;
var
  Found: array[0..1] of record
    Item: TInner;
  end;
begin
  Found[1].Item := AValue;
  Result := Found[1].Item;
end;

procedure Check(Condition: Boolean; Code: Integer);
begin
  if not Condition then
    Halt(Code);
end;

var
  Numbers: TWord;
  Texts: TText;
  Bytes: TRec<Byte>;
  Strict: TStrict;
begin
  Numbers := TWord.Create;
  Texts := TText.Create;
  Strict := TStrict.Create;
  Check(Numbers.Fill(7) = 7, 1);
  Check(Texts.Fill('text') = 'text', 2);
  Check(Numbers.Local(8) = 8, 3);
  Check(Texts.Local('local') = 'local', 4);
  Check(Numbers.Named(9) = 9, 5);
  Check(Texts.Named('named') = 'named', 6);
  Check(SizeOf(Numbers.Grid) = 12, 7);
  Check(SizeOf(Texts.Grid) = 6 * SizeOf(Pointer), 8);
  Check(SizeOf(Bytes) = 2, 9);
  Check((Texts.Buckets[1].Key = 'key') and (Texts.Buckets[1].Value = 'text'), 10);
  Check(Strict.Local(5) = 5, 11);
  Strict.Free;
  Texts.Free;
  Numbers.Free;
  Writeln('GENERIC_ANONYMOUS_RECORD_OK');
end.
