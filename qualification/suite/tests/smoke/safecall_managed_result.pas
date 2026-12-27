program safecall_managed_result;
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}
{$IFDEF FPC}{$mode delphi}{$modeswitch unicodestrings}{$H+}{$ENDIF}
{ The managed result of a safecall function is the [out, retval] parameter of
  a COM method.  A method built by another compiler overwrites that storage
  without looking at it, so the caller has to release the value it holds, and
  a caller of another compiler may pass storage that holds anything, so a
  function of ours must not look at it either.  The same calls run against

  - Foreign: a method table filled with stdcall functions that overwrite the
    result as a C++ object does, and
  - Own: a class whose methods are declared safecall.

  Every form runs many times and must leave no object, no memory block and
  (WideString is allocated by the system on Windows) no private memory. }
uses
  {$IFDEF MSWINDOWS}Windows,{$ENDIF}
  SysUtils, Variants;

const
  WideLength = 50000;
  Rounds = 200;

type
  ITracked = interface
    ['{6C0A4B0E-6B1D-4C36-9A53-6B7C0F6B1A01}']
    function Number: Integer;
  end;

  TTracked = class(TInterfacedObject, ITracked)
    FNumber: Integer;
    constructor Create(ANumber: Integer);
    destructor Destroy; override;
    function Number: Integer;
  end;

  TTrackedArray = array of ITracked;

  TBox = record
    Item: ITracked;
    Text: string;
    Count: Integer;
  end;

  ISource = interface
    ['{6C0A4B0E-6B1D-4C36-9A53-6B7C0F6B1A02}']
    function GetWide: WideString; safecall;
    function GetAny: OleVariant; safecall;
    function GetItem: ITracked; safecall;
    function GetList: TTrackedArray; safecall;
    function GetText: string; safecall;
    function GetBox: TBox; safecall;
    function EchoWide(const Value: WideString): WideString; safecall;
    function EchoAny(const Value: OleVariant): OleVariant; safecall;
    function EchoItem(const Value: ITracked): ITracked; safecall;
    function EchoList(const Value: TTrackedArray): TTrackedArray; safecall;
    function EchoText(const Value: string): string; safecall;
    function EchoBox(const Value: TBox): TBox; safecall;
    function Next: ISource; safecall;
    function FailWide: WideString; safecall;
    function FailItem: ITracked; safecall;
    { more arguments than registers }
    function Join(A, B, C, D, E, F: Integer; const Value: WideString): WideString; safecall;
    function GetEntry(Index: Integer): WideString; safecall;
    property Wide: WideString read GetWide;
    property Entry[Index: Integer]: WideString read GetEntry;
  end;

  TOwn = class(TInterfacedObject, ISource)
    constructor Create;
    destructor Destroy; override;
    function SafeCallException(ExceptObject: TObject; ExceptAddr: {$IFDEF FPC}CodePointer{$ELSE}Pointer{$ENDIF}): HResult; override;
    function GetWide: WideString; safecall;
    function GetAny: OleVariant; safecall;
    function GetItem: ITracked; safecall;
    function GetList: TTrackedArray; safecall;
    function GetText: string; safecall;
    function GetBox: TBox; safecall;
    function EchoWide(const Value: WideString): WideString; safecall;
    function EchoAny(const Value: OleVariant): OleVariant; safecall;
    function EchoItem(const Value: ITracked): ITracked; safecall;
    function EchoList(const Value: TTrackedArray): TTrackedArray; safecall;
    function EchoText(const Value: string): string; safecall;
    function EchoBox(const Value: TBox): TBox; safecall;
    function Next: ISource; safecall;
    function FailWide: WideString; safecall;
    function FailItem: ITracked; safecall;
    function Join(A, B, C, D, E, F: Integer; const Value: WideString): WideString; safecall;
    function GetEntry(Index: Integer): WideString; safecall;
  end;

  PForeign = ^TForeign;
  TForeign = record
    Table: Pointer;
    RefCount: Integer;
  end;

  THolder = class
    Wide: WideString;
    Item: ITracked;
    Any: OleVariant;
  end;

