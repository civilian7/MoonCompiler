{
    This file is part of the MoonCompiler run time library.

    The delay-load helper of x86_64-linux.

    See the file COPYING.FPC, included in this distribution,
    for details about the copyright.

 **********************************************************************}
unit sysdelay;
{ mode FPC: a program that has only System gets no other unit by this one }
{$mode fpc}{$modeswitch result}

{ A function imported "delayed" jumps to FPC_DELAY_LOAD on its first call
  (psub.emit_delayed_import). As in rtl/win64/sysdelay.pp the compiler links
  this unit into every program, library and package that needs it, as the
  image's own copy; here that also makes dlopen search the image's own run
  path. Not for a package's "contains". It has no initialization: it is not in
  the table of the units to initialize.

  The library is looked for under the name the declaration gives:
    'sales'                 libsales.so, as the linker looks for external 'sales'
    'libsales.so.2', a path that file, as dlopen finds it
    'sales.dll'             that name, which no Linux library has: the call
                            raises the exception
  There is no development package at run time: name a library of the system
  with its version ('libm.so.6'). A function has no number on Linux: an import
  by index alone raises the exception.

  A missing library or function calls DelayLoadErrorProc (System), with which
  SysUtils raises EExternalException. The next call tries again. }

  interface

  implementation

{$ifdef CPUX86_64}
type
  { as the compiler writes it (the same as on Win64) }
  PDelayedEntry = ^TDelayedEntry;
  TDelayedEntry = record
    Target, Initial: Pointer;
    Dll: PAnsiChar;
    Import: PtrUInt;             { two bytes in front of the name, or a number with the high bit set }
    Handle: Pointer;
    Reserved: PtrUInt;
  end;

const
  DelayLazy = 1; { RTLD_LAZY, for this image only }

{$linklib c} { since glibc 2.34 libdl is empty and these are in libc }
function DelayOpen(Name: PAnsiChar; Flags: Longint): Pointer; cdecl; external 'dl' name 'dlopen';
function DelaySym(Handle: Pointer; Name: PAnsiChar): Pointer; cdecl; external 'dl' name 'dlsym';
function DelayError: PAnsiChar; cdecl; external 'dl' name 'dlerror';
function DelayClose(Handle: Pointer): Longint; cdecl; external 'dl' name 'dlclose';

procedure Fail(Entry: PDelayedEntry; Reason: PAnsiChar; Address: CodePointer; Frame: Pointer);
var
  Number: ShortString;
  Name: PAnsiChar;
begin
  if Reason = nil then
    Reason := '';
  if PtrInt(Entry^.Import) < 0 then
    begin
      Str(Entry^.Import and $FFFF, Number);
      Number := '#' + Number + #0;
      Name := @Number[1];
    end
  else
    Name := PAnsiChar(Entry^.Import + 2);
  if Assigned(DelayLoadErrorProc) then
    DelayLoadErrorProc(Entry^.Dll, Name, Reason, Address, Frame);
  { without SysUtils }
  WriteLn(StdErr, 'Delayed import: ', Entry^.Dll, ', ', Name, ': ', Reason);
  RunError(212);
end;

function OpenLibrary(Name: PAnsiChar): Pointer;
const
  Prefix: array[0..2] of AnsiChar = 'lib';
  Suffix: array[0..3] of AnsiChar = '.so'#0;
var
  Full: array[0..263] of AnsiChar;
  Len, Start: SizeInt;
