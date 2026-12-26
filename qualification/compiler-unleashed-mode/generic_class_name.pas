program generic_class_name;

{ ClassName spells a generic as it was declared, whichever way it was
  specialized first: as a parent it was in upper case (TBASE<System.Byte>). }
{$ifdef FPC}{$mode unleashed}{$endif}
{$APPTYPE CONSOLE}

type
  TBase<T> = class
    V: T;
  end;

  TPlain = class(TBase<Byte>)
  end;

  TChild<T> = class(tbase<T>)
  end;

  TMixed<TKey, TVal> = class
  end;

  TOfTwo = class(TMixed<TBase<Byte>, TBase<Word>>)
  end;

  TOuter<T> = class
  type
    TInner = class
      V: T;
    end;
  end;

  TOfOuter = class(TOuter<Byte>)
  end;

  TBox<T> = class
  end;

begin
  Writeln(TPlain.ClassParent.ClassName, ' ', TBase<Byte>.ClassName, ' ', TBase<Int64>.ClassName);
  Writeln(TChild<Byte>.ClassName, ' ', TChild<Word>.ClassParent.ClassName);
  Writeln(TOfTwo.ClassParent.ClassName, ' ', TOfOuter.ClassParent.ClassName);
  Writeln(TBox<TBase<Word>>.ClassName, ' ', TPlain.ClassParent.ClassNameIs('TBase<System.Byte>'));
end.