var
  Failures: Integer;
  Live: Integer;
  Blocks: Integer;
  OldManager: TMemoryManager;
  ForeignTable: array[0..19] of Pointer;
  GlobalWide: WideString;
  GlobalAny: OleVariant;
  GlobalItem: ITracked;
  GlobalList: TTrackedArray;
  GlobalText: string;
  GlobalBox: TBox;

procedure Check(const Name: string; Condition: Boolean);
begin
  if not Condition then
  begin
    WriteLn('FAIL ', Name);
    Inc(Failures);
  end;
end;

function CountingGetMem(Size: {$IFDEF FPC}PtrUInt{$ELSE}NativeInt{$ENDIF}): Pointer;
begin
  Inc(Blocks);
  Result := OldManager.GetMem(Size);
end;

function CountingFreeMem(P: Pointer): {$IFDEF FPC}PtrUInt{$ELSE}Integer{$ENDIF};
begin
  if P <> nil then
    Dec(Blocks);
  Result := OldManager.FreeMem(P);
end;

{$IFDEF FPC}
function CountingFreeMemSize(P: Pointer; Size: PtrUInt): PtrUInt;
begin
  if P <> nil then
    Dec(Blocks);
  Result := OldManager.FreeMemSize(P, Size);
end;

function CountingReallocMem(var P: Pointer; Size: PtrUInt): Pointer;
begin
  if P = nil then
    Inc(Blocks);
  if Size = 0 then
    Dec(Blocks);
  Result := OldManager.ReallocMem(P, Size);
end;
{$ENDIF}

{$IFDEF FPC}
function CountingAllocMem(Size: PtrUInt): Pointer;
begin
  Inc(Blocks);
  Result := OldManager.AllocMem(Size);
end;
{$ELSE}
function CountingAllocMem(Size: NativeInt): Pointer;
begin
  Inc(Blocks);
  Result := OldManager.AllocMem(Size);
end;
{$ENDIF}

procedure CountBlocks;
var
  Manager: {$IFDEF FPC}TMemoryManager{$ELSE}TMemoryManagerEx{$ENDIF};
begin
  GetMemoryManager(Manager);
  OldManager := Manager;
  Manager.GetMem := CountingGetMem;
  Manager.FreeMem := CountingFreeMem;
  Manager.AllocMem := CountingAllocMem;
{$IFDEF FPC}
  Manager.FreeMemSize := CountingFreeMemSize;
  Manager.ReallocMem := CountingReallocMem;
{$ENDIF}
  SetMemoryManager(Manager);
end;

{$IFDEF MSWINDOWS}
type
  TMemoryCounters = record
    Size, PageFaults: Cardinal;
    Sizes: array[0..8] of NativeUInt;
  end;

function K32GetProcessMemoryInfo(Process: THandle; out Counters: TMemoryCounters;
  Size: Cardinal): LongBool; stdcall; external 'kernel32.dll';

function PrivateBytes: Int64;
var
  Counters: TMemoryCounters;
begin
  FillChar(Counters, SizeOf(Counters), 0);
  Counters.Size := SizeOf(Counters);
  K32GetProcessMemoryInfo(GetCurrentProcess, Counters, SizeOf(Counters));
  Result := Counters.Sizes[8];
end;
{$ELSE}
function PrivateBytes: Int64;
begin
  Result := 0;
end;
{$ENDIF}

{ TTracked }

constructor TTracked.Create(ANumber: Integer);
begin
  inherited Create;
  FNumber := ANumber;
  Inc(Live);
end;

destructor TTracked.Destroy;
begin
  Dec(Live);
  inherited Destroy;
end;

function TTracked.Number: Integer;
begin
  Result := FNumber;
end;

function BigWide(Mark: WideChar): WideString;
var
  I: Integer;
begin
  SetLength(Result, WideLength);
  for I := 1 to WideLength do
    Result[I] := 'x';
  Result[1] := Mark;
end;

function NewList(const First: ITracked): TTrackedArray;
begin
  SetLength(Result, 2);
  Result[0] := First;
  Result[1] := TTracked.Create(12);
end;

function NewBox(const Item: ITracked): TBox;
begin
  Result.Item := Item;
  Result.Text := 'box' + IntToStr(Item.Number);
  Result.Count := 3;
end;

