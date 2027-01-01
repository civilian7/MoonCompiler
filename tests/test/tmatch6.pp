{$mode unleashed}
{ match as expression }
program tmatch6;

procedure TestBasic;
var
  x: Integer;
  s: String;
begin
  x := 2;
  s := match x of
    1: 'one';
    2: 'two';
    3: 'three';
    _: 'other';
  end;
  if s <> 'two' then Halt(1);
end;

procedure TestWithElse;
var
  x: Integer;
  s: String;
begin
  x := 99;
  s := match x of
    1: 'one';
    2: 'two';
  else
    'unknown';
  if s <> 'unknown' then Halt(2);
  { the value of ELSE ends the match: this END is the block's }
  begin
    x := 1;
    s := match x of
      1: 'one';
    else 'unknown'
  end;
  if s <> 'one' then Halt(4);
end;

procedure TestConditionBased;
var
  x: Integer;
  s: String;
begin
  x := 50;
  s := match
    x > 100: 'big';
    x > 10:  'medium';
    _:       'small';
  end;
  if s <> 'medium' then Halt(3);
end;

begin
  TestBasic;
  TestWithElse;
  TestConditionBased;
  WriteLn('OK');
end.
