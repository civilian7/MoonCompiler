{ The tables the linker cut are whole still. TypInfo of the toolchain does not set the variable, so this program sees what
  is left: the published method of a class with its parameters, and of a record what comes after its methods: its
  properties, and the pointer others refer to its RTTI through. }
{ %TARGET=win64 }
{$MODE OBJFPC}{$H+}{$MODESWITCH ADVANCEDRECORDS}
program method_rtti_pass_03;

uses
  TypInfo;

{$RTTI EXPLICIT METHODS([vcPublic, vcPublished]) PROPERTIES([vcPublic, vcPublished]) FIELDS([vcPublic, vcPublished])}

var
  ReadsMethods: Boolean; public name 'FPC_METHOD_RTTI_USED';

type
  {$M+}
  TThing = class
  public
    procedure First(A: Integer);
    function Second(const A: string; B: Double): string;
  published
    procedure Clicked(Sender: TObject; AKey: Word);
  public
    procedure Last;
  end;

  TPair = record
  private
    FLeft: Integer;
  public
    Right: string;
    function Sum(A, B: Integer): Integer;
    procedure Clear;
    property Left: Integer read FLeft write FLeft;
    property LeftAgain: Integer read FLeft;
  end;

  TUser = class
  private
    FPair: TPair;
  public
    property Pair: TPair read FPair write FPair;
  end;

procedure TThing.First(A: Integer); begin WriteLn(A); end;
function TThing.Second(const A: string; B: Double): string; begin Result := A; end;
procedure TThing.Clicked(Sender: TObject; AKey: Word); begin end;
procedure TThing.Last; begin end;
function TPair.Sum(A, B: Integer): Integer; begin Result := A + B; end;
procedure TPair.Clear; begin end;

var
  Methods: PExtendedMethodInfoTable;
  RecordMethods: PRecordMethodInfoTable;
  Props: PPropListEx;
  Count: Integer;
begin
  Count := GetMethodList(TThing, Methods, [], False);
  if Count <> 1 then
    Halt(1);
  if (Methods^[0]^.Name <> 'Clicked') or (Methods^[0]^.CodeAddress <> TThing.MethodAddress('Clicked')) then
    Halt(2);
  { the hidden Self is the first }
  if (Methods^[0]^.ParamCount <> 3) or (Methods^[0]^.Param[2]^.Name <> 'AKey') or
    (Methods^[0]^.Param[2]^.ParamType^ <> TypeInfo(Word)) then
    Halt(3);
  Count := GetMethodList(PTypeInfo(TypeInfo(TPair)), RecordMethods, []);
  if Count <> 0 then
    Halt(4);
  Count := GetPropListEx(PTypeInfo(TypeInfo(TPair)), Props, []);
  if Count <> 2 then
    Halt(5);
  if (Props^[0]^.Info^.Name <> 'Left') or (Props^[1]^.Info^.Name <> 'LeftAgain') then
    Halt(6);
  Count := GetPropListEx(PTypeInfo(TypeInfo(TUser)), Props, []);
  if (Count <> 1) or (Props^[0]^.Info^.PropType <> TypeInfo(TPair)) then
    Halt(7);
end.
