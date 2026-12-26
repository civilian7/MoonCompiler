program generic_nested_generic;
{$ifdef FPC}{$mode unleashed}{$endif}
{$APPTYPE CONSOLE}

type
  TOut<K> = class
  type
    TNode<T> = class
      V: T;
      O: K;
      class var Count: Integer;
      constructor Create(const A: T; const B: K);
      function Both: string; virtual;
      class function Id: Integer; static;
    end;
    TRec<T> = record
      A: T;
      B: K;
      function Size: Integer;
    end;
    TBase<T> = class
      V: T;
    end;
    TSub = class(TNode<Byte>)
      function Both: string; override;
    end;
    TOwn = class(TBase<TOwn>)
      W: K;
    end;
    TCall<T> = function(const A: K): T;
    TRow<T> = array of T;
  var
    F: TSub;
    R: TRec<string>;
    Own: TOwn;
    function Make: TNode<K>;
    function Fill(const A: K; F: TCall<Char>): TRow<Char>;
  end;
  TRecOut<K> = record
  type
    TMid = class
    type
      TLow<T: record> = class
        W: K;
        function Total(A: T): string;
        class function SizeOfOne<Q>(const X: Q): Integer; static;
      end;
    end;
    class function Go: string; static;
  end;

constructor TOut<K>.TNode<T>.Create(const A: T; const B: K);
begin
  V := A;
  O := B;
  Inc(Count);
end;

function TOut<K>.TNode<T>.Both: string;
begin
  Result := 'node';
end;

class function TOut<K>.TNode<T>.Id: Integer;
begin
  Result := SizeOf(T) * 100 + SizeOf(K);
end;

function TOut<K>.TRec<T>.Size: Integer;
begin
  Result := SizeOf(A) * 10 + SizeOf(B);
end;

function TOut<K>.TSub.Both: string;
begin
  Result := 'sub+' + inherited Both;
end;

function TOut<K>.Make: TNode<K>;
begin
  Result := TNode<K>.Create(Default(K), Default(K));
  F := TSub.Create(3, Result.O);
  Own := TOwn.Create;
  Own.V := Own;
end;

function TOut<K>.Fill(const A: K; F: TCall<Char>): TRow<Char>;
begin
  SetLength(Result, 2);
  Result[1] := F(A);
end;

function TRecOut<K>.TMid.TLow<T>.Total(A: T): string;
begin
  Str(SizeOf(A) + SizeOf(W) + SizeOfOne<K>(W), Result);
end;

class function TRecOut<K>.TMid.TLow<T>.SizeOfOne<Q>(const X: Q): Integer;
begin
  Result := SizeOf(X) * 100;
end;

class function TRecOut<K>.Go: string;
begin
  Result := TMid.TLow<Integer>.Create.Total(1);
end;

function Letter(const A: Integer): Char;
begin
  Result := Chr(64 + A);
end;

var
  X: TOut<Integer>;
  Y: TOut<string>;
  N: TOut<Integer>.TNode<Integer>;
  M: TOut<string>.TNode<Char>;
  Q: TOut<Int64>.TRec<Byte>;
begin
  X := TOut<Integer>.Create;
  Y := TOut<string>.Create;
  N := X.Make;
  N.O := 5;
  M := TOut<string>.TNode<Char>.Create('x', 'yy');
  Writeln(N.V, N.O, N.Both, X.F.Both, X.F.V, X.F.O, M.V, M.O, M.Id, ' ', N.Id, ' ', X.F.Id);
  X.R.A := 'q';
  X.R.B := 8;
  X.Own.W := 6;
  Writeln(X.R.A, X.R.B, X.R.Size, ' ', Q.Size, ' ', X.Own.V.W, ' ', TOut<Integer>.TNode<Byte>.Count,
    TOut<Integer>.TNode<Integer>.Count, TOut<string>.TNode<Char>.Count, TOut<Int64>.TNode<Char>.Count);
  Y.Make;
  Writeln(Y.F.Both, Y.F.O = '', M.Count, ' ', X.Fill(2, @Letter)[1]);
  Writeln(TRecOut<Integer>.Go, ' ', TRecOut<Byte>.Go, ' ', TRecOut<Int64>.TMid.TLow<Byte>.Create.Total(3));
end.
