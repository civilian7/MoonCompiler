{$mode delphiunicode}
unit OwnUnit;

{ HInstance in a packaged unit: the package it is linked into. A program that
  contains the unit itself reads its own handle through the same object file. }

interface

type
  TModule = NativeUInt;

  TGeneric<T> = class
    class function Handle: TModule; static;
    class function HandleInline: TModule; static; inline;
  end;

  TRec = record
    F: TModule;
    class function Handle: TModule; static; inline;
  end;

  TOwn = class
  end;

const
  AddressConst: ^THandle = @HInstance;

var
  AtInit: TModule;

function Handle: TModule;
function SysInitHandle: TModule;
function Main: TModule;
function HandleInline: TModule; inline;
function AddressInline: Pointer; inline;
function InThread: TModule;
function ByAsm: TModule;
function HasResource: Boolean;
procedure Change(Value: TModule);

implementation

{$R OwnUnit.res}

function Handle: TModule;
begin
  Result := HInstance;
end;

function SysInitHandle: TModule;
begin
  Result := SysInit.HInstance;
end;

function Main: TModule;
begin
  Result := MainInstance;
end;

function HandleInline: TModule;
begin
  Result := HInstance;
end;

function AddressInline: Pointer;
begin
  Result := @HInstance;
end;

function Run(P: Pointer): PtrInt;
begin
  PNativeUInt(P)^ := HInstance;
  Result := 0;
end;

function InThread: TModule;
var
  Id: TThreadID;
begin
  Result := 0;
  WaitForThreadTerminate(BeginThread(@Run, @Result, Id), 0);
end;

function ByAsm: TModule; assembler; nostackframe;
{$asmmode att}
asm
  movq HInstance(%rip), %rax
end;

function HasResource: Boolean;
begin
  Result := FindResource(HInstance, 'AUNITRES', PAnsiChar(10)) <> 0;
end;

procedure Change(Value: TModule);
begin
  HInstance := Value;
end;

class function TGeneric<T>.Handle: TModule;
begin
  Result := HInstance;
end;

class function TGeneric<T>.HandleInline: TModule;
begin
  Result := HInstance;
end;

class function TRec.Handle: TModule;
begin
  Result := HInstance;
end;

initialization
  AtInit := HInstance;

end.
