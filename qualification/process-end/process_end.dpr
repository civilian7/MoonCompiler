program process_end;

{ A program that ends while its other threads run: none of them may touch memory
  that the end of the program has already given back. The first access violation
  of any thread ends the process with 77 and its address (Windows; elsewhere the
  runtime's own report does). The expected exit code is 7. }

{$APPTYPE CONSOLE}
{$MODE DELPHIUNICODE}

uses
{$ifdef MSWINDOWS}
  Windows,
{$endif}
  SysUtils, Classes;

{$ifdef MSWINDOWS}
type
  TLibraryCall = procedure; stdcall;

function AddVectoredExceptionHandler(First: Cardinal; Handler: Pointer): Pointer; stdcall;
  external 'kernel32.dll';

{ No runtime call in here: the heap may be the thing that is broken. }
function FirstViolation(Pointers: PExceptionPointers): LongInt; stdcall;
var
  Text: array[0..16] of AnsiChar;
  Address: UInt64;
  Written: DWORD;
  I: Integer;
begin
  Result := 0;
  if Pointers^.ExceptionRecord^.ExceptionCode <> $C0000005 then
    exit;
  Address := UInt64(Pointers^.ExceptionRecord^.ExceptionAddress);
  for I := 15 downto 0 do
  begin
    Text[I] := AnsiChar(Ord('0') + (Address and 15) + Ord((Address and 15) > 9) * 39);
    Address := Address shr 4;
  end;
  Text[16] := #10;
  WriteFile(GetStdHandle(STD_OUTPUT_HANDLE), Text, 17, Written, nil);
  TerminateProcess(GetCurrentProcess, 77);
end;
{$endif}

type
  TSleeper = class(TThread)
  protected
    procedure Execute; override;
  end;

  TAllocator = class(TThread)
  protected
    procedure Execute; override;
  end;

procedure TSleeper.Execute;
begin
  while True do
    Sleep(100);
end;

procedure TAllocator.Execute;
var
  Texts: array[0..63] of string;
  Block: PByte;
  Round: Integer;
begin
  Round := 0;
  while True do
  begin
    Texts[Round and 63] := StringOfChar('x', (Round * 37) and 1023) + ParamStr(1);
    Inc(Round);
    if Round and 255 = 0 then
    begin
      GetMem(Block, 40000 + Round and $FFFFF);
      Block^ := 1;
      FreeMem(Block);
    end;
  end;
end;

function PlainThread(Parameter: Pointer): PtrInt;
begin
  Result := 0;
  while True do
    Sleep(100);
end;

var
  Mode: string;
  I: Integer;
  Id: TThreadID;
  Kept: Pointer;
{$ifdef MSWINDOWS}
  Module: THandle;
{$endif}
begin
{$ifdef MSWINDOWS}
  AddVectoredExceptionHandler(1, @FirstViolation);
{$endif}
  ExitCode := 7;
  Mode := ParamStr(1);
  if Mode = 'plain' then
    BeginThread(@PlainThread, nil, Id)
  else if Mode = 'start' then
    TSleeper.Create(False)
  else if Mode = 'starts' then
    for I := 1 to 4 do
      TSleeper.Create(False)
  else if Mode = 'leak' then
  begin
    { one block of every kind: the census must still find each }
    for I := 1 to 3 do
      GetMem(Kept, 40);
    GetMem(Kept, 50000);
    GetMem(Kept, 5000000);
  end
  else if Mode = 'allocate' then
  begin
    for I := 1 to 4 do
      TAllocator.Create(False);
    Sleep(5);
  end
{$ifdef MSWINDOWS}
  else if Mode = 'library' then
  begin
    { the threads run in the library and allocate from its heap }
    Module := LoadLibrary('process_end_library.dll');
    TLibraryCall(GetProcAddress(Module, 'StartAllocating'))();
    Sleep(5);
  end
{$endif}
  else if Mode <> 'none' then
    ExitCode := 2;
end.
