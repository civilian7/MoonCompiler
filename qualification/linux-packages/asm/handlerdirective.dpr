program handlerdirective;

{ A routine that names its exception handler depends on it being called:
  dropped, the directive would be wrong without a word. }

{$asmmode att}

procedure Handled; assembler; nostackframe;
asm
  .seh_handler __FPC_specific_handler,@except
  .seh_endprologue
end;

begin
  Handled;
end.
