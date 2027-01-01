{ %FAIL }
{ a member of with (...) that does not exist }
{$mode unleashed}
program tcsharp6;
uses
  Classes;
begin
  var L := TStringList.Create with (NoSuchMember := 1);
end.
