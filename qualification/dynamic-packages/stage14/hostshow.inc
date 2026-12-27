resourcestring
  SHost = 'host';

const
  HostNames: array[0..2] of string = (SHost, SFirst, SUser);
  HostWide: WideString = 'hostwide';

{ an iterator of SetResourceStrings: every string behind the mark Arg points to }
function Translate(Name: AnsiString; Value: string; Hash: Longint; Arg: Pointer): string;
begin
  Result := PChar(Arg)^ + Value;
end;

procedure Show(const ATitle: string);
begin
  WriteLn(ATitle, ': ', SFirst, ' ', Names[0], ' ', Names[1], ' ', string(Wide), ' ', QuietText);
  WriteLn(ATitle, ' user: ', Captions[0].Text, ' ', string(Captions[0].Wide), ' ', Captions[1].Text, ' ',
    string(Captions[1].Wide));
  WriteLn(ATitle, ' host: ', HostNames[0], ' ', HostNames[1], ' ', HostNames[2], ' ', string(HostWide));
end;

const
  Mark: Char = '+';
  UnitMark: Char = '-';

procedure ShowAll;
begin
  WriteLn('start: ', AtStart);
  Show('default');
  SetResourceStrings(Translate, @Mark);
  Show('set');
  SetUnitResourceStrings('TextUnit', Translate, @UnitMark);
  Show('unit');
end;
