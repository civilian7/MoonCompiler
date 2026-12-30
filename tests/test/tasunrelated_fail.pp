{ %fail }
{ outside a specialization "as" with an unrelated class is an error, also in the text of a generic }
{$ifdef fpc}{$mode unleashed}{$endif}
program tasunrelated_fail;
type
  TFoo = class end;
  TBar = class end;
  TG<T> = class procedure P; end;
procedure TG<T>.P;
begin
  (TFoo.Create as TBar).Free;
end;
begin
  TG<Byte>.Create.P;
end.
