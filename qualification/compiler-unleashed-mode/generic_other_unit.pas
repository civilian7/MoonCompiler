program generic_other_unit;

{ Generic methods of a class declared in another unit, specialized here.
  - ByMethod hands a method of TBox<T> to a TProc: the function reference
    interface made for it went into TBox<string>, a specialization, whose
    nested types are all expected to come from its generic (internal error
    201202041).
  - ByAnonymous has an anonymous function: it is part of the specialized body,
    but got the specialization flag only after the check for "a method of a
    type declared in another unit" (error 03354), then the routine was never
    added (EListError). }
{$mode unleashed}

uses
  SysUtils, generic_other_unit_base;

function Seven: Integer;
begin
  Result := 7;
end;

var
  Host: THost;
begin
  Host := THost.Create;
  Writeln(Host.ByMethod<string>(function: string begin Result := 'method'; end, 'none'), ' ',
    Host.ByAnonymous<string>(function: string begin Result := 'anonymous'; end, 'none'), ' ',
    Host.ByMethod<Integer>(@Seven, 0) + Host.ByAnonymous<Integer>(@Seven, 0));
  Host.Free;
end.
