program host;

uses
  SysUtils, Classes, Generics.Collections,
  Trace, BaseUnit, MidUnit, TopUnit;

type
  TCat = class(TAnimal)
  public
    function Sound: string; override;
  end;

  THostError = class(Exception);

  TWorker = class(TThread)
  public
    Seen: Integer;
    Raised: string;
  protected
    procedure Execute; override;
  end;

function TCat.Sound: string;
begin
  Result := 'meow';
end;

procedure TWorker.Execute;
begin
  { a thread variable of a package: its own value in this thread }
  Seen := PerThread;
  PerThread := 5;
  Inc(Seen, PerThread * 10);
  Raised := Guarded(
    procedure
    begin
      FailDeep;
    end);
end;

function Translate(Name: AnsiString; Value: string; Hash: LongInt; Arg: Pointer): string;
begin
  if Value = 'hello' then
    Result := 'annyeong'
  else
    Result := Value;
end;

var
  Animals: TObjectList<TAnimal>;
  Animal: TAnimal;
  Greet: IGreet;
  Dog: TDog;
  Box: TBox<string>;
  Ints: TBox<Integer>;
  Names: TNames;
  Worker: TWorker;
  Text: string;
  I: Integer;
begin
  WriteLn('init ', Noted);

  Animals := TObjectList<TAnimal>.Create;
  Animals.Add(TCat.Create);
  Animals.Add(TDog.Create);
  Animals.Add(PuppyClass.Create);
  for Animal in Animals do
    WriteLn(Animal.Describe, ' dog=', Animal is TDog, ' puppy=', Animal is TPuppy,
      ' animal=', TObject(Animal) is TAnimal, ' greet=', Animal.GetInterfaceEntry(IGreet) <> nil,
      ' legs=', Length(Animal.Legs));
  WriteLn('as ', (Animals[2] as TDog).Greet('puppy'), ' parent=', Animals[2].ClassParent.ClassName,
    ' grandparent=', Animals[2].ClassParent.ClassParent = TAnimal);
  try
    Dog := Animals[0] as TDog;
    WriteLn('as cat passed ', Dog.ClassName);
  except
    on E: EInvalidCast do
      WriteLn('as cat refused');
  end;
  WriteLn('created ', Created);
  Animals.Free;

  Greet := NewDog;
  WriteLn('interface ', Greet.Greet('host'));
  Greet := nil;

  Box := Words;
  Box.Add('three');
  WriteLn('box ', Box.Count, ' ', Box.Last);
  Box.Free;
  Ints := TBox<Integer>.Create;
  Ints.Add(41);
  Ints.Add(42);
  WriteLn('ints ', Ints.Count, ' ', Ints.Last);
  Ints.Free;

  Names := TNames.Create;
  Names.Add('a');
  Names.Add('b');
  WriteLn('names ', Names.Joined, ' ', TObject(Names) is TStringList);
  Names.Free;

  Text := '';
  for I := 1 to 100000 do
    Text := IntToStr(I) + '-' + Copy(Text, 1, 40);
  WriteLn('strings ', Copy(Text, 1, 20), ' ', Length(Text));
  WriteLn('array ', Total(Numbers(1000)));

  WriteLn('deep: ', Guarded(
    procedure
    begin
      FailDeep;
    end));
  try
    FailDeep;
  except
    on E: EBase do
      WriteLn('host catches ', E.ClassName, ': ', E.Message);
  end;
  try
    RaiseMid;
  except
    on E: THostError do
      WriteLn('wrong handler');
    on E: EMid do
      WriteLn('host catches EMid: ', E.Message);
  end;
  WriteLn(CatchMid);
  WriteLn('host raise in package frames: ', Guarded(
    procedure
    begin
      raise THostError.Create('from the host');
    end));
  WriteLn('rtl raise: ', Guarded(
    procedure
    begin
      StrToInt('x');
    end));

  PerThread := 1;
  Worker := TWorker.Create(False);
  Worker.WaitFor;
  WriteLn('thread ', Worker.Seen, ' main ', PerThread);
  WriteLn('thread raise: ', Worker.Raised);
  Worker.Free;

  WriteLn('resource ', Greeting, ' ', SGreeting);
  SetResourceStrings(Translate, nil);
  WriteLn('translated ', Greeting, ' ', SGreeting);
  WriteLn('host done');
end.
