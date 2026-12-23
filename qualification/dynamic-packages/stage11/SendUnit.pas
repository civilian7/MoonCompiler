unit SendUnit;

{$mode delphi}
{$modeswitch functionreferences}

interface

uses
  AnswerUnit;

type
  TDesk = class
    function Send(ACode: Integer): TAnswer;
    procedure Run;
  end;

implementation

function TDesk.Send(ACode: Integer): TAnswer;
begin
  Result.Name := 'sent';
  Result.Code := ACode;
end;

{ the only place that initializes a TAnswer: the code made for the reference }
procedure TDesk.Run;
begin
  Ask(Send);
end;

end.
