unit TypeAttrs;

{ Attributes of types with a forward declaration, and of generic types. }
interface
type
  MarkAttribute = class(TCustomAttribute)
    Text: string;
    constructor Create(const A: string);
  end;
  NumAttribute = class(MarkAttribute)
    constructor Create(A: Integer; B: Boolean; const C: string);
  end;
  [Mark('fwd')] TFwd = class;
  [Mark('b-fwd')] TBoth = class;
  [Mark('same')] TSame = class;
  [Mark('m1'), Mark('m2')] [Mark('m3')] TMany = class;
  [Mark('i-fwd')] IFwd = interface;
  [Mark('ib-fwd')] IBoth = interface;
  TPlain = class;
  TUse = class A: TFwd; B: TBoth; C: IFwd; D: TPlain; end;
  TFwd = class end;
  [Mark('b-real')] TBoth = class end;
  [Mark('same')] TSame = class end;
  [Mark('m4')] [Mark('m5')] TMany = class end;
  IFwd = interface(IInterface) ['{A0000000-0000-0000-0000-000000000001}'] end;
  [Mark('ib-real')] IBoth = interface(IInterface) ['{A0000000-0000-0000-0000-000000000002}'] end;
  [Mark('p-real')] TPlain = class end;
  TOuter = class
  public type
    [Mark('n-fwd')] TNest = class;
    [Mark('nb-fwd')] TNestB = class;
    TNestUse = class F: TNest; end;
    TNest = class end;
    [Mark('nb-real')] TNestB = class end;
  end;
  { attributes before the forward and after an unrelated type }
  [Mark('x')] TX = class;
  TX = class end;
  [Mark('g-fwd')] TGen<T> = class;
  [Mark('gb-fwd')] TGenB<T> = class;
  TGen<T> = class V: T; end;
  [Mark('gb-real')] TGenB<T> = class V: T; end;
  [Mark('gself')] TGenSelf<T> = class Other: TGenSelf<T>; V: T; end;
  [Mark('gsf-fwd')] TGenSF<T> = class;
  TUseSF = class A: TGenSF<Word>; end;
  [Mark('gsf-real')] TGenSF<T> = class V: T; end;
  [Mark('gsg-fwd')] TGenSG<T> = class;
  TUseSG = class A: TGenSG<Word>; end;
  TGenSG<T> = class V: T; end;
  [Mark('grec'), Num(300, True, 'z')] TGenRec<T> = record V: T; end;
  [Mark('gint')] TGenInt<T> = interface ['{A0000000-0000-0000-0000-000000000003}'] end;
  [Mark('garr')] TGenArr<T> = array of T;
  TUnitUse = class R: TGenRec<Char>; end;
  [Mark('gp')] TGenP<T> = class V: T; end;
implementation
uses {$ifdef FPC}SysUtils{$else}System.SysUtils{$endif};
constructor NumAttribute.Create(A: Integer; B: Boolean; const C: string); begin Text := IntToStr(A) + BoolToStr(B, True) + C; end;
constructor MarkAttribute.Create(const A: string); begin Text := A; end;
end.
