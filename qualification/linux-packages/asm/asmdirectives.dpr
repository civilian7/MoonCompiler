program asmdirectives;

{ Win64's unwind directives in assembler routines of a target without Win64
  unwind data: those that only describe the code are dropped, .PUSHNV and
  .SAVENV save the register here too. }

{$mode unleashed}

{$asmmode intel}

{ the routine keeps what Microsoft's convention wants kept, and says so }
function Described(A, B: Int64): Int64; ms_abi_default; assembler; nostackframe;
asm
  push rbx
  .seh_pushreg rbx
  sub rsp, 64
  .seh_stackalloc 64
  movaps [rsp + 16], xmm6
  .seh_savexmm xmm6, 16
  mov [rsp + 56], rsi
  .seh_savereg rsi, 56
  .seh_endprologue
  mov rbx, rcx
  mov rsi, rdx
  xorps xmm6, xmm6
  lea rax, [rbx + 2 * rsi]
  mov rsi, [rsp + 56]
  movaps xmm6, [rsp + 16]
  add rsp, 64
  pop rbx
end;

function NoFrameAdd(A, B: Int64): Int64; ms_abi_default;
asm
  .noframe
  mov rax, rcx
  add rax, rdx
end;

procedure Clobber; ms_abi_default;
asm
  .PUSHNV RBX
  .PUSHNV RSI
  .SAVENV XMM6
  mov rbx, 12345
  mov rsi, 54321
  xorps xmm6, xmm6
end;

procedure ClobberRbx;
asm
  .PUSHNV RBX
  mov rbx, 12345
end;

{ the values of the registers a call has to keep }
function Survives: Int64; ms_abi_default;
asm
  .PUSHNV RBX
  .PUSHNV RSI
  .SAVENV XMM6
  mov rbx, 777
  mov rsi, 20000
  mov rax, 5
  movq xmm6, rax
  sub rsp, 32
  call Clobber
  call ClobberRbx
  add rsp, 32
  movq rax, xmm6
  imul rax, 1000
  add rax, rbx
  add rax, rsi
end;

{ with parameters the routine gets a frame: the save goes through its register area }
function ClobberWithParams(A, B: Int64): Int64; ms_abi_default;
asm
  .PUSHNV RBX
  .SAVENV XMM7
  mov rbx, rcx
  xorps xmm7, xmm7
  add rbx, B
  mov rax, rbx
end;

function SurvivesFramed: Int64; ms_abi_default;
asm
  .PUSHNV RBX
  .SAVENV XMM7
  mov rbx, 9
  mov rax, 3
  movq xmm7, rax
  mov rcx, 1
  mov rdx, 2
  sub rsp, 32
  call ClobberWithParams
  add rsp, 32
  imul rax, 100
  imul rbx, 10
  add rax, rbx
  movq rbx, xmm7
  add rax, rbx
end;

{$asmmode att}

function DescribedAtt(A, B: Int64): Int64; ms_abi_default; assembler; nostackframe;
asm
  pushq %rbp
  .seh_pushreg %rbp
  subq $32, %rsp
  .seh_stackalloc 32
  leaq 16(%rsp), %rbp
  .seh_setframe %rbp, 16
  movq %rdi, 8(%rsp)
  .seh_savereg %rdi, 8
  .seh_endprologue
  movq %rcx, %rdi
  leaq (%rdi,%rdx,4), %rax
  movq 8(%rsp), %rdi
  leaq 16(%rbp), %rsp
  popq %rbp
end;

begin
  WriteLn(Described(1, 2), ' ', DescribedAtt(1, 2), ' ', NoFrameAdd(40, 2));
  WriteLn(Survives, ' ', SurvivesFramed);
end.
