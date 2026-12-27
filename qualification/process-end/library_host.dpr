program library_host;

{ Loads and unloads the library 100 times and prints what the process has grown
  by after the first ten: kilobytes of private memory, megabytes of address space. }

{$APPTYPE CONSOLE}
{$MODE DELPHIUNICODE}

uses
  Windows;

type
  TCall = procedure; stdcall;
  TCounters = record
    Size, PageFaultCount: DWORD;
    PeakWorkingSetSize, WorkingSetSize, QuotaPeakPagedPoolUsage, QuotaPagedPoolUsage,
      QuotaPeakNonPagedPoolUsage, QuotaNonPagedPoolUsage, PagefileUsage, PeakPagefileUsage,
      PrivateUsage: NativeUInt;
  end;

function K32GetProcessMemoryInfo(Process: THandle; var Counters: TCounters; Size: DWORD): LongBool; stdcall;
  external 'kernel32.dll';

function PrivateKilobytes: Int64;
var
  Counters: TCounters;
begin
  Counters := Default(TCounters);
  Counters.Size := SizeOf(Counters);
  K32GetProcessMemoryInfo(GetCurrentProcess, Counters, SizeOf(Counters));
  Result := Counters.PrivateUsage div 1024;
end;

function AddressMegabytes: Int64;
var
  Status: TMemoryStatusEx;
begin
  Status := Default(TMemoryStatusEx);
  Status.dwLength := SizeOf(Status);
  GlobalMemoryStatusEx(Status);
  Result := Int64(Status.ullTotalVirtual - Status.ullAvailVirtual) div (1024 * 1024);
end;

var
  Module: THandle;
  Round: Integer;
  Memory, Address: Int64;
begin
  Memory := 0;
  Address := 0;
  for Round := 1 to 100 do
  begin
    Module := LoadLibrary('process_end_library.dll');
    if Module = 0 then
      Halt(2);
    TCall(GetProcAddress(Module, 'Fill'))();
    FreeLibrary(Module);
    if GetModuleHandle('process_end_library.dll') <> 0 then
      Halt(3);
    if Round = 10 then
    begin
      Memory := PrivateKilobytes;
      Address := AddressMegabytes;
    end;
  end;
  WriteLn(PrivateKilobytes - Memory, ' ', AddressMegabytes - Address);
end.
