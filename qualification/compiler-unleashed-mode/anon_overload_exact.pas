program anon_overload_exact;

{ Overloads on function references whose signatures differ only in a type
  that equals Integer without being it (TColor-like full-range subrange): the
  anonymous method with Integer picks the identical signature (Delphi). }
{$mode unleashed}

type
  TColorValue = -$7FFFFFFF - 1..$7FFFFFFF;
  TIndexProc = reference to procedure(Sender: TObject; AIndex: Integer);
  TColorProc = reference to procedure(Sender: TObject; AColor: TColorValue);

function Make(const AProc: TIndexProc): string; overload;
begin
  AProc(nil, 7);
  Result := 'index';
end;

function Make(const AProc: TColorProc): string; overload;
begin
  Result := 'color';
end;

procedure Run;
begin
  var Seen := 0;
  WriteLn(Make(
    procedure(Sender: TObject; AIndex: Integer)
    begin
      Seen := AIndex;
    end), ' ', Seen);
end;

begin
  Run;
end.
