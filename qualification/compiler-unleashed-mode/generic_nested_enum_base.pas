unit generic_nested_enum_base;
{$ifdef FPC}{$mode unleashed}{$endif}

interface

type
  TOwner<T> = class
  type
    TState = (stNew, stOpen, stDone);
    TStates = set of TState;
    TInner = class
    type
      TDeep = (dpOne, dpTwo);
    var
      Deep: TDeep;
    end;
  var
    State: TState;
    States: TStates;
    Inner: TInner;
    procedure Next(var S: TState);
  end;

implementation

procedure TOwner<T>.Next(var S: TState);
begin
  S := Succ(S);
  States := [stNew, S];
end;

end.