function NewText(Number: Integer): string;
begin
  Result := 'text' + IntToStr(Number);
end;

{ Foreign: Slot is written without reading it }

function ForeignQuery(Self: PForeign; const Id: TGUID; out Obj: Pointer): HResult; stdcall;
begin
  Obj := nil;
  Result := HResult($80004002);
end;

function ForeignAddRef(Self: PForeign): Integer; stdcall;
begin
  Inc(Self^.RefCount);
  Result := Self^.RefCount;
end;

function ForeignRelease(Self: PForeign): Integer; stdcall;
begin
  Dec(Self^.RefCount);
  Result := Self^.RefCount;
  if Result = 0 then
  begin
    Dec(Live);
    Dispose(Self);
  end;
end;

function NewForeign: Pointer;
var
  Foreign: PForeign;
begin
  New(Foreign);
  Foreign^.Table := @ForeignTable;
  Foreign^.RefCount := 1;
  Inc(Live);
  Result := Foreign;
end;

procedure PutWide(Slot: PPointer; const Value: WideString);
begin
  Slot^ := nil;
  PWideString(Slot)^ := Value;
end;

procedure PutAny(Slot: PVarData; const Value: OleVariant);
begin
  FillChar(Slot^, SizeOf(TVarData), 0);
  POleVariant(Slot)^ := Value;
end;

procedure PutItem(Slot: PPointer; const Value: ITracked);
begin
  Slot^ := nil;
  ITracked(Slot^) := Value;
end;

procedure PutList(Slot: PPointer; const Value: TTrackedArray);
begin
  Slot^ := nil;
  TTrackedArray(Slot^) := Value;
end;

procedure PutText(Slot: PPointer; const Value: string);
begin
  Slot^ := nil;
  string(Slot^) := Value;
end;

type
  PBox = ^TBox;

procedure PutBox(Slot: PBox; const Value: TBox);
begin
  FillChar(Slot^, SizeOf(TBox), 0);
  Slot^ := Value;
end;

function ForeignGetWide(Self: PForeign; Slot: PPointer): HResult; stdcall;
begin
  PutWide(Slot, BigWide('w'));
  Result := 0;
end;

function ForeignGetAny(Self: PForeign; Slot: PVarData): HResult; stdcall;
var
  Item: ITracked;
begin
  Item := TTracked.Create(2);
  PutAny(Slot, Item);
  Result := 0;
end;

function ForeignGetItem(Self: PForeign; Slot: PPointer): HResult; stdcall;
begin
  PutItem(Slot, TTracked.Create(3));
  Result := 0;
end;

function ForeignGetList(Self: PForeign; Slot: PPointer): HResult; stdcall;
begin
  PutList(Slot, NewList(TTracked.Create(4)));
  Result := 0;
end;

function ForeignGetText(Self: PForeign; Slot: PPointer): HResult; stdcall;
begin
  PutText(Slot, NewText(5));
  Result := 0;
end;

function ForeignGetBox(Self: PForeign; Slot: PBox): HResult; stdcall;
begin
  PutBox(Slot, NewBox(TTracked.Create(6)));
  Result := 0;
end;

function ForeignEchoWide(Self: PForeign; Value: Pointer; Slot: PPointer): HResult; stdcall;
begin
  PutWide(Slot, WideString(Value));
  Result := 0;
end;

function ForeignEchoAny(Self: PForeign; const Value: OleVariant; Slot: PVarData): HResult; stdcall;
begin
  PutAny(Slot, Value);
  Result := 0;
end;

function ForeignEchoItem(Self: PForeign; Value: Pointer; Slot: PPointer): HResult; stdcall;
begin
  PutItem(Slot, ITracked(Value));
  Result := 0;
end;

function ForeignEchoList(Self: PForeign; Value: Pointer; Slot: PPointer): HResult; stdcall;
begin
  PutList(Slot, TTrackedArray(Value));
  Result := 0;
end;

function ForeignEchoText(Self: PForeign; Value: Pointer; Slot: PPointer): HResult; stdcall;
begin
  PutText(Slot, string(Value));
  Result := 0;
end;

{ safecall of the Unix targets has the calling convention of C, which gives a
  record longer than 16 bytes by value; stdcall would give its address }
