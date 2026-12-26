program generic_method_own_type_body;
{ The body of a generic method of a generic record or class names its own type,
  with the parameter of the type and with the method's own. }
{$mode unleashed}
type
  TItem = class
    Name: string;
    constructor Create(const AName: string); virtual;
  end;
  TItemClass = class of TItem;
  TOwner = class(TItem) end;
  TLeaf = class(TOwner) end;

  TFluent<T: TItem> = record
  private
    FControl: T;
  public
    function Add<C: TItem>(const AName: string): TFluent<C>;
    function Put<C: TItem>(const AName: string): TFluent<T>;
    function Turn<C: TItem>(const ASource: TFluent<C>): TFluent<C>;
    property Control: T read FControl;
  end;

  TUI = record
    class function Add<T: TItem>(AParent: TOwner; const AName: string): TFluent<T>; static;
  end;

  TBox<T: class> = class
    Value: T;
    Next: TBox<T>;
    function Same<C: class>(ACount: Integer): TBox<T>;
    function Wrap<C: class>(AValue: C): TBox<C>;
  end;

constructor TItem.Create(const AName: string);
begin
  Name := AName;
end;

function TFluent<T>.Add<C>(const AName: string): TFluent<C>;
begin
  var Parent: TOwner := TItem(FControl) as TOwner;
  Result := TUI.Add<C>(Parent, AName);
end;

function TFluent<T>.Put<C>(const AName: string): TFluent<T>;
begin
  var Child := TUI.Add<C>(TItem(FControl) as TOwner, AName);
  WriteLn(Child.Control.Name, ' ', Child.Control.ClassName);
  var Me: TFluent<T> := Self;
  Result := Me;
end;

function TFluent<T>.Turn<C>(const ASource: TFluent<C>): TFluent<C>;
var
  First: TFluent<C>;
begin
  First := ASource;
  var Second: TFluent<C> := First;
  Result := Second;
  Second := Result;
  Second.FControl.Name := Second.FControl.Name + '!';
end;

class function TUI.Add<T>(AParent: TOwner; const AName: string): TFluent<T>;
begin
  Result.FControl := T(TItemClass(T).Create(AParent.Name + '/' + AName));
end;

function TBox<T>.Same<C>(ACount: Integer): TBox<T>;
var
  Last: TBox<T>;
begin
  Last := Self;
  for var I := 1 to ACount do
  begin
    var Fresh: TBox<T> := TBox<T>.Create;
    Fresh.Value := Value;
    Fresh.Next := Last;
    Last := Fresh;
  end;
  Result := Last;
end;

function TBox<T>.Wrap<C>(AValue: C): TBox<C>;
begin
  var Fresh := TBox<C>.Create;
  Fresh.Value := AValue;
  Fresh.Next := TBox<C>.Create;
  Result := Fresh;
end;

begin
  var Root: TFluent<TOwner>;
  Root.FControl := TOwner.Create('root');
  var Leaf := Root.Add<TLeaf>('leaf');
  WriteLn(Leaf.Control.Name, ' ', Leaf.Control.ClassName);
  WriteLn(Root.Put<TItem>('item').Control.Name);
  WriteLn(Root.Turn<TLeaf>(Leaf).Control.Name);
  var Box := TBox<TOwner>.Create;
  Box.Value := Root.Control;
  WriteLn(Box.Same<TObject>(2).Next.Next = Box, ' ', Box.Same<TObject>(1).Value.Name);
  var Wrapped := Box.Wrap<TLeaf>(Leaf.Control);
  WriteLn(Wrapped.Value.Name, ' ', Wrapped.Next.Value = nil);
end.
