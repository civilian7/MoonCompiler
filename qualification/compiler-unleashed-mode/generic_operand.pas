program generic_operand;
{$ifdef FPC}{$mode unleashed}{$endif}
{$APPTYPE CONSOLE}

type
  TInfo<T> = class
  const
    Limit = 5;
    class function Size: Integer; static;
  end;
  TPair<K, V> = class
  const
    Limit = 5;
  end;

class function TInfo<T>.Size: Integer;
begin
  Result := SizeOf(T);
end;

var
  A: Integer;
begin
  A := 5;
  Writeln(A = TInfo<Integer>.Limit, ' ', A <> TInfo<Integer>.Limit - TInfo<Byte>.Limit, ' ',
    A > TInfo<Integer>.Size, ' ', A >= TInfo<TInfo<Byte>>.Size * 2 + 1, ' ', A <= TInfo<Integer>.Size, ' ',
    A = TPair<Integer, Byte>.Limit);
  Writeln(A < TInfo<Integer>.Size, ' ', A < TInfo<Integer>.Size * 3, ' ', TInfo<Integer>.Size < A, ' ',
    TInfo<Integer>.Size = TInfo<Cardinal>.Size, ' ', (A < TInfo<Integer>.Size) = (A > TInfo<Integer>.Size * 3));
  Writeln(-TInfo<Integer>.Size, ' ', +TInfo<Integer>.Size, ' ', not TInfo<Integer>.Size, ' ',
    -TInfo<Integer>.Size * -TInfo<Integer>.Limit, ' ', A + TInfo<Integer>.Size * 2, ' ',
    A + TInfo<Integer>.Size * TInfo<Word>.Size - 1, ' ', A * TInfo<Integer>.Size + 1);
end.
