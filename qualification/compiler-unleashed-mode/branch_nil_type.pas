{ nil in front of another value of an if, case, match or try expression: the
  type of that value, as with nil behind it. As a Pointer the result did not
  count an interface, a dynamic array or a function reference: with two of them
  in one routine the first pointed to a released one. A destroyed object keeps
  its memory here and answers DEAD. }
program branch_nil_type;

{$mode unleashed}

uses SysUtils;

type
  ITag = interface
    function Tag: string;
  end;
  TTag = class(TInterfacedObject, ITag)
    Dead: Boolean;
    Number: Integer;
    constructor Create(ANumber: Integer);
    destructor Destroy; override;
    procedure FreeInstance; override;
    function Tag: string;
  end;
  TBase = class
    procedure Hello;
  end;
  TBaseClass = class of TBase;
  TText = reference to function: string;
  TEvent = procedure of object;

var
  Live, Made: Integer;
  B: Boolean;
  N: Integer;
  Number: Integer = 7;
  Base: TBase;

constructor TTag.Create(ANumber: Integer);
begin
  Number := ANumber;
  Inc(Live);
end;

destructor TTag.Destroy;
begin
  Dec(Live);
  inherited;
end;

procedure TTag.FreeInstance;
begin
  Dead := True;
end;

function TTag.Tag: string;
begin
  Result := if Dead then 'DEAD ' else IntToStr(Number) + ' ';
end;

procedure TBase.Hello;
begin
  Write('hello ');
end;

function Make: ITag;
begin
  Inc(Made);
  Result := TTag.Create(Made);
end;

function MakeList: TArray<Integer>;
begin
  SetLength(Result, 3);
  Result[2] := 7;
end;

function MakeText: TText;
begin
  var Kept := Make;
  Result := function: string begin Result := Kept.Tag; end;
end;

procedure Both(const X, Y: ITag);
begin
  Write(X.Tag, Y.Tag);
end;

{ nil in front, then nil behind }
procedure Interfaces;
begin
  var A := if B then nil else Make;
  var C := if B then nil else Make;
  Write(A.Tag, C.Tag);
  Both(if B then nil else Make, if B then nil else Make);
  var D := if not B then Make else nil;
  var E := if not B then Make else nil;
  Write(D.Tag, E.Tag);
end;

procedure CaseMatchTry;
begin
  var A := case N of 1: nil; 2: nil; 3: Make else nil;
  var C := case N of 1: nil; 2: nil; 3: Make else nil;
  var D := match N of 1: nil; 2: nil; 3: Make; else nil;
  var E := match N of 1: nil; 2: nil; 3: Make; else nil;
  var F := try (if StrToInt('x') = 0 then nil else Make) except on EAbort do nil else Make;
  var G := if N = 1 then nil else if N = 2 then nil else Make;
  Write(A.Tag, C.Tag, D.Tag, E.Tag, F.Tag, G.Tag);
end;

procedure Others;
begin
  var List := if B then nil else MakeList;
  var Second := if B then nil else MakeList;
  Second[2] := 9;
  Write(List[2], Second[2], ' ');
  var Text := if B then nil else MakeText;
  var Text2 := if B then nil else MakeText;
  Write(Text(), Text2());
  var AClass := if B then nil else TBaseClass(TBase);
  var AnObject := if B then nil else Base;
  AnObject.Hello;
  var Event := if B then nil else TEvent(@Base.Hello);
  Event();
  var Address := if B then nil else @Number;
  var Numbers := if B then nil else [1, 2, 70000];
  WriteLn(AClass.ClassName, ' ', PInteger(Address)^, ' ', Numbers[2]);
  { nil alone stays a Pointer, and is nil in the other branch }
  var Nothing := if B then nil else nil;
  var Empty := if B then Make else nil;
  var Empty2 := if not B then nil else Make;
  WriteLn(Nothing = nil, ' ', Empty = nil, ' ', Empty2 = nil, ' ', SizeOf(Nothing));
end;

begin
  Base := TBase.Create;
  N := 3;
  Interfaces;
  WriteLn(Live);
  CaseMatchTry;
  WriteLn(Live);
  Others;
  WriteLn(Live);
end.
