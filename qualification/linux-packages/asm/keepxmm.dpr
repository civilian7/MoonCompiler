program keepxmm;

{ An optimized routine of Microsoft's convention, without a frame pointer,
  keeps XMM6..XMM15 for its caller on Linux too. }

{$asmmode intel}
var G: Double = 1.5;
procedure Sink(var X: Double); begin X := X + 1; end;
procedure Busy; ms_abi_default;
var A, B, C, D, E, F, H, I: Double;
begin
  A := G; B := A * 2; C := B + A; D := C * B; E := D - A; F := E * C; H := F + D; I := H * E;
  Sink(G);
  G := A + B + C + D + E + F + H + I;
  A := G; B := A * 2; C := B + A; D := C * B; E := D - A; F := E * C; H := F + D; I := H * E;
  G := A + B * C + D * E + F * H + I * A + B * D + C * E + F * I;
end;
function Kept: Int64; ms_abi_default; assembler; nostackframe;
asm
  sub rsp, 40
  mov rax, 5
  movq xmm6, rax
  call Busy
  movq rax, xmm6
  add rsp, 40
end;
begin
  WriteLn(Kept);
end.
