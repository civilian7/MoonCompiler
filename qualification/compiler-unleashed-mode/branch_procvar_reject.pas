program branch_procvar_reject;
{ Must not compile: routines that do not fit the type, and values that are none. }
{$mode unleashed}
{$modeswitch classicprocvars}
{$modeswitch pointertoprocvar}

type
  TPlain = function(A: Integer): Integer;
  TMethod1 = function(A: Integer): Integer of object;
  TRef = reference to function(A: Integer): Integer;

function One(A: Integer): Integer;
begin
  Result := A;
end;

function Text(const A: string): Integer;
begin
  Result := Length(A);
end;

procedure Hello;
begin
end;

procedure Use(F: TPlain);
begin
end;

procedure Run(C: Boolean);
var
  P: TPlain;
  M: TMethod1;
  R: TRef;
begin
  P := if C then One else Text;
  M := if C then One else nil;
  R := if C then @One else nil;
  R := @One;
  Use(if C then One else Text);
  var X := if C then Hello else Hello;
end;

begin
  Run(True);
end.
