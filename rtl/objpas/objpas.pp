{
    This file is part of the Free Pascal run time library.
    Copyright (c) 1999-2000 by the Free Pascal development team

    This unit makes Free Pascal as much as possible Delphi compatible

    See the file COPYING.FPC, included in this distribution,
    for details about the copyright.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.

 **********************************************************************}
unit objpas;
{$Mode ObjFpc}
{$I-}
{$ifndef Unix}
  {$S-}
{$endif}

interface

  { first, in object pascal, the integer type must be redefined }
{$ifdef CPU16}
   const
       MaxInt  = MaxSmallint;
    type
       Integer  = smallint;
       PInteger = ^Integer;
{$else CPU16}
    const
       MaxInt  = MaxLongint;
    type
       Integer  = longint;
       PInteger = ^Integer;
{$endif CPU16}

       { PString follows the default long-string ABI.  A Unicode RTL uses
         UnicodeString; WideString is a distinct BSTR representation on
         Windows even though both have two-byte characters. }
{$IFDEF UNICODERTL}
       PString = PUnicodeString;
{$ELSE}
{$IF SIZEOF(Char)=2}
       PString = PWideString;
{$ELSE}
       PString = PAnsiString;
{$ENDIF}
{$ENDIF}

       { array types }
{$ifdef CPU16}
       IntegerArray  = array[0..(32768 div SizeOf(Integer))-2] of Integer;
{$else CPU16}
       IntegerArray  = array[0..$effffff] of Integer;
{$endif CPU16}
       TIntegerArray = IntegerArray;
       PIntegerArray = ^IntegerArray;
{$ifdef CPU16}
       PointerArray  = array [0..(32768 div SizeOf(Pointer))-2] of Pointer;
{$else CPU16}
       PointerArray  = array [0..512*1024*1024-2] of Pointer;
{$endif CPU16}
       TPointerArray = PointerArray;
       PPointerArray = ^PointerArray;

       // Delphi Berlin compatibility
       FixedInt  = Int32;
       FixedUInt = UInt32;
       PFixedInt = ^FixedInt;
       PFixedUInt= ^FixedUInt;


{$if FPC_FULLVERSION >= 20701}



      { Generic support for enumerator interfaces. These are added here, because
        mode (Obj)FPC does currently not allow the overloading of types with
        generic types (this will need a modeswitch...) }

      { Note: In Delphi these two generic types inherit from the two interfaces
              above, but in FPC as well as in Delphi(!) this leads to problems,
              because of method hiding and method implementation. E.g.
              consider a class which enumerates integers one needs to implement
              a GetCurrent for TObject as well... }
       generic IEnumerator<T> = interface
         function GetCurrent: T;
         function MoveNext: Boolean;
         procedure Reset;
         property Current: T read GetCurrent;
       end;

       generic IEnumerable<T> = interface
         function GetEnumerator: specialize IEnumerator<T>;
       end;
       generic IEquatable<T>  = interface
                                  function Equals(Value:T):boolean;
                                 end;
{$endif}

{$SCOPEDENUMS ON}
  TEndian = (Little,Big);
{$SCOPEDENUMS OFF}

{$ifdef FPC_HAS_FEATURE_CLASSES}
Var
   ExceptionClass: TClass; { Exception base class (must actually be Exception, defined in sysutils ) }
{$endif FPC_HAS_FEATURE_CLASSES}

{****************************************************************************
                             Compatibility routines.
****************************************************************************}

{$ifdef FPC_HAS_FEATURE_FILEIO}
    { Untyped file support }
     Procedure AssignFile(out f:File;p:PAnsiChar);
     Procedure AssignFile(out f:File;c:AnsiChar);
  {$ifdef FPC_HAS_FEATURE_WIDESTRINGS}
     Procedure AssignFile(out f:File;const Name:UnicodeString);
  {$endif FPC_HAS_FEATURE_WIDESTRINGS}
  {$ifdef FPC_HAS_FEATURE_ANSISTRINGS}
     Procedure AssignFile(out f:File;const Name:RawByteString);
  {$endif FPC_HAS_FEATURE_ANSISTRINGS}
     Procedure CloseFile(var f:File);
{$endif FPC_HAS_FEATURE_FILEIO}

