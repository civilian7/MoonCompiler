program arg_order_left_to_right;

{ Delphi evaluates call arguments from left to right. The order used to come from register pressure:
  arguments with calls first, the last one first among equals, so Two(Mark('a'), Mark('b')) ran b
  before a, and a value read in one argument could be changed first by a call in a later one. }
{$mode unleashed}

uses
  SysUtils;

var
  Order: string;
  Counter: Integer;

function Mark(const AName: string): string;
begin
  Order := Order + AName;
  Result := AName;
end;

function Bump: Integer;
begin
  Inc(Counter);
  Result := Counter * 10;
end;

procedure Two(const A, B: string);
begin
end;

function Pair(A, B: Integer): string;
begin
  Result := IntToStr(A) + '/' + IntToStr(B);
end;

{ more arguments than registers (Win64: four), the last ones on the stack }
function Six(A, B, C, D, E, F: string): string;
begin
  Result := A + B + C + D + E + F;
end;

begin
  Two(Mark('a'), Mark('b'));
  Write(Order, ' ');

  Counter := 1;
  Write(Pair(Counter, Bump), ' ');

  Order := '';
  Write(Six(Mark('1'), 'x', Mark('2'), Mark('3'), 'y', Mark('4')), ' ', Order);
  WriteLn;
end.
