{ %OPT=-O2 }
{ a 32-bit value assigned under a condition to a variable of 64 bits keeps the
  upper half of what was there when the condition is false }
{$mode unleashed}
program tcmovwide1;
uses SysUtils;

var
  Yes: Boolean = True;
  No: Boolean = False;
  Wide: Int64 = 123456789012;
  Narrow: Cardinal = 5;

procedure Check(Ok: Boolean; const What: string);
begin
  if not Ok then begin WriteLn('FAILED: ', What); Halt(1); end;
end;

function Plain: Int64;
begin
  Result := Wide;
  if No then Result := Narrow;
end;

function Parameter(A: Int64; B: Cardinal; C: Boolean): Int64;
begin
  if C then A := B;
  Result := A;
end;

function InTry(A: Int64; B: Cardinal; C: Boolean): Int64;
begin
  Result := 0;
  try
    Result := C ? A : B;
  except
  end;
end;

function Largest(const A: array of Integer): Integer;
begin
  Result := Low(Integer);
  for var X in A do if X > Result then Result := X;
end;

begin
  Check(Plain = 123456789012, 'plain');
  var R := Yes ? Wide : Narrow;
  Check(R = 123456789012, 'then');
  R := No ? Wide : Narrow;
  Check(R = 5, 'else');
  Check((Yes ? Wide : Narrow) = 123456789012, 'argument');
  Check(Parameter(Wide, 5, False) = 123456789012, 'parameter kept');
  Check(Parameter(Wide, 5, True) = 5, 'parameter set');
  Check(InTry(Wide, 5, True) = 123456789012, 'in try');
  Check(InTry(Wide, 5, False) = 5, 'in try, else');
  Check(Largest([3, 9, -2]) = 9, 'largest');
end.