function ForeignEchoBox(Self: PForeign; const Value: TBox; Slot: PBox): HResult; {$IFDEF UNIX}cdecl{$ELSE}stdcall{$ENDIF};
begin
  PutBox(Slot, Value);
  Result := 0;
end;

function ForeignNext(Self: PForeign; Slot: PPointer): HResult; stdcall;
begin
  Slot^ := NewForeign;
  Result := 0;
end;

function ForeignFail(Self: PForeign; Slot: PPointer): HResult; stdcall;
begin
  Slot^ := nil;
  Result := HResult($80004005);
end;

function ForeignJoin(Self: PForeign; A, B, C, D, E, F: Integer; Value: Pointer; Slot: PPointer): HResult; stdcall;
begin
  if (A = 1) and (B = 2) and (C = 3) and (D = 4) and (E = 5) and (F = 6) then
    PutWide(Slot, WideString(Value))
  else
    PutWide(Slot, 'bad');
  Result := 0;
end;

function ForeignGetEntry(Self: PForeign; Index: Integer; Slot: PPointer): HResult; stdcall;
begin
  PutWide(Slot, BigWide(WideChar(Index)));
  Result := 0;
end;

procedure FillForeignTable;
begin
  ForeignTable[0] := @ForeignQuery;
  ForeignTable[1] := @ForeignAddRef;
  ForeignTable[2] := @ForeignRelease;
  ForeignTable[3] := @ForeignGetWide;
  ForeignTable[4] := @ForeignGetAny;
  ForeignTable[5] := @ForeignGetItem;
  ForeignTable[6] := @ForeignGetList;
  ForeignTable[7] := @ForeignGetText;
  ForeignTable[8] := @ForeignGetBox;
  ForeignTable[9] := @ForeignEchoWide;
  ForeignTable[10] := @ForeignEchoAny;
  ForeignTable[11] := @ForeignEchoItem;
  ForeignTable[12] := @ForeignEchoList;
  ForeignTable[13] := @ForeignEchoText;
  ForeignTable[14] := @ForeignEchoBox;
  ForeignTable[15] := @ForeignNext;
  ForeignTable[16] := @ForeignFail;
  ForeignTable[17] := @ForeignFail;
  ForeignTable[18] := @ForeignJoin;
  ForeignTable[19] := @ForeignGetEntry;
end;

{ TOwn }

constructor TOwn.Create;
begin
  inherited Create;
  Inc(Live);
end;

destructor TOwn.Destroy;
begin
  Dec(Live);
  inherited Destroy;
end;

function TOwn.SafeCallException(ExceptObject: TObject; ExceptAddr: {$IFDEF FPC}CodePointer{$ELSE}Pointer{$ENDIF}): HResult;
begin
  Result := HResult($80004005);
end;

function TOwn.GetWide: WideString;
begin
  Result := BigWide('w');
end;

function TOwn.GetAny: OleVariant;
var
  Item: ITracked;
begin
  Item := TTracked.Create(2);
  Result := Item;
end;

function TOwn.GetItem: ITracked;
begin
  Result := TTracked.Create(3);
end;

function TOwn.GetList: TTrackedArray;
begin
  { reads and grows the result, so it has to start empty }
  if Length(Result) <> 0 then
    Exit;
  SetLength(Result, 1);
  Result[0] := TTracked.Create(4);
  SetLength(Result, 2);
  Result[1] := TTracked.Create(12);
end;

function TOwn.GetText: string;
begin
  Result := Result + NewText(5);
end;

function TOwn.GetBox: TBox;
begin
  Result.Item := TTracked.Create(6);
  Result.Text := Result.Text + 'box6';
  Result.Count := 3;
end;

function TOwn.EchoWide(const Value: WideString): WideString;
begin
  Result := Value;
end;

function TOwn.EchoAny(const Value: OleVariant): OleVariant;
begin
  Result := Value;
end;

function TOwn.EchoItem(const Value: ITracked): ITracked;
begin
  Result := Value;
end;

function TOwn.EchoList(const Value: TTrackedArray): TTrackedArray;
begin
  Result := Value;
end;

function TOwn.EchoText(const Value: string): string;
begin
  Result := Value;
end;

