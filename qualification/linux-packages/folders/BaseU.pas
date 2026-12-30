{ compiled with -dOLD it leaves an object file that is not the package's }
unit BaseU;

interface

function Base: Integer;

implementation

function Base: Integer;
begin
  Result := {$ifdef OLD} 987654321 {$else} 123456789 {$endif};
end;

end.
