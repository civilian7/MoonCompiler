program inline_procvar_type;
{ A procedural type written in the declaration of a variable or constant inside
  a statement: directives, parameters and result as in a var section. }
{$mode unleashed}
{$modeswitch classicprocvars}
{$modeswitch pointertoprocvar}
{$APPTYPE CONSOLE}

type
  TPlain = function(A: Integer): Integer;

  TBase = class
    function M(A: Integer): Integer;
  end;

function One(const AText: string): string;
begin
  Result := '1' + AText;
end;

function Two(const AText: string): string;
begin
  Result := '2' + AText;
end;

function Three(A: Integer): Integer;
begin
  Result := A + 3;
end;

function Four(A: Integer): Integer; stdcall;
begin
  Result := A + 4;
end;

procedure Hello;
begin
  Write(' hello');
end;

function TBase.M(A: Integer): Integer;
begin
  Result := A + 5;
end;

procedure Run(O: TBase);
var
  List: array[0..1] of TPlain;
begin
  var A: function(const AText: string): string := One;
  Write(A('x'));
  var B, C: function(A: Integer): Integer;
  B := Three;
  C := B;
  Write(' ', C(1));
  var D: function(A: Integer): Integer; stdcall := Four;
  var E: function(A: Integer): Integer stdcall := Four;
  var F: function(A: Integer): Integer; stdcall;
  F := D;
  Write(' ', D(2), ' ', E(3), ' ', F(4));
  var G: function(A: Integer): Integer of object := O.M;
  Write(' ', G(1));
  var H: procedure := Hello;
  H();
  var I: reference to function(A: Integer): Integer := Three;
  Write(' ', I(2));
  const J: function(A: Integer): Integer = @Three;
  Write(' ', J(3));
  static K: function(A: Integer): Integer := @Three;
  Write(' ', K(4));
  List[0] := Three;
  List[1] := Three;
  for var L: function(A: Integer): Integer in List do
    Write(' ', L(5));
  WriteLn;
end;

begin
  for var Second in [False, True] do
  begin
    var Execute: function(const AText: string): string := if Second then @Two else @One;
    WriteLn(Execute('x'));
  end;
  var O := TBase.Create;
  Run(O);
  O.Free;
end.
