{ Dynamic packages on x86_64 Linux: the interface of rtl/win/sysutils.pp over
  ELF shared libraries (sysutilspkg.inc).

  A program that loads packages is itself linked with the RTL package. As on
  Windows, LoadPackage runs the initialization of the units of the package it
  loads; a package that one requires and the program is not linked with is
  mapped with it, and is initialized by loading it too, before the one that
  requires it. A package still loaded when the program ends is not finalized. }

type
  TModuleUnloadProc = procedure(Module: HMODULE);

procedure AddModuleUnloadProc(Proc: TModuleUnloadProc);
procedure RemoveModuleUnloadProc(Proc: TModuleUnloadProc);
procedure InitializePackage(Module: HMODULE);
procedure FinalizePackage(Module: HMODULE);
function LoadPackage(const Name: string): HMODULE;
procedure UnloadPackage(Module: HMODULE);
{ The handle of a library that is mapped already (by its file name or path), 0
  when it is not. The reference count does not change. }
function GetModuleHandle(const ModuleName: string): HMODULE;
{ For subscribers of the unload notification: P lies in Module's image, or in
  an image that is not mapped any more. }
function IsStaleModuleAddress(P: Pointer; Module: HMODULE): Boolean;
