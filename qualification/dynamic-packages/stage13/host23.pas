program host23;

{$mode delphi}

uses
  SysUtils,
  Classes,
  TypInfo,
  GenBox,
  { ImplPkg before UsePkg among the packages, as rtl before vclctrls: the symbols are looked for there first }
  ImplUnit,
  UseUnit;

var
  Holder: THolder;
  Own: TBox<TNotifyEvent>;
  Pair: TBox<TNotifyEvent>.TPair;
  Total, Copied: Integer;
begin
  Holder := THolder.Create;
  Own := TBox<TNotifyEvent>.Create;
  try
    { UseUnit's specializations. The program names no TArray<TNotifyEvent>, TArray<TGetStrProc> or
      TFilter<TComponent> of its own: the array a method returns, the inline Clear, a field's length and
      TypeInfo of a field refer to the RTTI of those the class and THolder were compiled with. }
    Holder.Changes.Add(Holder.Changed);
    Own.Add(Holder.Changed);
    Own.Add(Holder.Changed);
    Listen(Holder.Changed);
    Own.ToArray[0](nil);
    Copied := Length(Own.ToArray);
    Pair := Own.Ends;
    Pair.Last(nil);
    Total := Notify(nil);
    SetLength(Holder.Procs, 3);
    Holder.Changes.Clear;
    WriteLn(Total, ' ', Holder.Seen, ' ', Own.Count, ' ', Copied, ' ', Names + Length(Holder.Procs), ' ',
      Holder.Changes.Count, ' ', TBox<TNotifyEvent>.Made, ' ', PTypeInfo(TypeInfo(Holder.Filter))^.Kind = tkMethod);
  finally
    Own.Free;
    Holder.Free;
  end;
  WriteLn('host23 ok');
end.
