unit ImplUnit;

{$mode unleashed}

{ Specializations that are not classes, records or interfaces, made only in the implementation
  (System.Holiday): a dynamic array of a method pointer as a unit level variable (TArray<TNotifyEvent>), one
  made for an inline variable alone (TArray<TGetStrProc>), a procedural type (TFilter<TComponent>); and a
  generic class (TBox<TNotifyEvent>). A program that reuses a specialization of a package above this one
  looks for their RTTI in the packages in order and finds this unit, which has them among its public symbols:
  ImplPkg must export them - the build tool refused the program (lumi LUMI0011), or it did not start. }

interface

uses
  Classes;

procedure Listen(const AHandler: TNotifyEvent);
function Notify(ASender: TObject): Integer;
function Names: Integer;

implementation

uses
  GenBox;

var
  Listeners: TArray<TNotifyEvent>;
  Boxed: TBox<TNotifyEvent>;
  Filters: array of TFilter<TComponent>;

procedure Listen(const AHandler: TNotifyEvent);
begin
  SetLength(Listeners, Length(Listeners) + 1);
  Listeners[High(Listeners)] := AHandler;
  if Boxed = nil then
    Boxed := TBox<TNotifyEvent>.Create;
  Boxed.Add(AHandler);
  SetLength(Filters, Boxed.Count);
end;

function Notify(ASender: TObject): Integer;
begin
  var LCopy: TArray<TNotifyEvent> := [];
  LCopy := Copy(Listeners);
  for var I := 0 to High(LCopy) do
    LCopy[I](ASender);
  Result := Length(LCopy) + Boxed.Count + Length(Boxed.ToArray) + Length(Filters);
end;

function Names: Integer;
begin
  var LProcs: TArray<TGetStrProc> := [];
  SetLength(LProcs, 2);
  LProcs[0] := nil;
  Result := Length(LProcs);
end;

finalization
  Boxed.Free;
end.
