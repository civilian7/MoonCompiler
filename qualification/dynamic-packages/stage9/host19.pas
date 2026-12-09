program host19;

{$mode delphi}

{ a form in a dynamically loaded package: its class found by name (FindClass, registered by the unit -Fa added),
  its text the resource the R directive linked into the package (named as the class, the file's name beside it), and
  both gone when the package is unloaded }

uses
  Windows, SysUtils, Classes;

function GetModuleHandleExW(AFlags: DWord; AName: Pointer; var AModule: HMODULE): LongBool; stdcall;
  external 'kernel32.dll';

const
  GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS = 4;
  GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT = 2;

var
  Failed: Boolean = False;

procedure Expect(const AWhat: string; AOk: Boolean);
begin
  if AOk then
    WriteLn('ok   ', AWhat)
  else
  begin
    WriteLn('FAIL ', AWhat);
    Failed := True;
  end;
end;

function ResourceText(AModule: HMODULE; const AName: string; AType: PChar): string;
var
  Info: HRSRC;
  Data: Pointer;
  Bytes: RawByteString;
begin
  Result := '';
  Info := FindResource(AModule, PChar(AName), AType);
  if Info = 0 then
    Exit;
  Data := LockResource(LoadResource(AModule, Info));
  SetLength(Bytes, SizeofResource(AModule, Info));
  if Length(Bytes) > 0 then
    Move(Data^, Bytes[1], Length(Bytes));
  Result := string(Bytes);
end;

var
  Package, ClassModule: HMODULE;
  FormClass: TPersistentClass;
  Form: TComponent;
begin
  Expect('not known before the package is loaded', GetClass('TOrderForm') = nil);
  Package := LoadPackage('FormPkg.fpl');
  FormClass := GetClass('TOrderForm');
  Expect('found by name after LoadPackage', FormClass <> nil);
  if FormClass <> nil then
  begin
    Form := TComponentClass(FormClass).Create(nil);
    Expect('made by name', Form.ClassName = 'TOrderForm');
    Form.Free;
    ClassModule := 0;
    GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS or GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
      Pointer(FormClass), ClassModule);
    Expect('the class is in the package', ClassModule = Package);
    Expect('its form text is the package''s resource',
      Pos('form OrderForm: TOrderForm', ResourceText(ClassModule, 'TORDERFORM', PChar(RT_RCDATA))) > 0);
    Expect('its form file''s name beside it', ResourceText(ClassModule, 'TORDERFORM', 'FORMFILE') = 'FormUnit.form');
    Expect('not in the program', FindResource(HInstance, 'TORDERFORM', PChar(RT_RCDATA)) = 0);
  end;
  UnloadPackage(Package);
  Expect('unregistered when the package is unloaded', GetClass('TOrderForm') = nil);
  if Failed then
    Halt(1);
  WriteLn('host19 ok');
end.
