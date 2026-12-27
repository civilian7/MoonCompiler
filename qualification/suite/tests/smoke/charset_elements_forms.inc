{ Included twice by charset_elements.inc, inside a procedure compiled without
  and with range checks. }

  function One(C: WideChar): TSysCharSet;
  begin
    Result := [C];
  end;

  function Two(C, D: WideChar): TSysCharSet;
  begin
    Result := [C, 'a', D];
  end;

  function Span(C, D: WideChar): TSysCharSet;
  begin
    Result := ['a', C..D];
  end;

  function SpanFrom(C: AnsiChar; D: WideChar): TSysCharSet;
  begin
    Result := [C..D];
  end;

  function SpanTo(C: WideChar; D: AnsiChar): TSysCharSet;
  begin
    Result := [C..D];
  end;

  function SpanConst(C: WideChar): TSysCharSet;
  begin
    Result := ['b'..C];
  end;

  function Passed(C, D: WideChar): TSysCharSet;
  begin
    Result := Copied([C, D]);
  end;

  function Added(C: WideChar): TSysCharSet;
  begin
    Result := ['x'];
    Result := Result + [C];
  end;

  function Included(C: WideChar): TSysCharSet;
  begin
    Result := ['x'];
    Include(Result, C);
  end;

  function Removed(C: WideChar): TSysCharSet;
  begin
    Result := All - [C];
  end;

  function Excluded(C: WideChar): TSysCharSet;
  begin
    Result := All;
    Exclude(Result, C);
  end;

  function InTwo(C, X, Y: WideChar): Boolean;
  begin
    if C in [X, Y] then
      Result := True
    else
      Result := False;
  end;

  function InSame(C: WideChar): Boolean;
  begin
    Result := C in [C];
  end;

  function InSpan(C, X, Y: WideChar): Boolean;
  begin
    Result := CharInSet(C, [X..Y]) and (C in [X..Y]);
  end;

  function InlineOne(C: WideChar): TSysCharSet; inline;
  begin
    Result := [C, '1'];
  end;

  { each element is evaluated once, and the set that is assigned
    may be read by them }
  procedure Effects;
  var
    Chars: TSysCharSet;
    Sets: array[0..1] of TSysCharSet;
    C: WideChar;
    I: Integer;
  begin
    Trace := '';
    Chars := [Traced('a'), Traced(#$E9), Traced('b')..Traced('d')];
    Same('traced', Chars, ['a'..'d', #$E9]);
    if Checked then
      { evaluated as other operands are, in Delphi mode the last one first }
      Check('once ' + Trace, Length(Trace) = 12)
    else
      Check('order ' + Trace, Trace = ' 61 E9 62 64');
    Chars := ['k'];
    Chars := ['m', FirstOf(Chars)];
    Same('reads the assignee', Chars, ['k', 'm']);
    Chars := [FirstOf(Chars)] + Chars;
    Same('reads it on the left', Chars, ['k', 'm']);
    for I := 0 to 1 do
    begin
      Sets[I] := ['z'];
      C := WideChar($E8 + I);
      Include(Sets[I], C);
      Sets[I] := Sets[I] + [C, WideChar(Ord(C) + 2)];
    end;
    Same('array 0', Sets[0], ['z', #$E8, #$EA]);
    Same('array 1', Sets[1], ['z', #$E9, #$EB]);
    Holder.Calls := 0;
    Include(Holder.Next^.Chars, Traced(#$E9));
    Same('through a call', Holder.Chars, [#$E9]);
    Exclude(Holder.Next^.Chars, Traced(#$E9));
    Same('exclude through a call', Holder.Chars, []);
    if not Checked then
    begin
      Include(Holder.Next^.Chars, Traced(#$AC00));
      Same('left out through a call', Holder.Chars, []);
      Check('calls', Holder.Calls = 3);
    end;
  end;

var
  C, D: WideChar;
  I, J, K: Integer;
  Bytes: TSysCharSet;
begin
  for I := Low(Units) to High(Units) do
  begin
    C := WideChar(Units[I]);
    Place := Prefix + IntToHex(Units[I], 4);
    if Checked and (Units[I] > $FF) then
    begin
      K := 0;
      try One(C); except on ERangeError do Inc(K); end;
      try Added(C); except on ERangeError do Inc(K); end;
      try Included(C); except on ERangeError do Inc(K); end;
      try Removed(C); except on ERangeError do Inc(K); end;
      try Excluded(C); except on ERangeError do Inc(K); end;
      try InlineOne(C); except on ERangeError do Inc(K); end;
      try InSame(C); except on ERangeError do Inc(K); end;
      try SpanConst(C); except on ERangeError do Inc(K); end;
      try InTwo('a', 'a', C); except on ERangeError do Inc(K); end;
      try Passed(C, 'a'); except on ERangeError do Inc(K); end;
      Check('range errors', K = 10);
      { asking whether it is in a set is no error }
      Check('in all', not (C in All));
      continue;
    end;
    Bytes := Range(Units[I], Units[I]);
    Same('one', One(C), Bytes);
    Same('added', Added(C), Bytes + ['x']);
    Same('included', Included(C), Bytes + ['x']);
    Same('removed', Removed(C), All - Bytes);
    Same('excluded', Excluded(C), All - Bytes);
    Same('inline', InlineOne(C), Bytes + ['1']);
    Same('span const', SpanConst(C), Range(Ord('b'), Units[I]));
    Check('in same', InSame(C) = (Units[I] <= $FF));
    Check('in all', (C in All) = (Units[I] <= $FF));
    for J := Low(Units) to High(Units) do
    begin
      if Checked and (Units[J] > $FF) then
        continue;
      D := WideChar(Units[J]);
      Place := Prefix + IntToHex(Units[I], 4) + ' ' + IntToHex(Units[J], 4);
      Same('two', Two(C, D), Bytes + Range(Units[J], Units[J]) + ['a']);
      Same('span', Span(C, D), Range(Units[I], Units[J]) + ['a']);
      Same('passed', Passed(C, D), Bytes + Range(Units[J], Units[J]));
      if Units[I] <= $FF then
        Same('span from', SpanFrom(AnsiChar(Units[I]), D), Range(Units[I], Units[J]));
      if Units[J] <= $FF then
        Same('span to', SpanTo(C, AnsiChar(Units[J])), Range(Units[I], Units[J]));
      for K := Low(Units) to High(Units) do
      begin
        Check('in two', InTwo(WideChar(Units[K]), C, D) =
          ((Units[K] <= $FF) and ((K = I) or (K = J))));
        Check('in span', InSpan(WideChar(Units[K]), C, D) =
          ((Units[K] <= $FF) and (Units[K] >= Units[I]) and (Units[K] <= Units[J])));
      end;
    end;
  end;
  Place := Prefix + 'effects';
  Effects;
end;
