{ A range of WideChar constants was a range of the integers of their values: no
  character could be given to it, and in Delphi mode, where 'a' is a WideChar,
  nothing to a set of 'a'..'d'. Delphi 12.2 and 13 agree with the values
  (DELPHI_CHARS: SizeOf too). }
uses
  {$IFDEF FPC}TypInfo{$ELSE}System.TypInfo{$ENDIF};

type
  TLetter = 'a'..'d';
  THangul = #$AC00..#$D7A3;
  TMixed = 'a'..#$AC00;
  TLetters = set of TLetter;
  TSmall = set of 'a'..'d';
  TBig = set of 'A'..'z';
  TCounts = array[TLetter] of Integer;
  TPlainCounts = array['a'..'d'] of Integer;
  THangulRec = record
    case THangul of
      #$AC00: (A: Integer);
      #$AC01: (B: Byte);
  end;

const
  Known: TSmall = ['a', 'c'];
  First: THangul = #$AC00;

var
  Failures: Integer;
  Small: TSmall;
  Letters: TLetters;
  Big: TBig;
  Letter: TLetter;
  Hangul: THangul;
  Mixed: TMixed;
  Counts: TCounts;
  Plain: TPlainCounts;
  C: Char;
  Text: string;

procedure Check(Ok: Boolean; const What: string);
begin
  if Ok then
    Exit;
  WriteLn(What);
  Inc(Failures);
end;

function Has(S: TSmall; C: Char): Boolean;
begin
  Result := C in S;
end;

function Kind(C: Char): string; overload;
begin
  Result := 'char';
end;

function Kind(C: Integer): string; overload;
begin
  Result := 'integer';
end;

begin
  Small := ['a'];
  Letters := ['b'];
  Check(Small = ['a'], 'assigned');
  Small := ['a'..'c'];
  Small := Small + ['d'] - ['a'];
  Check(Small = ['b', 'c', 'd'], 'sum');
  Check(['b'] <= Small, 'subset');
  Check(Small * ['b', 'a'] = ['b'], 'product');
  Check(Has(['a'], 'a') and not Has([], 'a') and Has(Known, 'c') and not Has(Known, 'b'), 'argument');
  Include(Small, 'a');
  Exclude(Letters, 'b');
  Check(('a' in Small) and (Letters = []), 'include');
  Big := ['a', 'B'];
  C := 'B';
  Check((C in Big) and not ('C' in Big), 'big');
  Letter := 'b';
  {$IFDEF FPC}Include(Letters, Letter){$ELSE}Include(Letters, AnsiChar(Letter)){$ENDIF}; // Delphi wants an AnsiChar
  Check((Letters = ['b']) and (Letter in Letters), 'variable');

  Text := '';
  for Letter := 'a' to 'd' do
  begin
    Counts[Letter] := Ord(Letter);
    Plain[Letter] := 1;
    Text := Text + Letter;
  end;
  Check((Text = 'abcd') and (Counts['c'] = 99) and (Plain['d'] = 1) and (Length(Counts) = 4), 'array');
  Check((Low(TLetter) = 'a') and (High(TLetter) = 'd') and (Succ(Low(TLetter)) = 'b'), 'bounds');

  Hangul := #$AC01;
  Check((Ord(Hangul) = $AC01) and (First = #$AC00) and (Hangul > First), 'hangul');
  Check((High(THangul) = #$D7A3) and (SizeOf(THangul) = 2) and (SizeOf(TMixed) = 2), 'hangul bounds');
  Text := Hangul;
  Check((Length(Text) = 1) and (Ord(Text[1]) = $AC01), 'to string');
  C := Hangul;
  Check(C = #$AC01, 'to char');
  Mixed := 'z';
  Check((Mixed = 'z') and (Kind(Hangul) = 'char'), 'overload');
  case Hangul of
    #$AC00: Check(False, 'case');
    #$AC01..#$AC10: ;
  else
    Check(False, 'case else');
  end;
  Check(PTypeInfo(TypeInfo(THangul))^.Kind = {$IFDEF FPC}TypInfo{$ELSE}System.TypInfo{$ENDIF}.tkWChar, 'type kind');
  Check((GetTypeData(TypeInfo(THangul))^.MinValue = $AC00) and (GetTypeData(TypeInfo(THangul))^.MaxValue = $D7A3), 'type range');
  {$IFDEF DELPHI_CHARS}
  Check((SizeOf(TLetter) = 2) and (SizeOf(TSmall) = 32) and (SizeOf(TLetters) = 32), 'sizes');
  {$ENDIF}

  {$R+}
  try
    C := #$AC00;
    Dec(C);
    Hangul := C;
    Check(False, 'range');
  except
  end;

  if Failures = 0 then
    WriteLn('WIDECHAR_RANGE_OK');
  Halt(Failures);
end.
