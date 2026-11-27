program multiline_quotes;

{ A Delphi multi-line string ('''...''') whose text lines end in a quote
  (line 'two'). The scanner carried that quote into the next line's count, so
  the closing ''' counted 4 and the string ran on: "String exceeds line". }
{$mode unleashed}

const
  Text = '''
    line 'two'
      it''s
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
  WriteLn(Shown);
end.