function TOwn.EchoBox(const Value: TBox): TBox;
begin
  Result := Value;
end;

function TOwn.Next: ISource;
begin
  Result := TOwn.Create;
end;

function TOwn.FailWide: WideString;
begin
  Result := 'half done';
  raise Exception.Create('wide');
end;

function TOwn.FailItem: ITracked;
begin
  Result := TTracked.Create(9);
  raise Exception.Create('item');
end;

function TOwn.Join(A, B, C, D, E, F: Integer; const Value: WideString): WideString;
begin
  if (A = 1) and (B = 2) and (C = 3) and (D = 4) and (E = 5) and (F = 6) then
    Result := Value
  else
    Result := 'bad';
end;

function TOwn.GetEntry(Index: Integer): WideString;
begin
  Result := BigWide(WideChar(Index));
end;

{ the forms }

function NumberOf(const Any: OleVariant): Integer;
var
  Item: ITracked;
begin
  if Supports(IInterface(Any), ITracked, Item) then
    Result := Item.Number
  else
    Result := -1;
end;

function IsBig(const Value: WideString; Mark: WideChar): Boolean;
begin
  Result := (Length(Value) = WideLength) and (Value[1] = Mark) and (Value[WideLength] = 'x');
end;

function SumNumbers(const A, B: ITracked): Integer;
begin
  Result := A.Number * 100 + B.Number;
end;

function BothBig(const A, B: WideString): Boolean;
begin
  Result := IsBig(A, 'a') and IsBig(B, 'b');
end;

procedure LocalTwice(const Source: ISource);
var
  Wide: WideString;
  Any: OleVariant;
  Item: ITracked;
  List: TTrackedArray;
  Text: string;
  Box: TBox;
begin
  Wide := Source.GetWide;
  Wide := Source.GetWide;
  Check('local wide', IsBig(Wide, 'w'));
  Any := Source.GetAny;
  Any := Source.GetAny;
  Check('local variant', NumberOf(Any) = 2);
  Item := Source.GetItem;
  Item := Source.GetItem;
  Check('local interface', Item.Number = 3);
  List := Source.GetList;
  List := Source.GetList;
  Check('local array', (Length(List) = 2) and (List[0].Number = 4) and (List[1].Number = 12));
  Text := Source.GetText;
  Text := Source.GetText;
  Check('local string', Text = 'text5');
  Box := Source.GetBox;
  Box := Source.GetBox;
  Check('local record', (Box.Item.Number = 6) and (Box.Text = 'box6') and (Box.Count = 3));
end;

procedure GlobalTwice(const Source: ISource);
var
  I: Integer;
begin
  for I := 1 to 2 do
  begin
    GlobalWide := Source.GetWide;
    GlobalAny := Source.GetAny;
    GlobalItem := Source.GetItem;
    GlobalList := Source.GetList;
    GlobalText := Source.GetText;
    GlobalBox := Source.GetBox;
  end;
  Check('global wide', IsBig(GlobalWide, 'w'));
  Check('global variant', NumberOf(GlobalAny) = 2);
  Check('global interface', GlobalItem.Number = 3);
  Check('global array', (Length(GlobalList) = 2) and (GlobalList[1].Number = 12));
  Check('global string', GlobalText = 'text5');
  Check('global record', GlobalBox.Item.Number = 6);
end;

procedure FieldsAndElements(const Source: ISource);
var
  Holder: THolder;
  Wides: array of WideString;
  Items: array[0..2] of ITracked;
  Boxes: array of TBox;
  I: Integer;
begin
  SetLength(Wides, 3);
  SetLength(Boxes, 2);
  Holder := THolder.Create;
  try
    for I := 1 to 2 do
    begin
      Holder.Wide := Source.Wide;
      Holder.Item := Source.GetItem;
      Holder.Any := Source.GetAny;
      Wides[I] := Source.Entry[Ord('0') + I];
      Items[I] := Source.GetItem;
      Boxes[1] := Source.GetBox;
      Boxes[0].Item := Source.GetItem;
    end;
    Check('field wide', IsBig(Holder.Wide, 'w'));
    Check('field interface', Holder.Item.Number = 3);
    Check('field variant', NumberOf(Holder.Any) = 2);
    Check('element wide', IsBig(Wides[1], '1') and IsBig(Wides[2], '2') and (Wides[0] = ''));
    Check('element interface', Items[2].Number = 3);
    Check('element record', (Boxes[1].Item.Number = 6) and (Boxes[0].Item.Number = 3));
  finally
    Holder.Free;
  end;
