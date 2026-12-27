program static_field_reject;
{$ifdef FPC}{$mode unleashed}{$asmmode intel}{$endif}
{$APPTYPE CONSOLE}

{ A class var has no place in the record. }

type
  TPoint = record
    X: Integer;
    class var Count: Integer;
    var Y: Integer;
  end;
  TBuffer = record
    Size: Integer;
    Data: array[] of Byte;
    class var Count: Integer;
  end;
  TOnlyStatic = record
    class var Count: Integer;
    var Data: array[] of Byte;
  end;
  TNested = record
    B: TBuffer;
    X: Integer;
  end;
  TDerived = record
    R: Integer;
    embed TPoint;
    property Shared: Integer read Count;
  end;
  TStored = class
    class var FKeep: Boolean;
    var FValue: Integer;
    property Value: Integer read FValue stored FKeep;
  end;

function Offset: NativeInt; assembler; nostackframe;
asm
  mov rax, TPoint.Count
end;

const
  Size = OffsetOf(TPoint.Count);

procedure Consts;
const
  Start: TPoint = (X: 1; Y: 2; Count: 3);
begin
end;

begin
  Consts;
end.
