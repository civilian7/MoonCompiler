{$mode unleashed}
program tgenericinterp1;
{ an interpolated string with formats in the body of a generic }
uses sysutils;
type TG<T> = class class function S(X: T): string; end;
class function TG<T>.S(X: T): string;
begin Exit($'<{X:0.00}|{1:5}>'); end;
begin
  DefaultFormatSettings.DecimalSeparator := '.';
  if TG<Double>.S(2.5) <> '<2.50|    1>' then begin writeln(TG<Double>.S(2.5)); Halt(1); end;
end.
