{$mode unleashed}
{$modeswitch classicprocvars}
{ NameOf gives the last name as it is declared }
program tnameof1;

uses
  SysUtils, Classes;

type
  TColor = (clRed, clGreen);
  TOrder = class
  private
    FTotal: Integer;
  public
    Customer: TStringList;
    property Total: Integer read FTotal;
    procedure Save(ATarget: TObject);
  end;
  TPair<K, V> = class
    Key: K;
  end;

const
  TotalName = NameOf(TOrder.Total);

var
  Order: TOrder;

procedure Check(ACode: Integer; AOk: Boolean);
begin
  if not AOk then
  begin
    WriteLn('failed ', ACode);
    Halt(ACode);
  end;
end;

procedure TOrder.Save(ATarget: TObject);
begin
  Check(1, NameOf(atarget) = 'ATarget');
  Check(2, NameOf(FTotal) = 'FTotal');
  Check(3, NameOf(Save) = 'Save');
end;

procedure Own;

  function NameOf(X: Integer): string;
  begin
    Result := 'own';
  end;

begin
  Check(10, NameOf(3) = 'own');
end;

begin
  Order := TOrder.Create;
  Order.Save(nil);
  Order.Free;
  Check(4, TotalName = 'Total');
  Check(5, NameOf(order.customer.COUNT) = 'Count');
  Check(6, NameOf(TColor.clred) = 'clRed');
  Check(7, NameOf(clGreen) = 'clGreen');
  Check(8, NameOf(SysUtils.IntToStr) = 'IntToStr');
  Check(9, NameOf(TPair<Integer, string>) = 'TPair');
  Check(11, NameOf(TPair<Integer, string>.Key) = 'Key');
  Check(12, NameOf(TOrder) + '.' + NameOf(TOrder.Save) = 'TOrder.Save');
  Own;
end.
