library process_end_library;

{ Leaves blocks of every size behind at each load: unloading it must give back
  its whole heap, its thread variables and the reserved address space. }

{$MODE DELPHIUNICODE}

uses
  Windows, SysUtils, Classes;

threadvar
  Marks: array[0..1023] of Integer;

type
  TAllocator = class(TThread)
  protected
    procedure Execute; override;
  end;

procedure TAllocator.Execute;
var
  Texts: array[0..63] of string;
  Round: Integer;
begin
  Round := 0;
  while True do
  begin
    Texts[Round and 63] := StringOfChar('x', (Round * 37) and 1023);
    Inc(Round);
  end;
end;

procedure StartAllocating; stdcall;
var
  I: Integer;
begin
  for I := 1 to 4 do
    TAllocator.Create(False);
end;

procedure Fill; stdcall;
var
  Block: PByte;
  I: Integer;
begin
  for I := 0 to High(Marks) do
    Marks[I] := I;
  for I := 1 to 1000 do
    GetMem(Block, I);
  for I := 1 to 10 do
  begin
    GetMem(Block, I * 10000);
    FillChar(Block^, I * 10000, 1);
  end;
  GetMem(Block, 3000000);
  FillChar(Block^, 3000000, 1);
end;

exports
  StartAllocating, Fill;

end.
