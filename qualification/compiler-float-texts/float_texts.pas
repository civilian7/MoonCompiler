{ Answers the questions of run_gate.py, one a line: "V text" and "S text" read a Double and a Single with Val,
  "D bits width places" and "F bits width places" write them with Str (width -1: none; places -1: none).
  Every kind of string must give the same answer. }
program float_texts;

{$mode delphi}{$H+}{$Q-}{$R-}

const
  Hex: array[0..15] of AnsiChar = '0123456789ABCDEF';

var
  Questions, Answers: Text;
  Line, Rest: ShortString;

function ToHex(Value: UInt64; Count: Integer): ShortString;
var
  I: Integer;
begin
  Result[0] := AnsiChar(Count);
  for I := Count downto 1 do
  begin
    Result[I] := Hex[Value and 15];
    Value := Value shr 4;
  end;
end;

function Next: ShortString;
var
  P: Integer;
begin
  P := Pos(' ', Rest);
  if P = 0 then
    P := Length(Rest) + 1;
  Result := Copy(Rest, 1, P - 1);
  Delete(Rest, 1, P);
end;

function NextNumber: Int64;
var
  Code: Integer;
begin
  Val(Next, Result, Code);
end;

procedure Same(Condition: Boolean; const Kind: ShortString);
begin
  if not Condition then
    Write(Answers, 'differs for ', Kind, ' ');
end;

procedure ReadDouble(const S: ShortString);
var
  A: AnsiString;
  U: UnicodeString;
  W: WideString;
  V1, V2, V3, V4: Double;
  B1: UInt64 absolute V1;
  B2: UInt64 absolute V2;
  B3: UInt64 absolute V3;
  B4: UInt64 absolute V4;
  C1, C2, C3, C4: Integer;
begin
  A := S;
  U := UnicodeString(A);
  W := U;
  Val(S, V1, C1);
  Val(A, V2, C2);
  Val(U, V3, C3);
  Val(W, V4, C4);
  Same((B1 = B2) and (C1 = C2), 'AnsiString');
  Same((B1 = B3) and (C1 = C3), 'UnicodeString');
  Same((B1 = B4) and (C1 = C4), 'WideString');
  WriteLn(Answers, ToHex(B1, 16), ' ', C1);
end;

procedure ReadSingle(const S: ShortString);
var
  A: AnsiString;
  U: UnicodeString;
  W: WideString;
  V1, V2, V3, V4: Single;
  B1: Cardinal absolute V1;
  B2: Cardinal absolute V2;
  B3: Cardinal absolute V3;
  B4: Cardinal absolute V4;
  C1, C2, C3, C4: Integer;
begin
  A := S;
  U := UnicodeString(A);
  W := U;
  Val(S, V1, C1);
  Val(A, V2, C2);
  Val(U, V3, C3);
  Val(W, V4, C4);
  Same((B1 = B2) and (C1 = C2), 'AnsiString');
  Same((B1 = B3) and (C1 = C3), 'UnicodeString');
  Same((B1 = B4) and (C1 = C4), 'WideString');
  WriteLn(Answers, ToHex(B1, 8), ' ', C1);
end;

procedure WriteDouble(Bits: UInt64; Width, Places: Integer);
var
  Value: Double absolute Bits;
  S: ShortString;
  A: AnsiString;
  U: UnicodeString;
begin
  if Places >= 0 then
  begin
    Str(Value:Width:Places, S);
    Str(Value:Width:Places, A);
    Str(Value:Width:Places, U);
  end
  else if Width >= 0 then
  begin
    Str(Value:Width, S);
    Str(Value:Width, A);
    Str(Value:Width, U);
  end
  else
  begin
    Str(Value, S);
    Str(Value, A);
    Str(Value, U);
  end;
  Same(A = AnsiString(S), 'AnsiString');
  Same(U = UnicodeString(AnsiString(S)), 'UnicodeString');
  WriteLn(Answers, S);
end;

procedure WriteSingle(Bits: Cardinal; Width, Places: Integer);
var
  Value: Single absolute Bits;
  S: ShortString;
  U: UnicodeString;
begin
  if Places >= 0 then
  begin
    Str(Value:Width:Places, S);
    Str(Value:Width:Places, U);
  end
  else if Width >= 0 then
  begin
    Str(Value:Width, S);
    Str(Value:Width, U);
  end
  else
  begin
    Str(Value, S);
    Str(Value, U);
  end;
  Same(U = UnicodeString(AnsiString(S)), 'UnicodeString');
  WriteLn(Answers, S);
end;

var
  Kind: AnsiChar;
  Bits: UInt64;
  Width: Integer;
begin
  Assign(Questions, ParamStr(1));
  Reset(Questions);
  Assign(Answers, ParamStr(2));
  Rewrite(Answers);
  while not Eof(Questions) do
  begin
    ReadLn(Questions, Line);
    Kind := Line[1];
    Rest := Copy(Line, 3, 255);
    case Kind of
      'V': ReadDouble(Rest);
      'S': ReadSingle(Rest);
    else
      Bits := UInt64(NextNumber);
      Width := NextNumber;
      if Kind = 'D' then
        WriteDouble(Bits, Width, NextNumber)
      else
        WriteSingle(Cardinal(Bits), Width, NextNumber);
    end;
  end;
  Close(Answers);
end.
