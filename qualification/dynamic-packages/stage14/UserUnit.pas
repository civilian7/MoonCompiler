unit UserUnit;

{$mode delphi}
{$modeswitch unicodestrings}

{ a package over another: a constant that follows a resourcestring of the other package's unit }

interface

uses
  TextUnit;

resourcestring
  SUser = 'user';

type
  TCaption = record
    Number: Integer;
    Text: string;
    Wide: WideString;
  end;

const
  Captions: array[0..1] of TCaption = (
    (Number: 1; Text: SFirst; Wide: 'w1'),
    (Number: 2; Text: SUser; Wide: 'w2'));

implementation

end.
