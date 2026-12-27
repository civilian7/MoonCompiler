program plain24;

{$mode delphi}
{$modeswitch unicodestrings}
{$apptype console}

{ host24's first part without packages: the lines are the same }

uses
  SysUtils,
  TextUnit,
  QuietUnit,
  UserUnit;

{$i hostshow.inc}

begin
  ShowAll;
  WriteLn('plain24 ok');
end.
