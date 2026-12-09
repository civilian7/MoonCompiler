unit FormReg;

{$mode delphi}

{ what lumi build makes and adds with -Fa: the package's form classes, found by name }

interface

implementation

uses
  Classes, FormUnit;

initialization
  RegisterClass(TOrderForm);

end.
