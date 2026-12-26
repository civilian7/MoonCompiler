program generic_nested_enum_reject;
{$ifdef FPC}{$mode unleashed}{$endif}
{$APPTYPE CONSOLE}

type
  TBox<T> = class
  type
    TColor = (Red, Green);
  {$SCOPEDENUMS ON}
    TScoped = (One, Two);
  {$SCOPEDENUMS OFF}
    TItem = class
      V: T;
    end;
    TPart = record
      V: T;
    end;
  end;

var
  I: TBox<Integer>.TColor;
  S: TBox<string>.TColor;
  L: TBox<Integer>.TScoped;
  IntItem: TBox<Integer>.TItem;
  StrItem: TBox<string>.TItem;
  IntPart: TBox<Integer>.TPart;
  StrPart: TBox<string>.TPart;
begin
  I := S;
  L := TBox<Integer>.One;
  IntItem := StrItem;
  IntPart := StrPart;
end.
