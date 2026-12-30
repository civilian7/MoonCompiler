{ In a generic, "as" and "is" with a type argument are answered at run time: a specialization with a class that is not
  related to the operand compiles, as in Delphi. }
{$ifdef fpc}{$mode unleashed}{$endif}
program tgenasunrelated;
{$ifdef mswindows}{$apptype console}{$endif}

uses
  sysutils;

type
  TFoo = class end;
  TBar = class end;
  TMaker<T: class> = class
    class function Make: T; static;
    class function Fits: Boolean; static;
  end;
  TAny = class
    class function Make<T: class>: T; static;
  end;

class function TMaker<T>.Make: T;
begin
  var Foo := TFoo.Create;
  try
    Result := Foo as T;
  except
    Foo.Free;
    raise;
  end;
end;

class function TMaker<T>.Fits: Boolean;
begin
  var Foo := TFoo.Create;
  Result := Foo is T;
  Foo.Free;
end;

class function TAny.Make<T>: T;
begin
  Result := TFoo.Create as T;
end;

procedure Refused(AWork: TProcedure; ACode: Integer);
begin
  try
    AWork();
  except
    on EInvalidCast do
      Exit;
  end;
  Halt(ACode);
end;

procedure MakeBar; begin TMaker<TBar>.Make; end;
procedure MakeAnyBar; begin TAny.Make<TBar>; end;

begin
  if TMaker<TFoo>.Make.ClassType <> TFoo then Halt(1);
  if TAny.Make<TFoo>.ClassType <> TFoo then Halt(2);
  if not TMaker<TFoo>.Fits or TMaker<TBar>.Fits then Halt(3);
  Refused(@MakeBar, 4);
  Refused(@MakeAnyBar, 5);
  WriteLn('ok');
end.
