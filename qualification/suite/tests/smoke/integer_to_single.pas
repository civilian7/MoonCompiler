program integer_to_single;
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}
{$IFDEF FPC}{$mode unleashed}{$ENDIF}
{ An integer that selects the Single overload although there is a Double one:
  warning 4144 at the lines marked so and at no other.  The choice itself is
  Delphi's. }
type
  TWriter = class
    procedure Put(X: Single); overload;
    procedure Put(X: Double); overload;
  end;
function Scale(const X: Single; const P: Integer): Single; overload; begin Result := X * P; end;
function Scale(const X: Double; const P: Integer): Double; overload; begin Result := X * P; end;
function Raised(const X, Y: Single): Single; overload; begin Result := X * Y; end;
function Raised(const X, Y: Double): Double; overload; begin Result := X * Y; end;
function Whole(X: Integer): Integer; overload; begin Result := X; end;
function Whole(X: Single): Single; overload; begin Result := X; end;
function Whole(X: Double): Double; overload; begin Result := X; end;
function Only(X: Single): Single; overload; begin Result := X; end;
function Only(const X: string): Single; overload; begin Result := 0; end;
function Pick(X: Single; const S: string): Single; overload; begin Result := X; end;
function Pick(X: Double; I: Integer): Double; overload; begin Result := X; end;
procedure TWriter.Put(X: Single); begin end;
procedure TWriter.Put(X: Double); begin end;
var
  I: Integer; B: Byte; L: Int64; S: Single; D: Double; W: TWriter;
begin
  I := 3; B := 4; L := 5; S := 1; W := TWriter.Create;
  D := Scale(1, 1015);  // warned
  D := Scale(I, 2);  // warned
  D := Scale(B + 1, 2);  // warned
  D := Raised(10, 12);  // warned
  D := Raised(I, I);  // warned
  W.Put(1);  // warned
  D := Scale(1.0, 1015);
  D := Scale(Double(1), 1015);
  D := Scale(L, 2);
  D := Scale(S, 2);
  D := Raised(S, 2);
  D := Raised(2, S);
  D := Raised(D, 2);
  D := Raised(2, 0.5);
  D := Whole(1);
  D := Only(1);
  D := Pick(1, 'x');
  W.Put(S); W.Put(D);
  {$WARN INTEGER_TO_SINGLE_OVERLOAD OFF}
  W.Put(1);
  {$WARN INTEGER_TO_SINGLE_OVERLOAD ON}
  W.Put(2);  // warned
  W.Free;
  WriteLn('INTEGER_TO_SINGLE_OK');
end.
