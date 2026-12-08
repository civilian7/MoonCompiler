unit generic_other_unit_base;

{ The generic methods of generic_other_unit, declared in a unit of their own:
  the program specializes them. Delphi mode, as the platform writes them. }
{$mode delphi}

interface

uses
  SysUtils, Classes;

type
  TBox<T> = class
  public
    Func: TFunc<T>;
    Value: T;
    procedure Ask;
  end;

  THost = class
  public
    function Run(const AProc: TProc): Boolean;
    { the method of a specialized class taken as a TProc }
    function ByMethod<T>(const AFunc: TFunc<T>; const ADefault: T): T;
    { an anonymous function in the generic body }
    function ByAnonymous<T>(const AFunc: TFunc<T>; const ADefault: T): T;
  end;

implementation

procedure TBox<T>.Ask;
begin
  Value := Func();
end;

function THost.Run(const AProc: TProc): Boolean;
begin
  AProc();
  Result := True;
end;

function THost.ByMethod<T>(const AFunc: TFunc<T>; const ADefault: T): T;
var
  Box: TBox<T>;
begin
  Result := ADefault;
  Box := TBox<T>.Create;
  try
    Box.Func := AFunc;
    if Run(Box.Ask) then
      Result := Box.Value;
  finally
    Box.Free;
  end;
end;

function THost.ByAnonymous<T>(const AFunc: TFunc<T>; const ADefault: T): T;
var
  Func: TFunc<T>;
  Answer: T;
begin
  Answer := ADefault;
  Func := AFunc;
  Run(procedure
    begin
      Answer := Func();
    end);
  Result := Answer;
end;

end.
