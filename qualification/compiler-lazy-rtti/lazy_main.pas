program lazy_main;

uses
  LazyKinds, LazyUser;

begin
  WriteLn(Describe);
  { the program's own copy, beside LazyUser's }
  WriteLn(string(PShortString(PByte(TypeInfo(TLazyColor)) + 1)^));
end.
