{$mode delphiunicode}
program host26;

{ the packages loaded while it runs, and a library with everything of its own }

uses
  SysUtils;

var
  Module: HMODULE;
  Lib: TLibHandle;
  Show: procedure;

begin
  Module := LoadPackage('UsePkg.fpl');
  UnloadPackage(Module);
  { the library writes through a System of its own }
  Flush(Output);
  Lib := LoadLibrary('lib25.dll');
  @Show := GetProcAddress(Lib, 'Show');
  Show;
  FreeLibrary(Lib);
  WriteLn('program ', HInstance = MainInstance);
end.
