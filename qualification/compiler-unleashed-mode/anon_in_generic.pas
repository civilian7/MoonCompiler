program anon_in_generic;

{ An anonymous function inside a generic method that specializes a generic
  (Start<T>(function ... end) in Run<T>): the specialization looked only at
  the anonymous function itself, which is not generic, and stopped with
  internal error 2014050901. It goes into the enclosing generic routine. }
{$mode unleashed}

uses
  SysUtils;

type
  TPrep = reference to function(var A: TArray<string>): Boolean;

  TRunner = class
    class function Start<T>(const P: TPrep): T; static;
    class function Run<T>(const Args: TArray<string>): T; static;
  end;

class function TRunner.Start<T>(const P: TPrep): T;
var
  A: TArray<string>;
begin
  A := nil;
  P(A);
  Write(Length(A), ' ');
  Result := Default(T);
end;

class function TRunner.Run<T>(const Args: TArray<string>): T;
begin
  var LArgs := Args;
  Result := Start<T>(
    function(var A: TArray<string>): Boolean
    begin
      A := LArgs;
      Result := True;
    end);
end;

begin
  WriteLn(TRunner.Run<Integer>(['x', 'y']));
end.