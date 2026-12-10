program asm_noframe_pushnv;

{ Delphi x64 assembler directives in unleashed mode: .NOFRAME drops the stack frame,
  .PUSHNV / .SAVENV make the prologue save a non-volatile register and the epilogue restore it.
  They were rejected ("Not a directive or local symbol"): .NOFRAME was accepted only in Delphi mode,
  .PUSHNV and .SAVENV not at all. }
{$mode unleashed}
{$asmmode intel}

function NoFrameAdd(A, B: Int64): Int64;
asm
  .noframe
  mov rax, rcx
  add rax, rdx
end;

{ Clobbers RBX and XMM6, both non-volatile in the Win64 ABI. }
procedure Clobber;
asm
  .PUSHNV RBX
  .SAVENV XMM6
  mov rbx, 12345
  xorps xmm6, xmm6
end;

{ Puts known values in RBX and XMM6, calls Clobber and reads them back. }
function Survives: Int64;
asm
  .PUSHNV RBX
  .SAVENV XMM6
  mov rbx, 777
  mov rax, 5
  movq xmm6, rax
  call Clobber
  movq rax, xmm6
  imul rax, 1000
  add rax, rbx
end;

{ With parameters the routine gets an RBP frame: the save goes through the frame's register area. }
function ClobberWithParams(A, B: Int64): Int64;
asm
  .PUSHNV RBX
  mov rbx, rcx
  add rbx, rdx
  mov rax, rbx
end;

function SurvivesFramed: Int64;
asm
  .PUSHNV RBX
  mov rbx, 9
  mov rcx, 1
  mov rdx, 2
  sub rsp, 40
  call ClobberWithParams
  add rsp, 40
  imul rax, 10
  add rax, rbx
end;

begin
  WriteLn(NoFrameAdd(40, 2), ' ', Survives, ' ', SurvivesFramed);
end.
