program multiline_unicode;

{ A Delphi multi-line string with non-ASCII text takes the wide path of the
  scanner (postprocessutf8multiline). That path appended to the string it was
  reading and then read an empty one: an access violation in the compiler
  ("Compilation raised exception internally") for any such literal. }
{$mode unleashed}

const
  Text = '''
    한글 줄
      들여쓴 'two'
    ''';

var
  Shown: string;
begin
  Shown := '';
  for var Ch in Text do
    if Ch = #10 then
      Shown += '/'
    else if Ch <> #13 then
      Shown += Ch;
  WriteLn(Length(Shown), ' ', Ord(Shown[1]), ' ', Ord(Shown[6]));
end.