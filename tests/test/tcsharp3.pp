{ with (...) behind a value, collection expressions, property patterns }
{$mode unleashed}
program tcsharp3;
uses ucapture, SysUtils, Classes, Generics.Collections;
type
  TFont = class Size: Integer; FN: string; property Name: string read FN write FN; end;
  TCust = class Name: string; Age: Integer; end;
  TBtn = class
    FCap: string; FFont: TFont; FTag: Integer; FOn: TNotifyEvent; FFn: TFunc<Integer, Integer>;
    L: Integer;
    constructor Create; destructor Destroy; override;
    procedure SetCap(const V: string);
    procedure SetBounds(A, B: Integer);
    function Two: Integer;
    property Caption: string read FCap write SetCap;
    property Font: TFont read FFont;
    property Tag: Integer read FTag write FTag;
    property OnClick: TNotifyEvent read FOn write FOn;
    property Fn: TFunc<Integer, Integer> read FFn write FFn;
  end;
  TOrder = class FTotal: Currency; Cust: TCust; Paid: Boolean; function GetTotal: Currency; property Total: Currency read GetTotal; end;
  TBig = class(TOrder) Kind: string; end;
  TPt = record X, Y: Integer; end;
  INamed = interface ['{11111111-2222-3333-4444-555555555555}'] function GetName: string; property Name: string read GetName; end;
  TNamed = class(TInterfacedObject, INamed) function GetName: string; end;
constructor TBtn.Create => FFont := TFont.Create;
destructor TBtn.Destroy; begin FFont.Free; inherited; end;
procedure TBtn.SetCap(const V: string) => FCap := '[' + V + ']';
procedure TBtn.SetBounds(A, B: Integer) => L := A * B;
function TBtn.Two: Integer; begin Inc(FTag, 2); Result := FTag; end;
function TOrder.GetTotal: Currency; begin Write('<t>'); Result := FTotal; end;
function TNamed.GetName: string => 'nm';
function Mk: TBtn => TBtn.Create with (Caption := 'mk', Tag := 3);
function Show(B: TBtn): string; begin Result := B.Caption + B.Tag.ToString + ' ' + B.Font.Size.ToString + B.Font.Name + ' ' + B.L.ToString; B.Free; end;
function Cls(O: TObject): string => match O of
    TBig (Kind: 'k', Total: > 5): 'bigk';
    TOrder (Cust.Name: 'kim'): 'kim';
    TOrder (Cust: (Age: 10..20)): 'teen';
    TOrder (Total: var T, Paid: True) when T > 3: 'paid' + CurrToStr(T);
    else 'other';
procedure AF; var S: TStringList; begin S := autofree ['x', 'y']; Writeln(S.CommaText); var Z: TList<Integer> := autofree [4, 5]; Writeln(Z.Count); begin var ZZ: TStringList := autofree TStringList.Create; ZZ.Add('q'); end; end;
function Pt(P: TPt): string => match P of (X: 0, Y: 0): 'origin'; (X: 0): 'yaxis'; (Y: > 5): 'high'; else 'pt';
begin
  StartCapture;
  Writeln(Show(TBtn.Create with (Caption := 'ok', Tag := 4, Font.Size := 12, Font.Name := 'f', SetBounds(3, 4), Two, Tag += 1)));
  Writeln(Show(Mk));
  var B := TBtn.Create with (Fn := X => X * 2, OnClick := (Sender) => Writeln('click ', TBtn(Sender).Caption));
  B with (Caption := 'again'); B.OnClick(B); Writeln(B.Fn(4)); B.Free;
  TBtn.Create with (Caption := 'x', Free);
  var P: TPt := (X: 1; Y: 2); var Q := P with (Y := 7); Writeln(P.X, P.Y, Q.X, Q.Y);
  var O := TBig.Create; O.FTotal := 10; O.Kind := 'k';
  var OO: TObject := O;
  if OO is TOrder (Total: > 1000) then Writeln('no') else Writeln('small');
  if OO is TOrder (Total: 5..20, Paid: False) var W then Writeln('mid ', W.Total:0:1);
  if (OO is TBig (Kind: 'k')) and not (OO is TBig (Kind: 'z')) then Writeln('k');
  if OO is TOrder (Cust.Name: 'kim') then Writeln('bad') else Writeln('nocust');
  Writeln(Cls(OO)); O.Kind := ''; O.Cust := TCust.Create; O.Cust.Name := 'kim'; Writeln(Cls(OO)); O.Cust.Name := ''; O.Cust.Age := 15; Writeln(Cls(OO)); O.Cust.Age := 1; O.Paid := True; Writeln(Cls(OO)); Writeln(Cls(nil), Cls(O.Cust));
  P.X := 0; Writeln(Pt(P)); P.Y := 0; Writeln(Pt(P)); P.X := 1; Writeln(Pt(P)); P.Y := 6; Writeln(Pt(P));
  O.Cust.Free; O.Free;
  var N: INamed := TNamed.Create; var U: IInterface := N; if U is INamed (Name: 'nm') then Writeln('intf');
  var L: TList<Integer> := [1, 2, 3]; var A: TArray<Integer> := [0, ..L, 9]; for var I in A do Write(I, ' '); Writeln;
  L.Free; L := [..A, 7, 8, ..A]; Writeln(L.Count, L[6]); L.Free;
  var D: TDictionary<string, Integer> := ['a': 1, 'b': 2]; Writeln(D['b'], D.Count); D.Free;
  AF;
  var E: TArray<Integer> := []; var C: TArray<Integer> := [..A, ..E]; C[0] := 77; Writeln(A[0], C[0]);
  var G := [..A]; G[0] := 5; Writeln(A[0], Length([..A, 1]));
  var LL: TObjectList<TStringList> := [['a', 'b'], ['c']]; Writeln(LL.Count, LL[0].Count); LL.Free;
  var Em: TList<string> := []; Writeln(Em.Count); Em.Free;
  CheckCapture(
    '[ok]7 12f 12'#10 +
    '[mk]3 0 0'#10 +
    'click [again]'#10 +
    '8'#10 +
    '1217'#10 +
    '<t>small'#10 +
    '<t>mid <t>10.0'#10 +
    'k'#10 +
    'nocust'#10 +
    '<t>bigk'#10 +
    'kim'#10 +
    'teen'#10 +
    '<t>paid10'#10 +
    'otherother'#10 +
    'yaxis'#10 +
    'origin'#10 +
    'pt'#10 +
    'high'#10 +
    'intf'#10 +
    '0 1 2 3 9 '#10 +
    '128'#10 +
    '22'#10 +
    'x,y'#10 +
    '2'#10 +
    '077'#10 +
    '06'#10 +
    '22'#10 +
    '0'#10);
end.
