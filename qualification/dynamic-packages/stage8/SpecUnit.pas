unit SpecUnit;

{$mode delphi}
{$modeswitch functionreferences}
{$modeswitch anonymousfunctions}

{ TBox<TObject> (and with it TProc<TObject>) specialized only in the implementation (System.Value): a program
  that specializes the same reuses this one from the package and refers to its RTTI, which the package did not
  export - the program did not start (0xC0000139, lumiStudio over rtl.fpl). }

interface

function CountItems: Integer;

implementation

uses
  GenBase;

function CountItems: Integer;
var
  Box: TBox<TObject>;
  Count: Integer;
begin
  Count := 0;
  Box := TBox<TObject>.Create;
  try
    Box.Add(Box);
    Box.Add(nil);
    Box.Each(
      procedure(AItem: TObject)
      begin
        Inc(Count);
      end);
  finally
    Box.Free;
  end;
  Result := Count;
end;

end.
