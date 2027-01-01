{ expression bodies, several types in an exception handler }
{$mode unleashed}
program tcsharp1;
uses ucapture, SysUtils, Classes;
type
  TP = class
    FPrice, FQty: Integer;
    function Total: Integer;
    procedure Add(N: Integer);
    class function Make(P: Integer): TP; static;
    constructor Create;
    function Run(F: TFunc<Integer, Integer>): Integer;
  end;
  TB<T> = class
    FV: T;
    function Get: T;
    procedure SetIt(const V: T);
  end;
function TP.Total: Integer => FPrice * FQty;
procedure TP.Add(N: Integer) => Inc(FQty, N);
class function TP.Make(P: Integer): TP => TP.Create;
constructor TP.Create => FPrice := 7;
function TP.Run(F: TFunc<Integer, Integer>): Integer => F(FPrice);
function TB<T>.Get: T => FV;
procedure TB<T>.SetIt(const V: T) => FV := V;
function Sq(X: Integer): Integer => X * X;
function Name(X: Integer): string => X > 1 ? 'many' : 'one';
function Mk(N: Integer): TFunc<Integer, Integer> => X => X + N;
procedure Blk(X: Integer) => { Write('blk '); Writeln(X); };
operator *(const A: string; N: Integer): string => StringOfChar(A[1], N);
function Big<T>(A, B: T): T => if A > B then A else B;
type E1 = class(Exception); E2 = class(E1); E3 = class(Exception); E4 = class(Exception);
function T1(C: ExceptClass): string;
begin
  Result := 'none';
  try
    try
      raise C.Create('m' + C.ClassName);
    except
      on E1, E3 do Result := 'E1/E3';
    end;
  except
    on E: E4, EAbort do Result := 'outer ' + E.Message;
    on E: EConvertError when E.Message <> '' do Result := 'conv';
  end;
end;
function Boom(C: ExceptClass): string => raise C.Create('x');
function Bom2(C: ExceptClass): string; begin raise C.Create('x'); end;
function T2(C: ExceptClass): string => try Bom2(C) except on E1, E4 do 'a'; on E: EAbort do 'b' + E.Message; else 'other';
begin
  StartCapture;
  var P := TP.Make(1); P.Add(3); Writeln(P.Total, ' ', P.Run(X => X + 1)); P.Free;
  var B := TB<string>.Create; B.SetIt('hey'); Writeln(B.Get); B.Free;
  Writeln(Sq(5), Name(2), Mk(4)(5), ' ', 'ab' * 3, ' ', Big<Integer>(3, 9)); Blk(4);
  Writeln(T1(E1), ' ', T1(E2), ' ', T1(E3), ' ', T1(E4), ' ', T1(EAbort), ' ', T1(EConvertError));
  Writeln(T2(E1), T2(E4), T2(EAbort), T2(EConvertError));
  try T1(EInOutError) except on E: Exception do Writeln('through ', E.Message) end;
  CheckCapture(
    '21 8'#10 +
    'hey'#10 +
    '25many9 aaa 9'#10 +
    'blk 4'#10 +
    'E1/E3 E1/E3 E1/E3 outer mE4 outer mEAbort conv'#10 +
    'aabxother'#10 +
    'through mEInOutError'#10);
end.
