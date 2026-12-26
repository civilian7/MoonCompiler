program nested_param_in_anonymous;
{ Routines nested in an anonymous function read its const, var and value
  parameters. With register variables (-O2) the address of a const record was
  kept in a register of the anonymous function, where the nested routine
  cannot reach it: internal error 200409241. The values are those of Delphi 13
  Win64. }
{$mode unleashed}

type
  TBig = record A, B, C: Int64; function Sum: Int64; end;
  TSmall = record A: Integer; end;
  TArr = array[0..4] of Integer;
  TText = string[20];
  TProc4 = reference to procedure(const ABig: TBig; const ASmall: TSmall; const AArr: TArr; const AText: TText; AValue: TBig; var ARef: TBig; AInt: Integer; ANum: Double);
  TFun = reference to function(const ABig: TBig): TBig;
function TBig.Sum: Int64; begin Result := A + B + C; end;
function Make(AKeep: Integer): TProc4;
begin
  Result := procedure(const ABig: TBig; const ASmall: TSmall; const AArr: TArr; const AText: TText; AValue: TBig; var ARef: TBig; AInt: Integer; ANum: Double)
    function Inner(I: Integer): Int64;
      function Deep: Int64; begin Result := ABig.C * 1000 + ARef.C; end;
    begin
      Result := ABig.Sum + ASmall.A + AArr[I] + Length(AText) + AValue.Sum + ARef.Sum + AInt + Round(ANum) + AKeep;
      if I = 1 then Inc(Result, Deep);
      ARef.A := I;
    end;
  begin
    var S := '';
    for var I := 0 to 2 do WriteLn(Inner(I), ' ', ABig.A + AValue.B + AInt);
    try WriteLn(Inner(3)); finally WriteLn(ABig.B); end;
  end;
end;
function MakeF: TFun;
begin
  Result := function(const ABig: TBig): TBig
    procedure Fill; begin Result.A := ABig.C; Result.C := ABig.A; end;
  begin
    Result := ABig;
    Fill;
  end;
end;
var B, V, R: TBig; S: TSmall; A: TArr;
begin
  B.A := 1; B.B := 2; B.C := 3; V.A := 10; V.B := 20; V.C := 30; R.A := 100; R.B := 200; R.C := 300; S.A := 5;
  for var I := 0 to 4 do A[I] := I * 7;
  Make(9)(B, S, A, 'text', V, R, 11, 2.0);
  WriteLn(R.A);
  var Q := MakeF()(B);
  WriteLn(Q.A, ' ', Q.B, ' ', Q.C);
end.
