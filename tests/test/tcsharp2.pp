{ comparing records, caller information, indexes from the end and slices }
{$mode unleashed}
program tcsharp2;
uses ucapture, SysUtils, Generics.Collections;
type
  TPt = record X, Y: Integer; S: string; F: array[0..2] of Byte; D: TArray<Integer>; end;
  TIn = record P: TPt; W: WideChar; end;
  TObj = class
    FName: string;
    procedure SetName(const V: string);
    property Name: string read FName write SetName;
    class procedure Hit; static;
  end;
  TG<T> = class procedure Run; end;
procedure Log(const M: string; const Who: string = CallerMemberName; const Fi: string = CallerFileName; Line: Integer = CallerLineNumber);
begin Writeln(M, '|', Who, '|', Fi, '|', Line); end;
procedure TObj.SetName(const V: string); begin FName := V; Log('set'); end;
class procedure TObj.Hit => Log('hit');
procedure TG<T>.Run; begin Log('generic'); end;
procedure Outer;
  procedure Inner; begin Log('inner'); end;
begin
  Inner;
  var P: TProc := () => Log('lambda'); P();
  Log('named', Line := 5);
end;
function Nxt(var N: Integer): Integer; begin Inc(N); Result := N; end;
function Arr: TArray<Integer> => [1, 2, 3, 4];
begin
  StartCapture;
  var A, B: TPt; A := Default(TPt); B := A;
  A.S := 'a'; A.S := A.S + 'b'; B.S := 'ab'; A.D := [1,2]; B.D := [1,2];
  Writeln(A = B, A <> B); B.F[2] := 1; Writeln(A = B, A <> B);
  var I, J: TIn; I := Default(TIn); J := Default(TIn); Writeln(I = J); J.P.Y := 2; Writeln(I = J);
  Log('main');
  Outer; TObj.Hit;
  var O := TObj.Create; O.Name := 'x'; O.Free;
  var G := TG<Integer>.Create; G.Run; G.Free;
  var V: TArray<Integer> := [10, 20, 30, 40, 50]; var N := 1;
  Writeln(V[^1], V[^(N + 1)]); V[^1] := 51; Writeln(V[^1]);
  var C := V[1..3]; C[0] := 99; for var K in C do Write(K, ' '); Writeln(V[1]);
  for var K in V[2..] do Write(K, ' '); for var K in V[..1] do Write(K, ' '); for var K in V[^2..^1] do Write(K, ' '); Writeln;
  C := V[Nxt(N)..^1]; for var K in C do Write(K, ' '); Writeln(N);
  C := Arr[1..2]; Writeln(Length(C), C[0]);
  var S := 'hello world'; Writeln(S[2..4], '|', S[..5], '|', S[7..], '|', S[^5..], '|', S[^1], '|', S[^5..^2]);
  var T := S[1..3]; T := T + S[^1]; Writeln(T, Length(S[2..3])); S[^1] := 'D'; Writeln(S);
  var L := TList<Integer>.Create; L.Add(5); L.Add(6); L.Add(7); Writeln(L[^1], L[^3]); L[^1] := 8; Writeln(L[2]); L.Free;
  if 'c' in ['a'..'c'] then Writeln('set'); if #3 in [^C, ^D] then Writeln('ctl');
  CheckCapture(
    'TRUEFALSE'#10 +
    'FALSETRUE'#10 +
    'TRUE'#10 +
    'FALSE'#10 +
    'main|tcsharp2|tcsharp2.pp|35'#10 +
    'inner|Outer|tcsharp2.pp|21'#10 +
    'lambda|Outer|tcsharp2.pp|24'#10 +
    'named|Outer|tcsharp2.pp|5'#10 +
    'hit|Hit|tcsharp2.pp|18'#10 +
    'set|Name|tcsharp2.pp|17'#10 +
    'generic|Run|tcsharp2.pp|19'#10 +
    '5040'#10 +
    '51'#10 +
    '99 30 40 20'#10 +
    '30 40 51 10 20 40 51 '#10 +
    '30 40 51 2'#10 +
    '22'#10 +
    'ell|hello|world|world|d|worl'#10 +
    'held2'#10 +
    'hello worlD'#10 +
    '75'#10 +
    '8'#10 +
    'set'#10 +
    'ctl'#10);
end.
