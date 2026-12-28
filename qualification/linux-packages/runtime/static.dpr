program static;

{ a program that is not linked with the RTL package cannot load packages }

{$mode delphi}

uses
  cthreads, SysUtils;

begin
  try
    LoadPackage('libapipkg.so');
    WriteLn('loaded');
  except
    on E: EPackageError do
      WriteLn(E.Message);
  end;
end.
