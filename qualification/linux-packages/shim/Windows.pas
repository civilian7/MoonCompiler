unit Windows;

{ the few routines of the Windows unit that the hosts of
  qualification/dynamic-packages use, over libdl }

{$mode delphi}

interface

type
  HMODULE = System.HMODULE;

const
  INFINITE = Cardinal($FFFFFFFF);

function LoadLibrary(AName: PAnsiChar): HMODULE; overload;
function LoadLibrary(AName: PWideChar): HMODULE; overload;
function FreeLibrary(AModule: HMODULE): LongBool;
function GetProcAddress(AModule: HMODULE; AName: PAnsiChar): Pointer; overload;
function GetLastError: Cardinal;
{ the library that holds AAddress (the flags of Windows' GetModuleHandleExW
  "from address, reference count unchanged") }
function GetModuleHandleExW(AFlags: Cardinal; AAddress: Pointer; var AModule: HMODULE): LongBool;
{ System's takes PAnsiChar, and PChar is PWideChar in these sources }
function FindResource(AModule: HMODULE; AName, AType: PWideChar): TFPResourceHandle;

implementation

uses
  dl;

function LoadLibrary(AName: PAnsiChar): HMODULE;
begin
  Result := HMODULE(dlopen(AName, RTLD_NOW or RTLD_GLOBAL));
end;

function LoadLibrary(AName: PWideChar): HMODULE;
begin
  Result := LoadLibrary(PAnsiChar(AnsiString(UnicodeString(AName))));
end;

function FreeLibrary(AModule: HMODULE): LongBool;
begin
  Result := dlclose(Pointer(AModule)) = 0;
end;

function GetProcAddress(AModule: HMODULE; AName: PAnsiChar): Pointer;
begin
  Result := dlsym(Pointer(AModule), AName);
end;

function GetLastError: Cardinal;
begin
  Result := 0;
end;

function GetModuleHandleExW(AFlags: Cardinal; AAddress: Pointer; var AModule: HMODULE): LongBool;
var
  Info: dl_info;
begin
  AModule := 0;
  if dladdr(AAddress, @Info) <> 0 then
  begin
    AModule := HMODULE(dlopen(Info.dli_fname, RTLD_NOW or RTLD_NOLOAD));
    if AModule <> 0 then
      dlclose(Pointer(AModule));
  end;
  Result := AModule <> 0;
end;

function AnsiResourceName(AName: PWideChar; var AText: AnsiString): PAnsiChar;
begin
  { a number in the pointer stays one }
  if PtrUInt(AName) <= $FFFF then
    Exit(PAnsiChar(AName));
  AText := AnsiString(UnicodeString(AName));
  Result := PAnsiChar(AText);
end;

function FindResource(AModule: HMODULE; AName, AType: PWideChar): TFPResourceHandle;
var
  Name, Kind: AnsiString;
begin
  Result := System.FindResource(AModule, AnsiResourceName(AName, Name), AnsiResourceName(AType, Kind));
end;

end.
