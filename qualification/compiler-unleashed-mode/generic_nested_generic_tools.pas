unit generic_nested_generic_tools;
{$ifdef FPC}{$mode unleashed}{$endif}

interface

type
  THolder = record
    V: Integer;
  end;

function Mark(const S: string): string;

implementation

function Mark(const S: string): string;
begin
  Result := '<' + S + '>';
end;

end.
