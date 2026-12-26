unit generic_nested_generic_base;
{$ifdef FPC}{$mode unleashed}{$endif}

interface

uses
  Generics.Collections, generic_nested_generic_tools;

const
  Secret = 'base';

type
  TMap<K> = class
  public type
    TPair<V> = record
      Key: K;
      Val: V;
      function Text: string;
    end;
    INode<V> = interface
      function Get: V;
      function Key: K;
    end;
    TNode<V> = class(TInterfacedObject, INode<V>)
    strict private
      FV: V;
    private
      FK: K;
    public type
      TKind = (kOne, kTwo);
      TDeep<D> = class
        FN: V;
        FK: K;
        X: D;
        P: TPair<D>;
        constructor Create(const AK: K; const AV: V);
        function Dig: string;
      end;
    public
      Kind: TKind;
      constructor Create(const AK: K; const AV: V);
      function Get: V; virtual;
      function Key: K;
    end;
    TBag<V> = class(TList<TPair<V>>)
      procedure Put(const AK: K; const AV: V);
    end;
    TChain<T: class> = class
      Item: T;
      Next: TChain<T>;
    end;
    TFn<V> = reference to function(const AK: K): V;
  public
    Bag: TBag<string>;
    Root: INode<K>;
    constructor Create;
    function MakeNode(const AK: K): TNode<string>;
    function Apply(const AK: K; const F: TFn<Integer>): Integer;
  end;

implementation

constructor TMap<K>.Create;
begin
  Bag := TBag<string>.Create;
  Root := TNode<K>.Create(Default(K), Default(K));
end;

function TMap<K>.MakeNode(const AK: K): TNode<string>;
begin
  Result := TNode<string>.Create(AK, 'made');
  Result.Kind := TNode<string>.TKind.kTwo;
  Bag.Put(AK, 'bagged');
end;

function TMap<K>.Apply(const AK: K; const F: TFn<Integer>): Integer;
begin
  Result := F(AK);
end;

function TMap<K>.TPair<V>.Text: string;
var
  H: THolder;
begin
  H.V := SizeOf(V);
  Str(H.V, Result);
  Result := Mark(Secret + Result);
end;

constructor TMap<K>.TNode<V>.Create(const AK: K; const AV: V);
begin
  inherited Create;
  FK := AK;
  FV := AV;
end;

function TMap<K>.TNode<V>.Get: V;
begin
  Result := FV;
end;

function TMap<K>.TNode<V>.Key: K;
begin
  Result := FK;
end;

constructor TMap<K>.TNode<V>.TDeep<D>.Create(const AK: K; const AV: V);
begin
  FK := AK;
  FN := AV;
end;

function TMap<K>.TNode<V>.TDeep<D>.Dig: string;
begin
  P.Val := X;
  P.Key := FK;
  Result := Mark('dig') + P.Text;
end;

procedure TMap<K>.TBag<V>.Put(const AK: K; const AV: V);
var
  P: TPair<V>;
begin
  P.Key := AK;
  P.Val := AV;
  Add(P);
end;

end.
