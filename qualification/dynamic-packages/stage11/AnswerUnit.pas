unit AnswerUnit;

{$mode delphi}
{$modeswitch functionreferences}

interface

type
  TAnswer = record
    Name: string;
    Code: Integer;
  end;

  TSender = reference to function(ACode: Integer): TAnswer;

procedure Ask(const ASender: TSender);

implementation

procedure Ask(const ASender: TSender);
begin
  with ASender(7) do
    WriteLn(Name, ' ', Code);
end;

end.
