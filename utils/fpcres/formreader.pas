{
    Resource reader for the Lumi platform's form files (.form)

    A unit's $R *.form directive links its form file as Delphi's $R *.dfm does
    its .dfm: an RCDATA resource named by the form's class, in upper case (the
    header "form Form1: TForm1" gives TFORM1). The text goes in as it is
    (UTF-8; the form library reads it). The file's own name goes beside it, a
    FORMFILE resource of the same name, for the diagnostics of a form check.

    See the file COPYING.FPC, included in this distribution,
    for details about the copyright.
 **********************************************************************}

unit formreader;

{$MODE OBJFPC} {$H+}

interface

uses
  Classes, SysUtils, resource;

type
  TFormResourceReader = class(TAbstractResourceReader)
  private
    function ClassNameOf(aStream: TStream): ansistring;
  protected
    function GetExtensions: string; override;
    function GetDescription: string; override;
    procedure Load(aResources: TResources; aStream: TStream); override;
    function CheckMagic(aStream: TStream): boolean; override;
  public
    constructor Create; override;
  end;

implementation

uses
  resfactory, closablefilestream;

{ the class the header names: the first line (blank lines, // comments and "format n" before it) that is
  "form Name: TClass ..." - its TClass; '' when there is none }
function TFormResourceReader.ClassNameOf(aStream: TStream): ansistring;
var
  Start: int64;
  Text: ansistring;
  Lines: TStringList;
  Line: ansistring;
  I, Colon, Stop: integer;
begin
  Result := '';
  Start := aStream.Position;
  SetLength(Text, aStream.Size - Start);
  if Length(Text) > 0 then
    aStream.ReadBuffer(Text[1], Length(Text));
  aStream.Position := Start;
  { a UTF-8 BOM }
  if Copy(Text, 1, 3) = #$EF#$BB#$BF then
    Delete(Text, 1, 3);
  Lines := TStringList.Create;
  try
    Lines.Text := Text;
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Trim(Lines[I]);
      if (Line = '') or (Copy(Line, 1, 2) = '//') or (Copy(Line, 1, 7) = 'format ') then
        Continue;
      if Copy(Line, 1, 5) <> 'form ' then
        Exit;
      Colon := Pos(':', Line);
      if Colon = 0 then
        Exit;
      Line := Trim(Copy(Line, Colon + 1, MaxInt));
      Stop := 1;
      while (Stop <= Length(Line)) and (Line[Stop] in ['A'..'Z', 'a'..'z', '0'..'9', '_', '.']) do
        Inc(Stop);
      Exit(Copy(Line, 1, Stop - 1));
    end;
  finally
    Lines.Free;
  end;
end;

function TFormResourceReader.GetExtensions: string;
begin
  Result := '.form';
end;

function TFormResourceReader.GetDescription: string;
begin
  Result := 'Lumi form file resource reader';
end;

procedure TFormResourceReader.Load(aResources: TResources; aStream: TStream);
var
  FormClass: ansistring;
  TextType, FileType, NameDesc: TResourceDesc;
  Text, Res: TAbstractResource;
  FileName: ansistring;
begin
  FormClass := ClassNameOf(aStream);
  if FormClass = '' then
    raise EResourceReaderWrongFormatException.Create('');
  NameDesc := TResourceDesc.Create(TResName(UpperCase(FormClass)));
  TextType := TResourceDesc.Create(TResID(RT_RCDATA));
  FileType := TResourceDesc.Create(TResName('FORMFILE'));
  try
    Text := TResourceFactory.CreateResource(TextType, NameDesc);
    Text.RawData.CopyFrom(aStream, aStream.Size - aStream.Position);
    aResources.Add(Text);
    { the file's name (the stream fpcres opened on it) }
    FileName := '';
    if aStream is TClosableFileStream then
      FileName := ExtractFileName(TClosableFileStream(aStream).FileName);
    if FileName <> '' then
    begin
      Res := TResourceFactory.CreateResource(FileType, NameDesc);
      Res.RawData.WriteBuffer(FileName[1], Length(FileName));
      aResources.Add(Res);
    end;
  finally
    FileType.Free;
    TextType.Free;
    NameDesc.Free;
  end;
end;

{ the base's is abstract: nothing to set up }
constructor TFormResourceReader.Create;
begin
end;

function TFormResourceReader.CheckMagic(aStream: TStream): boolean;
begin
  Result := ClassNameOf(aStream) <> '';
end;

initialization
  TResources.RegisterReader('.form', TFormResourceReader);

end.
