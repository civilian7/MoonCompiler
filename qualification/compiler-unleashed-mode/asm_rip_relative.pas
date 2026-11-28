program asm_rip_relative;

{ Delphi x64 assembler: an unbased global ([Table+4]) is RIP-relative, so it
  links in an image above 4 GB (FPC's Win64 default base). }
{$mode unleashed}
{$asmmode intel}

const
  Table: array[0..3] of Cardinal = (10, 20, 30, 40);

function Second: Cardinal; assembler; nostackframe;
asm
  mov eax, dword ptr [Table+4]
  add eax, dword ptr [Table+8]
end;

begin
  WriteLn(Second);
end.