begin
  Len := 0;
  while (Name[Len] <> #0) and (Name[Len] <> '.') and (Name[Len] <> '/') do
    Inc(Len);
  if (Name[Len] = #0) and (Len <= 256) then
    begin
      Start := 0;
      if (Len < 3) or (Name[0] <> 'l') or (Name[1] <> 'i') or (Name[2] <> 'b') then
        begin
          Move(Prefix, Full, 3);
          Start := 3;
        end;
      Move(Name^, Full[Start], Len);
      Move(Suffix, Full[Start + Len], 4);
      Name := @Full[0];
    end;
  Result := DelayOpen(Name, DelayLazy);
end;

{ Two threads may get here with one entry. They find the same address, and
  dlopen counts: the handle that comes second is given back. No lock is held
  while a library is initialized, which may call delayed functions itself. }
function ResolveDelayed(Entry: PDelayedEntry; Address: CodePointer; Frame: Pointer): Pointer;
var
  Handle, Other: Pointer;
begin
  Result := Entry^.Target;
  if Result <> Entry^.Initial then
    Exit;
  Handle := Entry^.Handle;
  if Handle = nil then
    begin
      Handle := OpenLibrary(Entry^.Dll);
      if Handle = nil then
        Fail(Entry, DelayError(), Address, Frame);
      Other := InterlockedCompareExchangePointer(Entry^.Handle, Handle, nil);
      if Other <> nil then
        begin
          DelayClose(Handle);
          Handle := Other;
        end;
    end;
  if PtrInt(Entry^.Import) < 0 then
    Fail(Entry, 'a shared library has no numbered functions', Address, Frame);
  Result := DelaySym(Handle, PAnsiChar(Entry^.Import + 2));
  if Result = nil then
    Fail(Entry, DelayError(), Address, Frame);
  InterlockedExchange(Entry^.Target, Result);
end;

{$asmmode att}
{ R11: the entry. The registers of the call go on to the function as they came:
  those of both calling conventions, the count of vector registers in AL, and
  what a caller with Microsoft's convention keeps (RSI, RDI, XMM6..XMM15) and
  dlopen does not. Of a 256-bit argument in a register the upper half is lost. }
procedure DelayLoadEntry; assembler; nostackframe; public name 'FPC_DELAY_LOAD';
asm
  subq $328, %rsp
{$ifdef FPC_HAS_ASM_CFI_OFFSET}
  .cfi_def_cfa_offset 336
  .cfi_offset %rdi, -328
  .cfi_offset %rsi, -320
{$endif}
  movq %rax, (%rsp)
  movq %rdi, 8(%rsp)
  movq %rsi, 16(%rsp)
  movq %rdx, 24(%rsp)
  movq %rcx, 32(%rsp)
  movq %r8, 40(%rsp)
  movq %r9, 48(%rsp)
  movq %r10, 56(%rsp)
  movaps %xmm0, 64(%rsp)
  movaps %xmm1, 80(%rsp)
  movaps %xmm2, 96(%rsp)
  movaps %xmm3, 112(%rsp)
  movaps %xmm4, 128(%rsp)
  movaps %xmm5, 144(%rsp)
  movaps %xmm6, 160(%rsp)
  movaps %xmm7, 176(%rsp)
  movaps %xmm8, 192(%rsp)
  movaps %xmm9, 208(%rsp)
  movaps %xmm10, 224(%rsp)
  movaps %xmm11, 240(%rsp)
  movaps %xmm12, 256(%rsp)
  movaps %xmm13, 272(%rsp)
  movaps %xmm14, 288(%rsp)
  movaps %xmm15, 304(%rsp)
  movq %r11, %rdi
  movq 328(%rsp), %rsi
  movq %rbp, %rdx
  call ResolveDelayed
  movq %rax, %r11
  movq (%rsp), %rax
  movq 8(%rsp), %rdi
  movq 16(%rsp), %rsi
  movq 24(%rsp), %rdx
  movq 32(%rsp), %rcx
  movq 40(%rsp), %r8
  movq 48(%rsp), %r9
  movq 56(%rsp), %r10
  movaps 64(%rsp), %xmm0
  movaps 80(%rsp), %xmm1
  movaps 96(%rsp), %xmm2
  movaps 112(%rsp), %xmm3
  movaps 128(%rsp), %xmm4
  movaps 144(%rsp), %xmm5
  movaps 160(%rsp), %xmm6
  movaps 176(%rsp), %xmm7
  movaps 192(%rsp), %xmm8
  movaps 208(%rsp), %xmm9
  movaps 224(%rsp), %xmm10
  movaps 240(%rsp), %xmm11
  movaps 256(%rsp), %xmm12
  movaps 272(%rsp), %xmm13
  movaps 288(%rsp), %xmm14
  movaps 304(%rsp), %xmm15
{$ifdef FPC_HAS_ASM_CFI_OFFSET}
  .cfi_restore %rdi
  .cfi_restore %rsi
{$endif}
  addq $328, %rsp
{$ifdef FPC_HAS_ASM_CFI_OFFSET}
  .cfi_def_cfa_offset 8
{$endif}
  jmp *%r11
end;
{$endif CPUX86_64}

end.
