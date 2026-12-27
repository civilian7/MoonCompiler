program charset_small_include;
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}
{$mode unleashed}
{ Include and Exclude of a variable in a set of a few characters that does not
  start at #0: the compiler stopped with internal error 200306031. }
type
  TLetter = 'a'..'d';
  TLetters = set of TLetter;
  TMark = #$E8..#$F3;
  TMarks = set of TMark;

var
  Failures: Integer;
  Global: TLetters;

procedure Check(const Name: string; Condition: Boolean);
begin
  if not Condition then
  begin
    WriteLn('FAIL ', Name);
    Inc(Failures);
  end;
end;

procedure Run;
var
  Letters: TLetters;
  Marks: TMarks;
  C: AnsiChar;
  L: TLetter;
begin
  Letters := [];
  Global := [];
  for C := 'b' to 'd' do
  begin
    Include(Letters, C);
    Include(Global, C);
  end;
  Check('include', (Letters = ['b'..'d']) and (Global = ['b'..'d']));
  L := 'c';
  Exclude(Letters, L);
  Exclude(Global, L);
  Check('exclude', (Letters = ['b', 'd']) and (Global = ['b', 'd']));
  Marks := [];
  for C := #$E9 to #$F2 do
    Include(Marks, C);
  Check('marks', Marks = [#$E9..#$F2]);
end;

begin
  Run;
  if Failures = 0 then
    WriteLn('CHARSET_SMALL_INCLUDE_OK')
  else
    Halt(1);
end.
