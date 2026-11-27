program generic_method_tarray;

{ Generics.Collections declares a non-generic TArray record beside System's
  TArray<T>. After any generic method, TArray<...> stopped parsing as a
  specialization: popping the method's parameter table dropped the empty
  "this name has a generic" marker list of TARRAY (symdef remove_generics). }
{$mode unleashed}

uses
  SysUtils, Generics.Collections;

type
  TConvert = class
    class function Pick<T>(const A, B: T; First: Boolean): T; static;
  end;

  TBatch = class
    class procedure Run(const Callback: TProc<TArray<Integer>>); static;
  end;

class function TConvert.Pick<T>(const A, B: T; First: Boolean): T;
begin
  Result := if First then A else B;
end;

class procedure TBatch.Run(const Callback: TProc<TArray<Integer>>);
begin
  Callback([1, 2, 3]);
end;

var
  Rows: TArray<TArray<string>>;
begin
  TBatch.Run(procedure(Items: TArray<Integer>) begin Write(Length(Items), ' '); end);
  Rows := [['a', 'b']];
  WriteLn(TConvert.Pick<Integer>(7, 8, True), ' ', Length(Rows[0]));
end.