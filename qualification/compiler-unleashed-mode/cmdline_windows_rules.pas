{ The arguments of a program are read as Windows programs agree to read them (CommandLineToArgvW, the C run
  time): what PowerShell, Python, .NET and our own System.Process write. Before, a backslash before a quote was
  a letter and the quote opened or closed, a single quote quoted too, and "" alone was dropped. The program starts
  itself with a command line written by those rules and checks what arrives. }
program cmdline_windows_rules;

{$mode objfpc}{$H+}

uses
  Windows;

const
  Expected: array[1..8] of UnicodeString = ('child', 'a"b', 'it''s x', 'C:\dir with space\', 'x\"y', 'plain\path', '',
    'two  spaces');
  Written = ' child a\"b "it''s x" "C:\dir with space\\" x\\\"y plain\path "" "two  spaces"';

var
  I: Integer;
  Line: UnicodeString;
  Startup: TStartupInfoW;
  Info: TProcessInformation;
  Code: DWORD;
begin
  if ParamCount > 0 then
  begin
    if ParamCount <> Length(Expected) then
      Halt(100 + ParamCount);
    for I := 1 to ParamCount do
      if UnicodeString(ParamStr(I)) <> Expected[I] then
        Halt(I);
    Halt(0);
  end;

  Line := '"' + UnicodeString(ParamStr(0)) + '"' + Written;
  FillChar(Startup, SizeOf(Startup), 0);
  Startup.cb := SizeOf(Startup);
  if not CreateProcessW(nil, PWideChar(Line), nil, nil, False, 0, nil, nil, Startup, Info) then
  begin
    WriteLn('not started ', GetLastError);
    Halt(1);
  end;
  WaitForSingleObject(Info.hProcess, INFINITE);
  GetExitCodeProcess(Info.hProcess, Code);
  CloseHandle(Info.hProcess);
  CloseHandle(Info.hThread);
  WriteLn('arguments ', Code);
end.
