unit FormUnit;

{$mode delphi}

interface

uses
  Classes;

type
  { a form of a business package: its text is the resource the R directive below links into the package }
  TOrderForm = class(TComponent)
  end;

implementation

{$R *.form}

end.
