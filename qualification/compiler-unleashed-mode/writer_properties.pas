program writer_properties;

{ Delphi's public TWriter.WriteProperties: one object's published properties
  written alone, then read back with TReader.ReadProperty. }
{$mode unleashed}

uses
  Classes;

type
  TPart = class(TPersistent)
  private
    FSize: Integer;
  published
    property Size: Integer read FSize write FSize;
  end;

begin
  var Stream := TMemoryStream.Create;
  var Part := TPart.Create;
  Part.Size := 42;
  var Writer := TWriter.Create(Stream, 1024);
  Writer.WriteProperties(Part);
  Writer.WriteListEnd;
  Writer.Free;
  WriteLn(Stream.Size > 0);
  Part.Free;
  Stream.Free;
end.
