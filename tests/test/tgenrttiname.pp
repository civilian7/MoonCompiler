{ The RTTI name of a type made from a generic is the one a reader knows, as Delphi 13 writes it, and the ClassName of
  a class is the same. A type inside another has the outer one in front. }
{$ifdef fpc}{$mode unleashed}{$endif}
program tgenrttiname;
{$ifdef mswindows}{$apptype console}{$endif}

uses
  typinfo;

type
  TRec<T> = record V: T; end;
  TEn = (ea, eb);
  IG<T> = interface end;
  TFn<T> = reference to function: T;
  TEv<T> = procedure(X: T) of object;
  TPr<T> = procedure(X: T);
  TArr<T> = array of T;
  TNode = class end;
  TBase<T> = class end;
  TKid = class(TBase<Byte>) end;
  TPair2<K, V> = class end;
  TOuter<T> = class
  type
    TInner = class end;
    TInRec = record X: T; end;
    TInEn = (ex, ey);
    TDeep<K> = class end;
  end;
  TPlain = class
  type
    TIn = class end;
    TInG<T> = class end;
  end;

var
  Failed: Boolean;

procedure Check(const AGot, AExpected: string);
begin
  if AGot = AExpected then
    Exit;
  WriteLn('got ', AGot, ', expected ', AExpected);
  Failed := True;
end;

procedure Name(AInfo: Pointer; const AExpected: string);
begin
  Check(string(PTypeInfo(AInfo)^.Name), AExpected);
end;

begin
  Name(TypeInfo(TRec<Byte>), 'TRec<System.Byte>');
  Name(TypeInfo(TRec<TEn>), 'TRec<tgenrttiname.TEn>');
  Name(TypeInfo(TRec<TRec<Byte>>), 'TRec<tgenrttiname.TRec<System.Byte>>');
  Name(TypeInfo(IG<Byte>), 'IG<System.Byte>');
  Name(TypeInfo(TFn<Byte>), 'TFn<System.Byte>');
  Name(TypeInfo(TEv<Byte>), 'TEv<System.Byte>');
  Name(TypeInfo(TPr<Byte>), 'TPr<System.Byte>');
  Name(TypeInfo(TArr<Byte>), 'TArr<System.Byte>');
  Name(TypeInfo(TArr<TArr<TNode>>), 'TArr<tgenrttiname.TArr<tgenrttiname.TNode>>');
  Name(TypeInfo(TBase<TNode>), 'TBase<tgenrttiname.TNode>');
  Check(TBase<TNode>.ClassName, 'TBase<tgenrttiname.TNode>');
  Name(TypeInfo(TKid), 'TKid');
  Name(TypeInfo(TPair2<Byte, TNode>), 'TPair2<System.Byte,tgenrttiname.TNode>');
  Name(TypeInfo(TOuter<Byte>.TInner), 'TOuter<System.Byte>.TInner');
  Check(TOuter<Byte>.TInner.ClassName, 'TOuter<System.Byte>.TInner');
  Name(TypeInfo(TOuter<Byte>.TInRec), 'TOuter<System.Byte>.TInRec');
  Name(TypeInfo(TOuter<Byte>.TInEn), 'TOuter<System.Byte>.TInEn');
  Name(TypeInfo(TOuter<Byte>.TDeep<Byte>), 'TOuter<System.Byte>.TDeep<System.Byte>');
  Check(TOuter<Byte>.TDeep<Byte>.ClassName, 'TOuter<System.Byte>.TDeep<System.Byte>');
  Name(TypeInfo(TPlain.TIn), 'TPlain.TIn');
  Check(TPlain.TIn.ClassName, 'TPlain.TIn');
  Name(TypeInfo(TPlain.TInG<Byte>), 'TPlain.TInG<System.Byte>');
  Check(TPlain.TInG<Byte>.ClassName, 'TPlain.TInG<System.Byte>');
  Name(TypeInfo(TRec<TOuter<Byte>.TInner>), 'TRec<tgenrttiname.TOuter<System.Byte>.TInner>');
  if Failed then
    Halt(1);
  WriteLn('ok');
end.
