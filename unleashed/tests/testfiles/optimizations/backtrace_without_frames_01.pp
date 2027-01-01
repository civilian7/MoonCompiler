{ %OPT=-O2 }
{ The call stack of an exception has the callers of the routine that raises, also where optimized code keeps no frame
  pointer: a raise, an access violation, and a raise at the address of a caller. }
program backtrace_without_frames_01;

{$mode objfpc}{$H+}{$modeswitch result}

uses
  SysUtils;

var
  Sink: Integer;
  Nowhere: PInteger;

procedure Inner(AKind: Integer); noinline;
begin
  Inc(Sink);
  if AKind = 0 then
    raise Exception.Create('raised');
  if AKind = 1 then
    Nowhere^ := 1;
  Inc(Sink, 2);
end;
procedure InnerEnd;
begin
  Inc(Sink, 11);
end;

procedure Middle(AKind: Integer); noinline;
begin
  Inner(AKind);
  Inc(Sink, 3);
end;
procedure MiddleEnd;
begin
  Inc(Sink, 12);
end;

procedure Outer(AKind: Integer); noinline;
begin
  Middle(AKind);
  Inc(Sink, 4);
end;
procedure OuterEnd;
begin
  Inc(Sink, 13);
end;

procedure Helper(AAddress: CodePointer); noinline;
begin
  raise Exception.Create('at') at AAddress;
end;

function Within(AAddress, AFrom, ATo: CodePointer): Boolean;
begin
  Result := (PtrUInt(AAddress) > PtrUInt(AFrom)) and (PtrUInt(AAddress) <= PtrUInt(ATo));
end;

procedure Check(AKind: Integer);
var
  Frames: PCodePointer;
begin
  try
    Outer(AKind);
  except
    Frames := ExceptFrames;
    if not Within(ExceptAddr, @Inner, @InnerEnd) then
      Halt(10 * AKind + 1);
    if ExceptFrameCount < 3 then
      Halt(10 * AKind + 2);
    if not Within(Frames[0], @Middle, @MiddleEnd) then
      Halt(10 * AKind + 3);
    if not Within(Frames[1], @Outer, @OuterEnd) then
      Halt(10 * AKind + 4);
  end;
end;

procedure CheckAt;
begin
  { an address of no routine on the stack: an exception all the same }
  try
    Helper(@OuterEnd);
    Halt(31);
  except
    if ExceptAddr <> CodePointer(@OuterEnd) then
      Halt(32);
  end;
  { its caller's: the frames begin above it }
  try
    Helper(CodePointer(@CheckAt) + 1);
    Halt(33);
  except
    if (ExceptFrameCount > 0) and Within(ExceptFrames[0], @CheckAt, @Check) then
      Halt(34);
  end;
end;

{ no handler, and no routine under the raise has a frame pointer }
procedure Unhandled(AObject: TObject; AAddress: CodePointer; ACount: Longint; AFrames: PCodePointer);
begin
  if ACount < 3 then
    Halt(42);
  if not Within(AFrames[0], @Middle, @MiddleEnd) then
    Halt(43);
  if not Within(AFrames[1], @Outer, @OuterEnd) then
    Halt(44);
  WriteLn('ok');
  Halt(0);
end;

begin
  Check(0);
  Check(1);
  CheckAt;
  ExceptProc := @Unhandled;
  Outer(0);
  Halt(41);
end.