end;

procedure Expressions(const Source: ISource);
var
  I, Total: Integer;
  Text: string;
  Item: ITracked;
begin
  Total := 0;
  Text := '';
  for I := 1 to 3 do
  begin
    Inc(Total, Length(Source.GetWide));
    Inc(Total, Source.GetItem.Number);
    Inc(Total, Length(Source.GetList));
    Text := Text + Source.GetText + Source.GetText;
    Check('argument wide', IsBig(Source.GetWide, 'w'));
    Check('two arguments wide', BothBig(Source.Entry[Ord('a')], Source.Entry[Ord('b')]));
    Check('two arguments interface', SumNumbers(Source.GetItem, Source.GetItem) = 303);
    Check('argument variant', NumberOf(Source.GetAny) = 2);
    Check('nested', IsBig(Source.EchoWide(Source.EchoWide(Source.GetWide)), 'w'));
    Check('compare', Source.GetText = 'text5');
    Check('chain', Source.Next.Next.GetItem.Number = 3);
    Check('stack arguments', IsBig(Source.Join(1, 2, 3, 4, 5, 6, Source.GetWide), 'w'));
  end;
  Check('expression total', Total = 3 * (WideLength + 5));
  Check('concatenation', Text = 'text5text5text5text5text5text5');
  Total := 0;
  for I := 1 to 2 do
    for Item in Source.GetList do
      Inc(Total, Item.Number);
  Check('for-in', Total = 32);
end;

procedure Dropped(const Source: ISource);
var
  I: Integer;
begin
  for I := 1 to 3 do
  begin
    Source.GetWide;
    Source.GetAny;
    Source.GetItem;
    Source.GetList;
    Source.GetText;
    Source.GetBox;
  end;
end;

{ the variable that receives the result is an argument as well }
procedure Aliased(const Source: ISource);
var
  Wide: WideString;
  Any: OleVariant;
  Item: ITracked;
  List: TTrackedArray;
  Text: string;
  Box: TBox;
  Current: ISource;
  Holder: THolder;
  I: Integer;

  function ReadWide: WideString;
  begin
    Result := Wide;
  end;

  function ReadItem: ITracked;
  begin
    Result := Item;
  end;

begin
  Wide := BigWide('k');
  Any := ITracked(TTracked.Create(21));
  Item := TTracked.Create(22);
  List := NewList(Item);
  Text := NewText(23);
  Box := NewBox(Item);
  GlobalWide := Wide;
  GlobalItem := TTracked.Create(24);
  Current := Source;
  Holder := THolder.Create;
  Holder.Item := TTracked.Create(25);
  Holder.Wide := Wide;
  for I := 1 to 3 do
  begin
    Wide := Source.EchoWide(Wide);
    Check('alias wide', IsBig(Wide, 'k'));
    Wide := Source.EchoWide(ReadWide);
    Check('alias wide nested', IsBig(Wide, 'k'));
    Wide := Source.Join(1, 2, 3, 4, 5, 6, Wide);
    Check('alias wide stack', IsBig(Wide, 'k'));
    Any := Source.EchoAny(Any);
    Check('alias variant', NumberOf(Any) = 21);
    Item := Source.EchoItem(Item);
    Check('alias interface', Item.Number = 22);
    Item := Source.EchoItem(ReadItem);
    Check('alias interface nested', Item.Number = 22);
    List := Source.EchoList(List);
    Check('alias array', (Length(List) = 2) and (List[0].Number = 22));
    Text := Source.EchoText(Text);
    Check('alias string', Text = 'text23');
    Box := Source.EchoBox(Box);
    Check('alias record', (Box.Item.Number = 22) and (Box.Text = 'box22'));
    GlobalWide := Source.EchoWide(GlobalWide);
    Check('alias global wide', IsBig(GlobalWide, 'k'));
    GlobalItem := Source.EchoItem(GlobalItem);
    Check('alias global interface', GlobalItem.Number = 24);
    Holder.Item := Source.EchoItem(Holder.Item);
    Check('alias field interface', Holder.Item.Number = 25);
    Holder.Wide := Source.EchoWide(Holder.Wide);
    Check('alias field wide', IsBig(Holder.Wide, 'k'));
    { the receiver is held by the variable alone }
    Current := Current.Next;
    Check('alias receiver', Current.GetText = 'text5');
  end;
  Holder.Free;
