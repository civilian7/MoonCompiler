unit LazyKinds;

{ $LAZYRTTI: no persistent RTTI for these (non-class) types }
{$LAZYRTTI ON}

interface

type
  TLazyColor = (lcRed, lcGreen, lcBlue);
  PLazyPoint = ^TLazyPoint;
  TLazyPoint = record
    X, Y: Integer;
    Color: TLazyColor;
    Next: PLazyPoint;
  end;
  TLazyUnused = record
    A, B: Double;
  end;
  TLazyNamed = record
    Name: string;
    Color: TLazyColor;
  end;

implementation

end.
