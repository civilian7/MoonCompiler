program host;

{ links rtlpkg and apipkg, loads the others while it runs }

{$mode delphi}

uses
  cthreads, SysUtils, Classes, Api;

type
  TCounter = function: Integer;

  { a thread that exists before the packages come and after they went }
  TWorker = class(TThread)
  public
    Command: PRTLEvent;
    Done: PRTLEvent;
    Text: string;
    Task: Integer;
    constructor Create;
    procedure Run(ATask: Integer);
  protected
    procedure Execute; override;
  end;

var
  LowCounter: TCounter;
  Failures: Integer;

procedure Expect(const AWhat, AGot, AWanted: string);
begin
  if AGot = AWanted then
    WriteLn('ok   ', AWhat)
  else
  begin
    WriteLn('FAIL ', AWhat, ': ', AGot, ' <> ', AWanted);
    Inc(Failures);
  end;
end;

function Work(ATask: Integer): string;
var
  Plugin: TPlugin;
  Speaker: ISpeaker;
  Held: TInterfacedPersistent;
  First, Second: Integer;
begin
  case ATask of
    1:
      begin
        First := LowCounter();
        Second := LowCounter();
        Result := IntToStr(First) + IntToStr(Second);
      end;
    2:
      begin
        Plugin := Plugins[High(Plugins)].Create;
        try
          Held := Plugin;
          Result := Plugin.Speak;
          if Supports(Held, ISpeaker, Speaker) then
            Result := Result + '|' + Speaker.Speak;
          Speaker := nil;
          try
            Plugin.Fail('boom');
          except
            on E: EPlugin do
              Result := Result + '|' + E.ClassName + ' ' + E.Message;
          end;
        finally
          Plugin.Free;
        end;
      end;
  else
    Result := '';
  end;
end;

constructor TWorker.Create;
begin
  Command := RTLEventCreate;
  Done := RTLEventCreate;
  inherited Create(False);
end;

procedure TWorker.Run(ATask: Integer);
begin
  Task := ATask;
  RTLEventSetEvent(Command);
  RTLEventWaitFor(Done);
end;

procedure TWorker.Execute;
begin
  repeat
    RTLEventWaitFor(Command);
    if Task <> 0 then
      try
        Text := Work(Task);
      except
        on E: Exception do
          Text := 'unexpected ' + E.ClassName + ' ' + E.Message;
      end;
    RTLEventSetEvent(Done);
  until Task = 0;
end;

{ a thread that is still running, in the code of a loaded package, when the program ends. It takes nothing the
  units give up while the program ends (the class is given to it: Plugins is finalized then, as on Windows) }
function Spin(AParameter: Pointer): PtrInt;
var
  Plugin: TPlugin;
begin
  Result := 0;
  while True do
  begin
    Plugin := TPluginClass(AParameter).Create;
    try
      try
        Plugin.Fail(Plugin.Speak);
      except
        on E: EPlugin do
          LowCounter();
      end;
    finally
      Plugin.Free;
    end;
  end;
end;

procedure StartSpinners;
var
  I: Integer;
begin
  { from here on the threads write Trace at once: it takes nothing }
  Quiet := True;
  for I := 1 to 4 do
    BeginThread(Spin, Pointer(Plugins[High(Plugins)]));
end;

const
  Speech = 'top mid low plugin|top mid low plugin|ETop boom top mid low plugin';

var
  Low, Mid, Top: HMODULE;
  Early, Late: TWorker;
  Round: Integer;

begin
  Early := TWorker.Create;
  Early.Run(3);
  for Round := 1 to 2 do
  begin
    Trace := '';
    Plugins := nil;
    Expect('not mapped', IntToStr(Ord(GetModuleHandle('libtoppkg.so') <> 0)), '0');
    Low := LoadPackage('liblowpkg.so');
    Mid := LoadPackage(ExtractFilePath(ParamStr(0)) + 'libmidpkg.so');
    Top := LoadPackage('libtoppkg.so');
    Expect('initialized in order of loading', Trace, 'low;mid;top;');
    Expect('handle of a loaded one', IntToStr(Ord(GetModuleHandle('libmidpkg.so') = Mid)), '1');
    Expect('loaded again', IntToStr(Ord(LoadPackage('libtoppkg.so') = Top)), '1');
    Expect('not initialized again', Trace, 'low;mid;top;');
    { the second reference }
    UnloadPackage(Top);
    Expect('finalized by the first unload', Trace, 'low;mid;top;~top;');
    InitializePackage(Top);
    @LowCounter := GetProcAddress(Low, 'LOWUNIT_$$_LOWCOUNT$$LONGINT');
    Expect('routine by name', IntToStr(Ord(Assigned(LowCounter))), '1');
    Trace := '';
    { a block is not reused: the variables of this round are new }
    Expect('threadvar in the loading thread', Work(1), '12');
    Early.Run(1);
    Expect('threadvar in a thread that was running', Early.Text, '12');
    Late := TWorker.Create;
    Late.Run(1);
    Expect('threadvar in a thread made after', Late.Text, '12');
    Expect('types and exceptions', Work(2), Speech);
    Early.Run(2);
    Expect('the same in the earlier thread', Early.Text, Speech);
    Late.Run(2);
    Expect('the same in the later thread', Late.Text, Speech);
    Late.Run(0);
    Late.Free;
    UnloadPackage(Top);
    UnloadPackage(Mid);
    UnloadPackage(Low);
    Expect('finalized in order of unloading', Trace, 'finally;finally;finally;~top;~mid;~low;');
    Expect('unmapped', IntToStr(Ord(GetModuleHandle('libtoppkg.so') <> 0)), '0');
  end;

  Trace := '';
  try
    LoadPackage('libbadpkg.so');
    Expect('a failing initialization', 'loaded', 'EPlugin');
  except
    on E: EPlugin do
      Expect('a failing initialization', E.Message, 'cannot start');
  end;
  Expect('rolled back', Trace, 'first;~first;');
  try
    LoadPackage('libnothing.so');
    Expect('no such package', 'loaded', 'EPackageError');
  except
    on E: EPackageError do
      Expect('no such package', 'EPackageError', 'EPackageError');
  end;
  try
    LoadPackage('libc.so.6');
    Expect('not a package', 'loaded', 'EPackageError');
  except
    on E: EPackageError do
      Expect('not a package', 'EPackageError', 'EPackageError');
  end;

  { left loaded, with threads running in them }
  Trace := '';
  Plugins := nil;
  Low := LoadPackage('liblowpkg.so');
  LoadPackage('libmidpkg.so');
  LoadPackage('libtoppkg.so');
  @LowCounter := GetProcAddress(Low, 'LOWUNIT_$$_LOWCOUNT$$LONGINT');
  StartSpinners;
  Sleep(100);
  if Failures <> 0 then
    Halt(1);
  WriteLn('host done');
end.