{$ifdef FPC_HAS_FEATURE_TEXTIO}
     { Text file support }
     Procedure AssignFile(out t:Text;p:PAnsiChar);
     Procedure AssignFile(out t:Text;c:AnsiChar);
     Procedure AssignFile(out t:Text;p:PAnsiChar; aCodePage : TSystemCodePage);
     Procedure AssignFile(out t:Text;c:AnsiChar; aCodePage : TSystemCodePage);
  {$ifdef FPC_HAS_FEATURE_WIDESTRINGS}
     Procedure AssignFile(out t:Text;const Name:UnicodeString);
     Procedure AssignFile(out t:Text;const Name:UnicodeString; aCodePage : TSystemCodePage);
  {$endif FPC_HAS_FEATURE_WIDESTRINGS}
  {$ifdef FPC_HAS_FEATURE_ANSISTRINGS}
     Procedure AssignFile(out t:Text;const Name:RawByteString);
     Procedure AssignFile(out t:Text;const Name:RawByteString; aCodePage : TSystemCodePage);
  {$endif FPC_HAS_FEATURE_ANSISTRINGS}
     Procedure CloseFile(Var t:Text);
{$endif FPC_HAS_FEATURE_TEXTIO}

{$ifdef FPC_HAS_FEATURE_FILEIO}
     { Typed file support }
     Procedure AssignFile(out f:TypedFile;p:PAnsiChar);
     Procedure AssignFile(out f:TypedFile;c:AnsiChar);
  {$ifdef FPC_HAS_FEATURE_WIDESTRINGS}
     Procedure AssignFile(out f:TypedFile;const Name:UnicodeString);
  {$endif FPC_HAS_FEATURE_WIDESTRINGS}
  {$ifdef FPC_HAS_FEATURE_ANSISTRINGS}
     Procedure AssignFile(out f:TypedFile;const Name:RawByteString);
  {$endif FPC_HAS_FEATURE_ANSISTRINGS}
{$endif FPC_HAS_FEATURE_FILEIO}

{$ifdef FPC_HAS_FEATURE_COMMANDARGS}
{$ifdef MSWINDOWS}
  {$ifdef UNICODERTL}
  {$define HAS_PARAMSTRU}
  {$else UNICODERTL}
  {$define HAS_PARAMSTRA}
  {$endif UNICODERTL}
  {$undef FPC_HAS_FEATURE_COMMANDARGS} // Skip the implementation of ParamStr()
{$endif MSWINDOWS}
  {$ifdef UNICODERTL}
     { The product RTL follows Delphi: command-line text is Unicode. }
     Function ParamStr(Param : Integer) : UnicodeString;
       {$ifdef HAS_PARAMSTRU} external name '_FPC_ParamStrU'; {$endif}
  {$else UNICODERTL}
     { ParamStr should return also an ansistring }
     Function ParamStr(Param : Integer) : Ansistring;
       {$ifdef HAS_PARAMSTRA} external name '_FPC_ParamStrA'; {$endif}
  {$endif UNICODERTL}
{$endif FPC_HAS_FEATURE_COMMANDARGS}

{****************************************************************************
                             Resource strings.
****************************************************************************}

