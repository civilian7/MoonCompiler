unit UseUnit;

{$mode delphi}
{$modeswitch functionreferences}

{ TProc<TObject> in the interface of a unit of a package above SpecPkg (Vcl.Commands' OnExecuteSender over
  System.Value): a program reuses this specialization; its RTTI is then looked for in the packages in order and
  SpecPkg's unit, which has it among its public symbols, is taken - SpecPkg must export it. }

interface

uses
  SysUtils,
  SpecUnit;

type
  TItemProcs = array of TProc<TObject>;

var
  ItemProcs: TItemProcs;

function Items: Integer;

implementation

function Items: Integer;
begin
  Result := CountItems;
end;

end.
