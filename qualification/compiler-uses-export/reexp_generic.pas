program reexp_generic;

{$mode unleashed}

uses
  ReexpGen, ReexpBundle;

type
  TOwn<T> = class
    class function Name: string; static;
  end;

class function TOwn<T>.Name: string;
begin
  Result := Who;
end;

begin
  WriteLn(Here, ' ', TGen<Word>.Name, ' ', TOwn<Word>.Name, ' ', Who);
end.
