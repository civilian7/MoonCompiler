{$mode unleashed}
{$modeswitch classicprocvars}
{ inline and generic bodies with the null operators and type patterns, for tnullcond6 }
unit uinlnull;

interface

type
  TNode = class
    Name: string;
    Next: TNode;
  end;

function NextName(ANode: TNode): string; inline;
function AsNode(AObject: TObject): string; inline;

type
  TBag<T: class> = class
    Item: T;
    function Kind: string;
    function Other<U: class>: U;
  end;

implementation

function NextName(ANode: TNode): string;
begin
  Result := ANode?.Next?.Name ?? '-';
end;

function AsNode(AObject: TObject): string;
begin
  if AObject is TNode var Node then
    Result := Node.Name
  else
    Result := '?';
end;

function TBag<T>.Kind: string;
begin
  Result := match Item of
    nil: 'nil';
    TNode var Node: Node.Name;
    _: Item?.ClassName;
  end;
end;

function TBag<T>.Other<U>: U;
begin
  Result := if Item is U var Found then Found else nil;
end;

end.
