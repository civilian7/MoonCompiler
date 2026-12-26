program generic_nested_generic_reject;
{$ifdef FPC}{$mode unleashed}{$endif}
{$APPTYPE CONSOLE}

type
  TOut<K> = class
  type
    TNode<T> = class
      V: T;
    end;
    TRef<T: class> = class
      V: T;
    end;
    TOpen<T> = class
      function Get: T;
    end;
  end;

var
  A: TOut<Integer>.TNode<Byte>;
  B: TOut<string>.TNode<Byte>;
  C: TOut<Integer>.TRef<Byte>;
  D: TOut<Integer>.TOpen<Byte>;
begin
  A := B;
end.
