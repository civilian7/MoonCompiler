program generic_pointer_field;

{ Pointers in the fields of generic types: to a type parameter and to a nested
  type ("Forward type not resolved"), and to a type of the unit when the
  specialization is made outside a type section ("not completely defined"). }
{$ifdef FPC}{$mode unleashed}{$endif}
{$APPTYPE CONSOLE}

type
  TTable<K, V> = record
  type
    PItem = ^TItem;
    TItem = record
      Key: K;
      Val: V;
      Next: PItem;
      ToKey: ^K;
    end;
  var
    Head: PItem;
    First: ^TItem;
    Fix: array[0..2] of ^V;
    procedure Add(const A: K; const B: V);
  end;

  TBox<T> = class;

  THolder = record
    A: ^TBox<Byte>;
  end;

  PElement = ^TElement;

  TElement = record
    A, B: Byte;
  end;

  TBox<T> = class
    P: ^TElement;
    I: ^Integer;
    V: T;
    Q: ^T;
    O: TBox<Word>;
    function Sum: Integer;
  end;

  TVariant<A, B> = record
    P: ^A;
    Q: ^B;
    case Integer of
      0: (R: ^A);
      1: (S: ^B);
  end;

  TPointers<T> = array of ^TElement;

procedure TTable<K, V>.Add(const A: K; const B: V);
var
  N: PItem;
  L: ^V;
begin
  New(N);
  N^.Key := A;
  N^.Val := B;
  N^.ToKey := @N^.Key;
  N^.Next := Head;
  Head := N;
  First := N;
  L := @N^.Val;
  Fix[1] := @N^.Val;
  Write(SizeOf(L^), SizeOf(Fix[1]^), ' ');
end;

function TBox<T>.Sum: Integer;
begin
  Result := P^.A + P^.B + I^;
end;

var
  T: TTable<string, Word>;
  H: THolder;
  B: TBox<Byte>;
  M: TVariant<Char, string>;
  E: TElement;
  I: Integer;
  C: Char;
  S: string;

procedure InBody;
var
  L: TBox<Char>;
  A: TPointers<Char>;
begin
  L := TBox<Char>.Create;
  L.P := @E;
  L.V := 'l';
  L.Q := @L.V;
  SetLength(A, 1);
  A[0] := @E;
  Writeln(L.P^.B, L.Q^, A[0]^.A, SizeOf(L.Q^));
end;

begin
  T.Add('a', 1);
  T.Add('b', 700);
  Writeln(T.First^.Key, T.Fix[1]^, T.First^.Next^.ToKey^, SizeOf(T.First^));

  E.A := 1;
  E.B := 2;
  I := 40;
  B := TBox<Byte>.Create;
  B.P := @E;
  B.I := @I;
  B.V := 9;
  B.Q := @B.V;
  B.O := TBox<Word>.Create;
  B.O.P := @E;
  H.A := @B;
  Writeln(B.Sum, ' ', H.A^.Q^, B.O.P^.B, SizeOf(B.O.Q^), SizeOf(B.P^));

  C := 'c';
  S := 'dd';
  M.P := @C;
  M.Q := @S;
  M.R := @C;
  Writeln(M.P^, M.Q^, M.R^);
  InBody;
end.