end;

{ a local whose only simple uses let the call write straight into it, with an
  argument that reads it through a nested routine }
procedure AliasedNestedOnly(const Source: ISource);
var
  Item: ITracked;

  function Peek: Integer;
  begin
    if Item = nil then
      Result := -1
    else
      Result := Item.Number;
  end;

begin
  Item := TTracked.Create(65);
  Check('argument before release', IsBig(Source.Entry[Peek], 'A'));
  Item := Source.GetItem;
  Check('nested only', Peek = 3);
end;

function ResultOfCaller(const Source: ISource): WideString;
begin
  Result := Source.GetWide;
  Result := Source.GetWide;
end;

function SafeResultOfCaller(const Source: ISource): ITracked; safecall;
begin
  Result := Source.GetItem;
  Result := Source.GetItem;
end;

procedure ThroughResult(const Source: ISource);
var
  Wide: WideString;
  Item: ITracked;
  Method: function: ITracked of object; safecall;
  Routine: function(const Source: ISource): ITracked; safecall;
  I: Integer;
begin
  Method := Source.GetItem;
  Routine := SafeResultOfCaller;
  for I := 1 to 2 do
  begin
    Wide := ResultOfCaller(Source);
    Item := SafeResultOfCaller(Source);
    Check('safecall routine', Item.Number = 3);
    Item := Routine(Source);
    Item := Method();
    Check('method variable', Item.Number = 3);
  end;
  Check('result of caller', IsBig(Wide, 'w'));
end;

{ a failed call raises; the variable holds a valid value: the old one, or none }
procedure Raising(const Source: ISource);
var
  Wide: WideString;
  Item: ITracked;
  Raised, I: Integer;
begin
  Raised := 0;
  for I := 1 to 2 do
  begin
    Wide := BigWide('o');
    GlobalWide := Wide;
    Item := TTracked.Create(31);
    GlobalItem := TTracked.Create(32);
    try
      Wide := Source.FailWide;
    except
      on ESafecallException do Inc(Raised);
    end;
    try
      Item := Source.FailItem;
    except
      on ESafecallException do Inc(Raised);
    end;
    try
      GlobalWide := Source.FailWide;
    except
      on ESafecallException do Inc(Raised);
    end;
    try
      GlobalItem := Source.FailItem;
    except
      on ESafecallException do Inc(Raised);
    end;
    try
      if Length(Source.FailWide) > 0 then
        Check('failed expression', False);
    except
      on ESafecallException do Inc(Raised);
    end;
    Check('failed local wide', (Wide = '') or (Wide = 'half done') or IsBig(Wide, 'o'));
    Check('failed local interface', (Item = nil) or (Item.Number in [9, 31]));
{$IFDEF FPC}
    Check('failed global wide', IsBig(GlobalWide, 'o'));
    Check('failed global interface', GlobalItem.Number = 32);
{$ENDIF}
    Wide := Source.GetWide;
    Item := Source.GetItem;
    Check('after failure', IsBig(Wide, 'w') and (Item.Number = 3));
  end;
  Check('raised', Raised = 10);
end;

type
  TForm = procedure(const Source: ISource);

procedure ClearGlobals;
begin
  GlobalWide := '';
  GlobalAny := Unassigned;
  GlobalItem := nil;
  GlobalList := nil;
  GlobalText := '';
  GlobalBox.Item := nil;
  GlobalBox.Text := '';
end;

procedure Measure(const Name: string; Form: TForm; const Source: ISource);
var
  I, LiveBefore, BlocksBefore, LiveAfter, BlocksAfter: Integer;
  BytesBefore, BytesAfter: Int64;
