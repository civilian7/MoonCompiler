program generic_constructor_constraint;
{$ifdef FPC}{$mode unleashed}{$endif}
{$APPTYPE CONSOLE}

uses
  Classes;

type
  TCounter = class
    N: Integer;
    constructor Create;
  end;
  TDefault = class
    N: Integer;
    constructor Create(A: Integer = 5);
  end;
  TBase = class(TInterfacedPersistent)
  end;

  TClassMaker<T: class, constructor> = class
    function Make: T;
  end;
  TAnyMaker<T: constructor> = class
    function Make: T;
  end;
  TCounterMaker<T: TCounter, constructor> = class
    function Make: T;
  end;
  TIntfMaker<T: TPersistent, IInterface, constructor> = class
    function Make: T;
  end;
  TReversed<T: constructor, class> = class
    function Make: T;
  end;
  TPair<K; T: IInterface, constructor> = class
    function Make: T;
  end;
  TSets = set of (sOne, sTwo);
  TBox<T: record> = record
    V: T;
  end;
  TTool = class
    class function Make<T: class, constructor>: T; static;
  end;

constructor TCounter.Create;
begin
  N := 42;
end;

constructor TDefault.Create(A: Integer);
begin
  N := A;
end;

function TClassMaker<T>.Make: T;
begin
  Result := T.Create;
end;

function TAnyMaker<T>.Make: T;
begin
  Result := T.Create;
end;

function TCounterMaker<T>.Make: T;
begin
  Result := T.Create;
  Result.N := Result.N + 1;
end;

function TIntfMaker<T>.Make: T;
begin
  Result := T.Create;
end;

function TReversed<T>.Make: T;
begin
  Result := T.Create;
end;

function TPair<K, T>.Make: T;
begin
  Result := T.Create;
end;

class function TTool.Make<T>: T;
begin
  Result := T.Create;
end;

var
  Box: TBox<TSets>;
begin
  Writeln(TClassMaker<TCounter>.Create.Make.N, ' ', TAnyMaker<TCounter>.Create.Make.N, ' ',
    TCounterMaker<TCounter>.Create.Make.N, ' ', TReversed<TCounter>.Create.Make.N, ' ',
    TTool.Make<TCounter>.N);
  Writeln(TIntfMaker<TBase>.Create.Make.ClassName, ' ',
    TPair<Byte, TInterfacedObject>.Create.Make.ClassName);
  Box.V := [sTwo];
  Writeln(TClassMaker<TDefault>.Create.Make.N, ' ', sTwo in Box.V);
end.
