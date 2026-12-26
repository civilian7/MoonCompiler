program type_attrs;
{$APPTYPE CONSOLE}
uses {$ifdef FPC}SysUtils, Rtti, TypInfo{$else}System.SysUtils, System.Rtti, System.TypInfo{$endif}, TypeAttrs;
type
  [Mark('impl')] TLocal = class;
  TLocal = class end;
procedure Show(const N: string; Info: Pointer);
var C: TRttiContext; A: TCustomAttribute; S: string;
begin
  C := TRttiContext.Create;
  for A in C.GetType(Info).GetAttributes do
    if A is MarkAttribute then S := S + ' ' + MarkAttribute(A).Text else S := S + ' ?' + A.ClassName;
  WriteLn(N, ':', S);
end;
begin
  Show('TFwd', TypeInfo(TFwd)); Show('TBoth', TypeInfo(TBoth)); Show('TSame', TypeInfo(TSame)); Show('TMany', TypeInfo(TMany));
  Show('IFwd', TypeInfo(IFwd)); Show('IBoth', TypeInfo(IBoth)); Show('TPlain', TypeInfo(TPlain));
  Show('TNest', TypeInfo(TOuter.TNest)); Show('TNestB', TypeInfo(TOuter.TNestB)); Show('TX', TypeInfo(TX)); Show('TUse', TypeInfo(TUse));
  Show('TGen<Integer>', TypeInfo(TGen<Integer>)); Show('TGenB<Integer>', TypeInfo(TGenB<Integer>)); 
  Show('self', TypeInfo(TGenSelf<Integer>)); Show('selfbyte', TypeInfo(TGenSelf<Byte>)); Show('sfw', TypeInfo(TGenSF<Word>)); Show('sfi', TypeInfo(TGenSF<Integer>));
  Show('sgw', TypeInfo(TGenSG<Word>)); Show('sgi', TypeInfo(TGenSG<Integer>)); 
  Show('rec', TypeInfo(TGenRec<Char>)); Show('reci', TypeInfo(TGenRec<Integer>)); Show('int', TypeInfo(TGenInt<Integer>)); Show('arr', TypeInfo(TGenArr<Integer>));
  Show('TGenP<Integer>', TypeInfo(TGenP<Integer>));
  Show('TLocal', TypeInfo(TLocal));
end.
