program list_direction;

{ Delphi's TList.RemoveItem / IndexOfItem / ExtractItem with TList.TDirection:
  FromEnd finds the last occurrence. }
{$mode unleashed}

uses
  Classes;

begin
  var List := TList.Create;
  var A: Pointer := Pointer(1);
  var B: Pointer := Pointer(2);
  List.Add(A);
  List.Add(B);
  List.Add(A);
  var Last := List.IndexOfItem(A, TList.TDirection.FromEnd);
  var Removed := List.RemoveItem(A, TList.TDirection.FromEnd);
  var Extracted := List.ExtractItem(B, TList.TDirection.FromBeginning);
  WriteLn(Last, ' ', Removed, ' ', Extracted = B, ' ', List.Count);
  List.Free;
end.