{$ifdef FPC_HAS_FEATURE_RESOURCES}
   type
     TResourceIterator = Function (Name : AnsiString; Value : RTLString; Hash : Longint; arg:pointer) : RTLString;

   Function Hash(S : AnsiString) : LongWord;
   Procedure ResetResourceTables;
   Procedure FinalizeResourceTables;
   Procedure SetResourceStrings (SetFunction :  TResourceIterator;arg:pointer);
   Procedure SetUnitResourceStrings (const UnitName:string;SetFunction :  TResourceIterator;arg:pointer);
   { The resourcestrings of a package loaded while the program runs, and the typed constants of its units that
     follow a resourcestring: its FPC_RESOURCESTRINGTABLES and FPC_RESSTRINITTABLES. A package loader registers
     them before it initializes the units (the constants take the values of now) and unregisters them after it
     finalized them; meanwhile the routines above reach them as they do the program's own. }
   Procedure RegisterResourceStringTables(Strings,References : Pointer);
   Procedure UnregisterResourceStringTables(Strings : Pointer);

   { Delphi compatibility }
   type
     PResStringRec=^RTLString;
     TResStringRec=RTLString;
   Function LoadResString(p:PResStringRec):RTLString;
{$endif FPC_HAS_FEATURE_RESOURCES}

  implementation

{****************************************************************************
                             Compatibility routines.
****************************************************************************}

{$ifdef FPC_HAS_FEATURE_FILEIO}

{ Untyped file support }

Procedure AssignFile(out f:File;p:PAnsiChar);
begin
  System.Assign (F,p);
end;

Procedure AssignFile(out f:File;c:AnsiChar);
begin
  System.Assign (F,c);
end;

{$ifdef FPC_HAS_FEATURE_ANSISTRINGS}
Procedure AssignFile(out f:File;const Name:RawBytestring);
begin
  System.Assign (F,Name);
end;
{$endif FPC_HAS_FEATURE_ANSISTRINGS}

{$ifdef FPC_HAS_FEATURE_WIDESTRINGS}
Procedure AssignFile(out f:File;const Name:UnicodeString);
begin
  System.Assign (F,Name);
end;
{$endif FPC_HAS_FEATURE_WIDESTRINGS}

Procedure CloseFile(Var f:File); [IOCheck];

begin
  { Catch Runtime error/Exception }
  System.Close(f);
end;
{$endif FPC_HAS_FEATURE_FILEIO}

{$ifdef FPC_HAS_FEATURE_TEXTIO}
{ Text file support }

Procedure AssignFile(out t:Text;p:PAnsiChar);
begin
  System.Assign (T,p);
end;

Procedure AssignFile(out t:Text;p:PAnsiChar; aCodePage : TSystemCodePage);
begin
  System.Assign (T,p);
  SetTextCodePage(T,aCodePage);
end;

Procedure AssignFile(out t:Text;c:AnsiChar);
begin
  System.Assign (T,c);
end;


Procedure AssignFile(out t:Text;c:AnsiChar; aCodePage : TSystemCodePage);
begin
  System.Assign (T,c);
  SetTextCodePage(T,aCodePage);
end;

{$ifdef FPC_HAS_FEATURE_ANSISTRINGS}
Procedure AssignFile(out t:Text;const Name:RawBytestring; aCodePage : TSystemCodePage);
begin
  System.Assign (T,Name);
  SetTextCodePage(T,aCodePage);
end;

Procedure AssignFile(out t:Text;const Name:RawBytestring);
begin
  System.Assign (T,Name);
end;
{$endif FPC_HAS_FEATURE_ANSISTRINGS}

{$ifdef FPC_HAS_FEATURE_WIDESTRINGS}
Procedure AssignFile(out t:Text;const Name:UnicodeString; aCodePage : TSystemCodePage);
begin
  System.Assign (T,Name);
  SetTextCodePage(T,aCodePage);
end;

Procedure AssignFile(out t:Text;const Name:UnicodeString);
begin
  System.Assign (T,Name);
end;
{$endif FPC_HAS_FEATURE_WIDESTRINGS}

Procedure CloseFile(Var t:Text); [IOCheck];

begin
  { Catch Runtime error/Exception }
  System.Close(T);
end;
{$endif FPC_HAS_FEATURE_TEXTIO}

{$ifdef FPC_HAS_FEATURE_FILEIO}
{ Typed file support }

Procedure AssignFile(out f:TypedFile;p:PAnsiChar);
begin
  System.Assign (F,p);
end;

Procedure AssignFile(out f:TypedFile;c:AnsiChar);
begin
  System.Assign (F,c);
end;

{$ifdef FPC_HAS_FEATURE_ANSISTRINGS}
Procedure AssignFile(out f:TypedFile;const Name:RawBytestring);
begin
  System.Assign (F,Name);
end;
{$endif FPC_HAS_FEATURE_ANSISTRINGS}

{$ifdef FPC_HAS_FEATURE_WIDESTRINGS}
Procedure AssignFile(out f:TypedFile;const Name:UnicodeString);
begin
  System.Assign (F,Name);
end;
{$endif FPC_HAS_FEATURE_WIDESTRINGS}
{$endif FPC_HAS_FEATURE_FILEIO}

{$ifdef FPC_HAS_FEATURE_COMMANDARGS}
{$ifdef UNICODERTL}
Function ParamStr(Param : Integer) : UnicodeString;
  begin
    if (Param=0) then
      Result:=UnicodeString(System.Paramstr(0))
    else if (Param>0) and (Param<argc) then
      Result:=UnicodeString(Argv[Param])
    else
      Result:='';
  end;
{$else UNICODERTL}
Function ParamStr(Param : Integer) : ansistring;
  begin
  {
    Paramstr(0) should return the name of the binary.
    Since this functionality is included in the system unit,
    we fetch it from there.
    Normally, pathnames are less than 255 chars anyway,
    so this will work correct in 99% of all cases.
    In time, the system unit should get a GetExeName call.
  }
    if (Param=0) then
      Result:=System.Paramstr(0)
    else if (Param>0) and (Param<argc) then
      Result:=Argv[Param]
    else
      Result:='';
  end;
{$endif UNICODERTL}
{$endif FPC_HAS_FEATURE_COMMANDARGS}

{$ifdef FPC_HAS_FEATURE_RESOURCES}
{ ---------------------------------------------------------------------
    ResourceString support
  ---------------------------------------------------------------------}
Function Hash(S : AnsiString) : LongWord;
Var
  thehash,g,I : LongWord;
begin
   thehash:=0;
   For I:=1 to Length(S) do { 0 terminated }
     begin
     thehash:=thehash shl 4;
{$push}
{$R-}{$Q-}
     inc(theHash,Ord(S[i]));
{$pop}
     g:=thehash and LongWord($f shl 28);
     if g<>0 then
       begin
       thehash:=thehash xor (g shr 24);
       thehash:=thehash xor g;
       end;
     end;
   If theHash=0 then
     Hash:=$ffffffff
   else
     Hash:=TheHash;
end;

Type
   PPResourceStringRecord = ^PResourceStringRecord;
   TResourceStringTableList = Packed Record
     Count : sizeint;
     Tables : Array[{$ifdef cpu16}Byte{$else cpu16}Word{$endif cpu16}] of record
       TableStart,
       TableEnd   : PPResourceStringRecord;
     end;
   end;
   PResourceStringTableList = ^TResourceStringTableList;

{ Support for string constants initialized with resourcestrings }
{$ifdef FPC_HAS_RESSTRINITS}
   PPResStrInitEntry = ^PResStrInitEntry;
   PResStrInitEntry = ^TResStrInitEntry;
   TResStrInitEntry = record
     Addr: PPointer;
     Data: {$ifdef FPC_INDIRECT_STRINGINITS}PPResourceStringRecord{$else}PResourceStringRecord{$endif};
   end;

   TResStrInitTable = packed record
     Count: sizeint;
     Tables: packed array[1..{$ifdef cpu16}8191{$else cpu16}32767{$endif cpu16}] of {$ifdef FPC_INDIRECT_STRINGINITS}PPResStrInitEntry{$else}PResStrInitEntry{$endif};
   end;
   PResStrInitTable = ^TResStrInitTable;
{$endif FPC_HAS_RESSTRINITS}

   { the tables of a package loaded while the program runs }
   PPackageStrings = ^TPackageStrings;
   TPackageStrings = record
     Next : PPackageStrings;
     Strings : PResourceStringTableList;
     References : Pointer;
   end;

Var
  ResourceStringTable : PResourceStringTableList; External Name '_FPC_ResourceStringTables';
  { in the order they were registered }
  PackageStrings : PPackageStrings = nil;

{$ifdef FPC_HAS_RESSTRINITS}
var
  ResStrInitTable : PResStrInitTable; external name '_FPC_ResStrInitTables';

procedure UpdateTableRefs(Table: PResStrInitTable);
var
  i: integer;
  ptable: PResStrInitEntry;
begin
  if Table=nil then
    exit;
  for i:=1 to Table^.Count do
    begin
      ptable:=Table^.Tables[i]{$ifdef FPC_INDIRECT_STRINGINITS}^{$endif};
      while Assigned(ptable^.Addr) do
        begin
          RTLString(ptable^.Addr^):=ptable^.Data^{$ifdef FPC_INDIRECT_STRINGINITS}^{$endif}.CurrentValue;
          Inc(ptable);
        end;
    end;
end;

procedure UpdateResourceStringRefs;
var
  p: PPackageStrings;
begin
  UpdateTableRefs(ResStrInitTable);
  p:=PackageStrings;
  while Assigned(p) do
    begin
      UpdateTableRefs(p^.References);
      p:=p^.Next;
    end;
end;

procedure FinalizeTableRefs(Table: PResStrInitTable);
var
  i: integer;
  ptable: PResStrInitEntry;
begin
  if Table=nil then
    exit;
  for i:=1 to Table^.Count do
    begin
      ptable:=Table^.Tables[i]{$ifdef FPC_INDIRECT_STRINGINITS}^{$endif};
      while Assigned(ptable^.Addr) do
        begin
          RTLString(ptable^.Addr^):='';
          Inc(ptable);
        end;
    end;
end;

procedure FinalizeResourceStringRefs;
var
  p: PPackageStrings;
begin
  FinalizeTableRefs(ResStrInitTable);
  p:=PackageStrings;
  while Assigned(p) do
    begin
      FinalizeTableRefs(p^.References);
      p:=p^.Next;
    end;
end;

{$endif FPC_HAS_RESSTRINITS}

{ The units' tables one after the other: the program's, then those of the packages loaded while it runs - without
  the units the program lists itself (it is linked with the package, and the package has units it does not use).
  List and Index start as nil and 0. }
function NextStringTable(var List: PPackageStrings; var Index: SizeInt; out TableStart,TableEnd: PResourceStringRecord): boolean;
var
  Table : PResourceStringTableList;
  i : SizeInt;
  known : boolean;
begin
  repeat
    if List=nil then
      Table:=ResourceStringTable
    else
      Table:=List^.Strings;
    if Index<Table^.Count then
      begin
        TableStart:=Table^.Tables[Index].TableStart^;
        TableEnd:=Table^.Tables[Index].TableEnd^;
        inc(Index);
        known:=false;
        if Assigned(List) then
          for i:=0 to ResourceStringTable^.Count-1 do
            if ResourceStringTable^.Tables[i].TableStart^=TableStart then
              begin
                known:=true;
                break;
              end;
        if not known then
          exit(true);
      end
    else
      begin
        if List=nil then
          List:=PackageStrings
        else
          List:=List^.Next;
        Index:=0;
        if List=nil then
          exit(false);
      end;
  until false;
end;


procedure SetTableStrings(ResStr,TableEnd: PResourceStringRecord; SetFunction: TResourceIterator; arg: pointer);
var
  s : RTLString;
begin
  { Skip first entry (name of the Unit) }
  inc(ResStr);
  while ResStr<TableEnd do
    begin
      s:=SetFunction(ResStr^.Name,ResStr^.DefaultValue,Longint(ResStr^.HashValue),arg);
      if s<>'' then
        ResStr^.CurrentValue:=s;
      inc(ResStr);
    end;
end;


Procedure SetResourceStrings (SetFunction :  TResourceIterator;arg:pointer);
Var
  List : PPackageStrings;
  Index : SizeInt;
  ResStr,TableEnd : PResourceStringRecord;
begin
  List:=nil;
  Index:=0;
  while NextStringTable(List,Index,ResStr,TableEnd) do
    SetTableStrings(ResStr,TableEnd,SetFunction,arg);
{$ifdef FPC_HAS_RESSTRINITS}
  UpdateResourceStringRefs;
{$endif FPC_HAS_RESSTRINITS}
end;


Procedure SetUnitResourceStrings (const UnitName:string;SetFunction :  TResourceIterator;arg:pointer);
Var
  List : PPackageStrings;
  Index : SizeInt;
  ResStr,TableEnd : PResourceStringRecord;
  UpUnitName : AnsiString;
begin
  UpUnitName:=UpCase(UnitName);
  List:=nil;
  Index:=0;
  while NextStringTable(List,Index,ResStr,TableEnd) do
    { Check name of the Unit }
    if ResStr^.Name=UpUnitName then
      SetTableStrings(ResStr,TableEnd,SetFunction,arg);
{$ifdef FPC_HAS_RESSTRINITS}
  { Resourcestrings of one unit may be referenced from other units,
    so updating everything is the only option. }
  UpdateResourceStringRefs;
{$endif FPC_HAS_RESSTRINITS}
end;


procedure ResetTableStrings(ResStr,TableEnd: PResourceStringRecord);
begin
  { Skip first entry (name of the Unit) }
  inc(ResStr);
  while ResStr<TableEnd do
    begin
      ResStr^.CurrentValue:=ResStr^.DefaultValue;
      inc(ResStr);
    end;
end;


Procedure ResetResourceTables;
Var
  List : PPackageStrings;
  Index : SizeInt;
  ResStr,TableEnd : PResourceStringRecord;
begin
  List:=nil;
  Index:=0;
  while NextStringTable(List,Index,ResStr,TableEnd) do
    ResetTableStrings(ResStr,TableEnd);
end;


Procedure FinalizeResourceTables;
Var
  List : PPackageStrings;
  Index : SizeInt;
  ResStr,TableEnd : PResourceStringRecord;
begin
  List:=nil;
  Index:=0;
  while NextStringTable(List,Index,ResStr,TableEnd) do
    begin
      { Skip first entry (name of the Unit) }
      inc(ResStr);
      while ResStr<TableEnd do
        begin
          ResStr^.CurrentValue:='';
          inc(ResStr);
        end;
    end;
end;


Procedure RegisterResourceStringTables(Strings,References : Pointer);
Var
  Last : ^PPackageStrings;
  p : PPackageStrings;
begin
  if Strings=nil then
    exit;
  Last:=@PackageStrings;
  while Assigned(Last^) do
    begin
      if Last^^.Strings=Strings then
        exit;
      Last:=@Last^^.Next;
    end;
  New(p);
  p^.Next:=nil;
  p^.Strings:=Strings;
  p^.References:=References;
  Last^:=p;
{$ifdef FPC_HAS_RESSTRINITS}
  { a constant may follow a resourcestring of another module that is translated already }
  UpdateTableRefs(References);
{$endif FPC_HAS_RESSTRINITS}
end;


Procedure UnregisterResourceStringTables(Strings : Pointer);
Var
  Last : ^PPackageStrings;
  p : PPackageStrings;
  i,j : SizeInt;
  known : boolean;
begin
  Last:=@PackageStrings;
  while Assigned(Last^) and (Last^^.Strings<>Strings) do
    Last:=@Last^^.Next;
  p:=Last^;
  if p=nil then
    exit;
  Last^:=p^.Next;
  { the values set meanwhile are released: nothing does it once the image is gone }
  with p^.Strings^ do
    for i:=0 to Count-1 do
      begin
        known:=false;
        for j:=0 to ResourceStringTable^.Count-1 do
          if ResourceStringTable^.Tables[j].TableStart^=Tables[i].TableStart^ then
            known:=true;
        if not known then
          ResetTableStrings(Tables[i].TableStart^,Tables[i].TableEnd^);
      end;
  Dispose(p);
end;


procedure FreePackageStrings;
var
  p : PPackageStrings;
begin
  while Assigned(PackageStrings) do
    begin
      p:=PackageStrings;
      PackageStrings:=p^.Next;
      Dispose(p);
    end;
end;


Function LoadResString(p:PResStringRec):RTLString;
begin
  Result:=p^;
end;
{$endif FPC_HAS_FEATURE_RESOURCES}


{$ifdef FPC_HAS_FEATURE_RESOURCES}
Initialization
{  ResetResourceTables;}
finalization
  {$ifdef FPC_HAS_RESSTRINITS}
  FinalizeResourceStringRefs;
  {$endif FPC_HAS_RESSTRINITS}
  FinalizeResourceTables;
  FreePackageStrings;
{$endif FPC_HAS_FEATURE_RESOURCES}
end.
