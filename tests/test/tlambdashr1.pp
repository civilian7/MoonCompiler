{ nested type arguments in a lambda: >> closes two }
{$mode unleashed}
program tlambdashr1;
uses ucapture, SysUtils, Generics.Collections;
type
  TG<T> = class
    procedure Run(F: TProc);
    procedure Go;
  end;
procedure P(F: TProc); begin F end;
procedure TG<T>.Run(F: TProc) => F();
procedure TG<T>.Go;
begin
  Run(() => { var L: TList<TList<T>> := TList<TList<T>>.Create; Writeln(L.Count, 64 >> 2, 64 shr 3); L.Free; });
end;
begin
  StartCapture;
  P(() => { var L: TList<TList<Integer>> := nil; L.Free; Writeln(256 >> 4); });
  P(() => begin var L: TList<TList<Integer>> := TList<TList<Integer>>.Create; Writeln(L.ClassName); L.Free; end);
  P(() => { var L := TList<TList<TList<Integer>>>.Create; Writeln(L.ClassName); L.Free; var A: array[0..16 shr 2] of Integer; Writeln(Length(A)); });
  var F: TFunc<Integer, TList<TList<Integer>>> := X => TList<TList<Integer>>.Create;
  var R := F(1); Writeln(R.Count); R.Free;
  var A := 64; var S := 2;
  P(() => Writeln(A >> S, ' ', (A >> 1) >> S));
  var G := TG<string>.Create; G.Go; G.Free;
  CheckCapture(
    '16'#10 +
    'TList<Generics.Collections.TList<System.LongInt>>'#10 +
    'TList<Generics.Collections.TList<Generics.Collections.TList<System.LongInt>>>'#10 +
    '5'#10 +
    '0'#10 +
    '16 8'#10 +
    '0168'#10);
end.
