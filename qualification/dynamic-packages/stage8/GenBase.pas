unit GenBase;

{$mode delphi}
{$modeswitch functionreferences}
{$modeswitch anonymousfunctions}

{ A generic class whose method takes TProc<T> (System.DictionaryExt's TInterfacedSet<T>.ForEach). }

interface

uses
  SysUtils;

type
  TBox<T> = class
  private
    FItems: array of T;
  public
    procedure Add(const AItem: T);
    procedure Each(const AProc: TProc<T>);
  end;

implementation

procedure TBox<T>.Add(const AItem: T);
begin
  SetLength(FItems, Length(FItems) + 1);
  FItems[High(FItems)] := AItem;
end;

procedure TBox<T>.Each(const AProc: TProc<T>);
var
  Item: T;
begin
  for Item in FItems do
    AProc(Item);
end;

end.
