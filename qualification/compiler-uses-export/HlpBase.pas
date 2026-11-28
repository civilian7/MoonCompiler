unit HlpBase;

{ --helper-units: the class and a helper that gives it Width (as an adapter
  gives a platform control a VCL name). }

interface

type
  TShape = class
    FSize: Integer;
  end;

  TShapeHelper = class helper for TShape
    function Width: Integer;
  end;

implementation

function TShapeHelper.Width: Integer;
begin
  Result := FSize + 1000;
end;

end.