begin
  Form(Source);
  ClearGlobals;
  LiveBefore := Live;
  BlocksBefore := Blocks;
  BytesBefore := PrivateBytes;
  for I := 1 to Rounds do
  begin
    Form(Source);
    ClearGlobals;
  end;
  LiveAfter := Live;
  BlocksAfter := Blocks;
  BytesAfter := PrivateBytes;
  Check(Name + ' objects ' + IntToStr(LiveAfter - LiveBefore), LiveAfter = LiveBefore);
  Check(Name + ' blocks ' + IntToStr(BlocksAfter - BlocksBefore), BlocksAfter = BlocksBefore);
  { one string left behind in each round would be 20 MB }
  Check(Name + ' KB ' + IntToStr((BytesAfter - BytesBefore) div 1024),
    BytesAfter - BytesBefore < Int64(Rounds) * WideLength);
end;

procedure RunAll(const Kind: string; const Source: ISource);
begin
  Measure(Kind + ' local', LocalTwice, Source);
  Measure(Kind + ' global', GlobalTwice, Source);
  Measure(Kind + ' fields', FieldsAndElements, Source);
  Measure(Kind + ' expressions', Expressions, Source);
  Measure(Kind + ' dropped', Dropped, Source);
  Measure(Kind + ' aliased', Aliased, Source);
  Measure(Kind + ' aliased nested', AliasedNestedOnly, Source);
  Measure(Kind + ' result', ThroughResult, Source);
  Measure(Kind + ' raising', Raising, Source);
end;

{ a caller of another compiler: the storage of the result holds garbage }

function SafeUnassigned: ITracked; safecall;
begin
end;

type
  TRawGet = function(Self: Pointer; Slot: Pointer): HResult; stdcall;
  TRawPlain = function(Slot: Pointer): HResult; stdcall;
  TSlot = array[0..7] of NativeUInt;
  PPointers = ^TPointers;
  TPointers = array[0..19] of Pointer;

procedure GarbageSlots(const Source: ISource);
var
  Slot: TSlot;
  Table: PPointers;

  procedure Spoil;
  var
    I: Integer;
  begin
    for I := Low(Slot) to High(Slot) do
      Slot[I] := NativeUInt($0000DEAD0000BEE1);
  end;

  procedure Get(Index: Integer);
  begin
    Spoil;
    Check('raw call', TRawGet(Table^[Index])(Pointer(Source), @Slot) = 0);
  end;

begin
  Table := PPointers(PPointer(Pointer(Source))^);
  Get(3);
  Check('garbage wide', IsBig(PWideString(@Slot)^, 'w'));
  PWideString(@Slot)^ := '';
  Get(4);
  Check('garbage variant', NumberOf(POleVariant(@Slot)^) = 2);
  POleVariant(@Slot)^ := Unassigned;
  Get(5);
  Check('garbage interface', ITracked(PPointer(@Slot)^).Number = 3);
  ITracked(PPointer(@Slot)^) := nil;
  Get(6);
  Check('garbage array', Length(TTrackedArray(PPointer(@Slot)^)) = 2);
  TTrackedArray(PPointer(@Slot)^) := nil;
  Get(7);
  Check('garbage string', string(PPointer(@Slot)^) = 'text5');
  string(PPointer(@Slot)^) := '';
  Get(8);
  Check('garbage record', (PBox(@Slot)^.Item.Number = 6) and (PBox(@Slot)^.Text = 'box6'));
  Finalize(PBox(@Slot)^);
  Spoil;
  Check('raw unassigned', TRawPlain(@SafeUnassigned)(@Slot) = 0);
  Check('garbage unassigned', Slot[0] = 0);
end;

var
  Foreign, Own: ISource;
begin
  CountBlocks;
  FillForeignTable;
  Pointer(Foreign) := NewForeign;
  Own := TOwn.Create;
  RunAll('foreign', Foreign);
  RunAll('own', Own);
  if Failures = 0 then
    Measure('own garbage', GarbageSlots, Own);
  Foreign := nil;
  Own := nil;
  Check('all released', Live = 0);
  if Failures = 0 then
    WriteLn('SAFECALL_MANAGED_RESULT_OK')
  else
  begin
    WriteLn('SAFECALL_MANAGED_RESULT_FAILED ', Failures);
    Halt(1);
  end;
end.
