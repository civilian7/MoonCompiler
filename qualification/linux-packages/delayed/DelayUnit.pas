unit DelayUnit;

{ Delayed imports declared by a unit of a package. }

interface

const
  SalesLib = 'sales';

function SalesSum(A, B, C, D, E, F, G, H: Int64; X1, X2, X3, X4, X5, X6, X7, X8, X9: Double): Double; cdecl;
  external SalesLib delayed;
function SalesMs(A, B, C, D, E: Int64; X: Double): Double; ms_abi_default; external 'libsales.so' name 'SalesMs' delayed;
function SalesCount: Integer; cdecl; external SalesLib delayed;
function NoLibrary(Value: Integer): Integer; cdecl; external 'nosuch.dll' name 'NoFunction' delayed;
function NoSymbol: Integer; cdecl; external SalesLib name 'SalesMissing' delayed;
function ByNumber: Integer; cdecl; external SalesLib index 5 delayed;

{ declared as Pascal's in the interface, imported in the implementation }
function CountLater: Integer; cdecl;

{ called by nothing }
function Unused1: Integer; cdecl; external 'unusedlib' delayed;
procedure Unused2; stdcall; external 'icuuc.dll' name 'u_unused' delayed;

{ the calls come from this unit's image }
function UnitCount: Integer;
function UnitNoLibrary: Integer;

implementation

function CountLater: Integer; cdecl; external SalesLib name 'SalesCount' delayed;

function UnitCount: Integer;
begin
  Result := SalesCount;
end;

function UnitNoLibrary: Integer;
begin
  Result := NoLibrary(1);
end;

end.
