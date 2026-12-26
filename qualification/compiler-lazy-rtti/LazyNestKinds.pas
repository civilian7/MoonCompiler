unit LazyNestKinds;

{ $LAZYRTTI: the types of LazyNested.pas, as FORMATETC in Win32.Core.Shell }
{$LAZYRTTI ON}

interface

type
  TNestInner = record
    Low, High: Int64;
  end;
  TNestFormat = record
    Format: Word;
    Device: Pointer;
    Aspect: Cardinal;
    Index: Integer;
    Inner: TNestInner;
  end;

implementation

end.
