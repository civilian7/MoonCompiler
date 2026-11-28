program generic_method_own_param;

{ A generic record's generic method that returns the record specialized with
  its own type parameter (SC's fluent builder): Add<C: TComponent>: TFluent<C>.
  The declaration names C before its constraint is applied, and the
  implementation header repeats TFluent<C> with its own C. }
{$mode unleashed}

uses
  Classes;

type
  TFluent<T: TComponent> = record
  private
    FItem: T;
  public
    function Name(const AValue: string): TFluent<T>;
    function Add<C: TComponent>: TFluent<C>;
  end;

function TFluent<T>.Name(const AValue: string): TFluent<T>;
begin
  FItem.Name := AValue;
  Result := Self;
end;

function TFluent<T>.Add<C>: TFluent<C>;
begin
  Result.FItem := C.Create(FItem);
end;

begin
  var Root: TFluent<TComponent>;
  Root.FItem := TComponent.Create(nil);
  var Child := Root.Name('root').Add<TDataModule>.Name('child');
  { the result is TFluent<TDataModule>: its item is a TDataModule }
  var Module: TDataModule := Child.FItem;
  WriteLn(Module.Name, ' ', Module.Owner.Name, ' ', Module.ClassName);
  Root.FItem.Free;
end.
