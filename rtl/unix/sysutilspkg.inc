{ Dynamic packages on x86_64 Linux, see sysutilspkgh.inc. A package exports
  the tables rtl/win/sysutils.pp reads from a Windows package:
  INITFINAL, THREADVARLIST_$<unit>, FPC_RESOURCESTRINGTABLES and
  FPC_RESSTRINITTABLES. }

const
  { same limit as maxunits in rtl/inc/system.inc }
  PkgMaxUnits = 1024;

  PkgRtldDiLinkMap = 2;
  PkgPtLoad = 1;
  PkgDtNull = 0;
  PkgDtStrTab = 5;
  PkgDtSymTab = 6;
  PkgDtGnuHash = $6ffffef5;
  PkgMsAsync = 1;

type
  { mirrors TInitFinalRec/TInitFinalTable in rtl/inc/system.inc }
  TPkgInitFinalRec = record
    InitProc,
    FinalProc : TProcedure;
{$ifdef FPC_INITFINAL_HASUNITNAME}
    UnitName : ^ShortString;
{$endif FPC_INITFINAL_HASUNITNAME}
  end;
  TPkgInitFinalTable = record
    TableCount,
    InitCount : PtrUInt;
    Procs : array[1..PkgMaxUnits] of TPkgInitFinalRec;
  end;
  PPkgInitFinalTable = ^TPkgInitFinalTable;

  { <elf.h> and <link.h> }
  TPkgDyn = record
    Tag : Int64;
    Value : QWord;
  end;
  PPkgDyn = ^TPkgDyn;
  TPkgLinkMap = record
    Base : PtrUInt;
    Name : PAnsiChar;
    Dynamic : PPkgDyn;
  end;
  PPkgLinkMap = ^TPkgLinkMap;
  TPkgSym = record
    Name : LongWord;
    Info, Other : Byte;
    SectionIndex : Word;
    Value, Size : QWord;
  end;
  PPkgSym = ^TPkgSym;
  TPkgElfHeader = record
    Ident : array[0..15] of Byte;
    ObjType, Machine : Word;
    Version : LongWord;
    Entry, ProgramOffset, SectionOffset : QWord;
    Flags : LongWord;
    HeaderSize, ProgramEntrySize, ProgramCount : Word;
  end;
  PPkgElfHeader = ^TPkgElfHeader;
  TPkgProgramHeader = record
    SegmentType, Flags : LongWord;
    Offset, VirtualAddress, PhysicalAddress, FileSize, MemorySize, Align : QWord;
  end;
  PPkgProgramHeader = ^TPkgProgramHeader;

function PkgDlInfo(Handle: Pointer; Request: LongInt; Info: Pointer): LongInt;
  cdecl; external 'dl' name 'dlinfo';
function PkgMSync(Address: Pointer; Len: SizeUInt; Flags: LongInt): LongInt;
  cdecl; external 'c' name 'msync';

var
  ModuleUnloadProcs : array of TModuleUnloadProc;

procedure AddModuleUnloadProc(Proc: TModuleUnloadProc);
  begin
    SetLength(ModuleUnloadProcs,Length(ModuleUnloadProcs)+1);
    ModuleUnloadProcs[High(ModuleUnloadProcs)]:=Proc;
  end;


procedure RemoveModuleUnloadProc(Proc: TModuleUnloadProc);
  var
    i,j : sizeint;
  begin
    for i:=High(ModuleUnloadProcs) downto 0 do
      if ModuleUnloadProcs[i]=Proc then
        begin
          for j:=i to High(ModuleUnloadProcs)-1 do
            ModuleUnloadProcs[j]:=ModuleUnloadProcs[j+1];
          SetLength(ModuleUnloadProcs,Length(ModuleUnloadProcs)-1);
        end;
  end;


function PkgError: string;
  var
    p : PAnsiChar;
  begin
    p:=dlerror();
    if p=nil then
      Result:=''
    else
      Result:=string(AnsiString(p));
  end;


function PkgLinkMapOf(Module: HMODULE): PPkgLinkMap;
  begin
    Result:=nil;
    if (Module=0) or (PkgDlInfo(Pointer(Module),PkgRtldDiLinkMap,@Result)<>0) then
      raise EPackageError.CreateFmt('%x is not the handle of a loaded library',[PtrUInt(Module)]);
  end;


{ the image of a shared library: from its base to the end of its last segment }
procedure PkgImageRange(Module: HMODULE; out Low, High: PByte);
  var
    header : PPkgElfHeader;
    segment : PPkgProgramHeader;
    i : SizeInt;
    last : QWord;
  begin
    Low:=PByte(PkgLinkMapOf(Module)^.Base);
    header:=PPkgElfHeader(Low);
    last:=0;
    for i:=0 to header^.ProgramCount-1 do
      begin
        segment:=PPkgProgramHeader(Low+header^.ProgramOffset+i*header^.ProgramEntrySize);
        if (segment^.SegmentType=PkgPtLoad) and (segment^.VirtualAddress+segment^.MemorySize>last) then
          last:=segment^.VirtualAddress+segment^.MemorySize;
      end;
    High:=Low+last;
  end;


{ A symbol Module itself defines: dlsym searches what the library requires
  too, and every package requires one that has the same table names. }
function PkgSymbol(Module: HMODULE; const Name: AnsiString): Pointer;
  var
    low,high : PByte;
  begin
    Result:=dlsym(Pointer(Module),PAnsiChar(Name));
    if Result=nil then
      exit;
    PkgImageRange(Module,low,high);
    if (PByte(Result)<low) or (PByte(Result)>=high) then
      Result:=nil;
  end;


function GetPkgInitFinalTable(Module: HMODULE): PPkgInitFinalTable;
  begin
    Result:=PPkgInitFinalTable(PkgSymbol(Module,'INITFINAL'));
    if Result=nil then
      raise EPackageError.CreateFmt('Module %x does not export INITFINAL - not a package',[PtrUInt(Module)]);
  end;


{ The threadvars of Module's units get their place in the threads' blocks:
  every unit that has some exports its list as THREADVARLIST_$<unit>. The
  names are read from the library's dynamic symbol table. }
procedure RegisterModuleThreadvars(Module: HMODULE);
  const
    ListPrefix : PAnsiChar = 'THREADVARLIST_$';
    ListPrefixLength = 15;
  type
    { System's ltvInitEntry: where the variable's offset is kept, and its size }
    PThreadvarEntry = ^TThreadvarEntry;
    TThreadvarEntry = record
      Offset : PLongWord;
      Size : LongInt;
    end;
  var
    map : PPkgLinkMap;
    entry : PPkgDyn;
    symbols : PPkgSym;
    strings,name : PAnsiChar;
    hash,buckets,chains : PLongWord;
    bucketCount,first,last,count,i : LongWord;
    table : PThreadvarEntry;

  { the loader stores absolute addresses in most of the dynamic section, not in all }
  function Address(Value: QWord): PByte;
    begin
      if Value<map^.Base then
        Value:=Value+map^.Base;
      Result:=PByte(PtrUInt(Value));
    end;

  begin
    map:=PkgLinkMapOf(Module);
    symbols:=nil;
    strings:=nil;
    hash:=nil;
    entry:=map^.Dynamic;
    while entry^.Tag<>PkgDtNull do
      begin
        case entry^.Tag of
          PkgDtSymTab: symbols:=PPkgSym(Address(entry^.Value));
          PkgDtStrTab: strings:=PAnsiChar(Address(entry^.Value));
          PkgDtGnuHash: hash:=PLongWord(Address(entry^.Value));
        end;
        inc(entry);
      end;
    if (symbols=nil) or (strings=nil) or (hash=nil) then
      raise EPackageError.CreateFmt('Module %x has no GNU symbol hash table',[PtrUInt(Module)]);
    { the table tells the number of symbols by the end of its last chain }
    bucketCount:=hash[0];
    first:=hash[1];
    buckets:=hash+4+2*hash[2];
    chains:=buckets+bucketCount;
    last:=0;
    for i:=0 to bucketCount-1 do
      if buckets[i]>last then
        last:=buckets[i];
    if last<first then
      count:=first
    else
      begin
        while (chains[last-first] and 1)=0 do
          inc(last);
        count:=last+1;
      end;
    for i:=first to count-1 do
      begin
        if symbols[i].SectionIndex=0 then
          continue;
        name:=strings+symbols[i].Name;
        if (name^<>'T') or (StrLComp(name,ListPrefix,ListPrefixLength)<>0) then
          continue;
        table:=PThreadvarEntry(PByte(map^.Base)+symbols[i].Value);
        { no variable in it, or placed already }
        if (table^.Offset=nil) or (table^.Offset^<>0) then
          continue;
        if not RegisterUnitThreadvars(table) then
          raise EPackageError.CreateFmt('No room for the thread variables of module %x (%s)',
            [PtrUInt(Module),string(AnsiString(name+ListPrefixLength))]);
      end;
  end;


{ the exit procedures a going module added (AddExitProc) run as its end }
procedure PkgRunExitProcs(Module: HMODULE);
  var
    low,high : PByte;
  begin
    PkgImageRange(Module,low,high);
    RunExitProcsIn(low,high);
  end;


procedure InitializePackage(Module: HMODULE);
  var
    t : PPkgInitFinalTable;
    i : PtrUInt;
  begin
    t:=GetPkgInitFinalTable(Module);
    RegisterModuleThreadvars(Module);
    { before the units are initialized: resourcestrings and the constants that
      follow them take the program's language }
    if t^.InitCount=0 then
      RegisterResourceStringTables(PkgSymbol(Module,'FPC_RESOURCESTRINGTABLES'),
        PkgSymbol(Module,'FPC_RESSTRINITTABLES'));
    { resume after InitCount so initializing twice is harmless }
    i:=t^.InitCount;
    try
      while i<t^.TableCount do
        begin
          inc(i);
          if assigned(t^.Procs[i].InitProc) then
            t^.Procs[i].InitProc();
          t^.InitCount:=i;
        end;
    except
      { roll back the part that did initialize, then let the error out }
      FinalizePackage(Module);
      raise;
    end;
  end;


procedure FinalizePackage(Module: HMODULE);
  var
    t : PPkgInitFinalTable;
  begin
    t:=GetPkgInitFinalTable(Module);
    while t^.InitCount>0 do
      begin
        { decrement first: a Halt inside the finalization code must not
          re-enter this entry }
        dec(t^.InitCount);
        if assigned(t^.Procs[t^.InitCount+1].FinalProc) then
          t^.Procs[t^.InitCount+1].FinalProc();
      end;
    UnregisterResourceStringTables(PkgSymbol(Module,'FPC_RESOURCESTRINGTABLES'));
  end;


{ whether System is in a shared library, as it is in a program linked with the
  RTL package (by the address of a variable of System: that of a routine can
  be an entry in the program) }
function PkgRtlIsShared: Boolean;
  var
    own,main : dl_info;
    handle : Pointer;
    map : PPkgLinkMap;
  begin
    handle:=dlopen(nil,RTLD_NOW);
    map:=nil;
    Result:=(handle<>nil) and (PkgDlInfo(handle,PkgRtldDiLinkMap,@map)=0) and
      (dladdr(@ThreadvarPlaceProc,@own)<>0) and
      (dladdr(map^.Dynamic,@main)<>0) and (own.dli_fbase<>main.dli_fbase);
    if handle<>nil then
      dlclose(handle);
  end;


function LoadPackage(const Name: string): HMODULE;
  var
    FileName : RawByteString;
  begin
    { a package brings the RTL package with it: a program that carries its own
      RTL would get a second one that never starts }
    if not PkgRtlIsShared then
      raise EPackageError.CreateFmt('Could not load package %s: the program is not linked with the RTL package',[Name]);
    FileName:=ToSingleByteFileSystemEncodedFileName(UnicodeString(Name));
    dlerror();
    Result:=HMODULE(dlopen(PAnsiChar(FileName),RTLD_NOW or RTLD_GLOBAL));
    if Result=0 then
      raise EPackageError.CreateFmt('Could not load package %s: %s',[Name,PkgError]);
    try
      InitializePackage(Result);
    except
      PkgRunExitProcs(Result);
      dlclose(Pointer(Result));
      raise;
    end;
  end;


procedure UnloadPackage(Module: HMODULE);
  var
    i : sizeint;
  begin
    { its exit procedures, then the contained units' finalization, while the
      image is intact, then the subscribers that drop what points into it }
    PkgRunExitProcs(Module);
    FinalizePackage(Module);
    for i:=High(ModuleUnloadProcs) downto 0 do
      ModuleUnloadProcs[i](Module);
    dlclose(Pointer(Module));
    { once more for what was unmapped along with it (see rtl/win/sysutils.pp) }
    for i:=High(ModuleUnloadProcs) downto 0 do
      ModuleUnloadProcs[i](0);
  end;


function GetModuleHandle(const ModuleName: string): HMODULE;
  var
    FileName : RawByteString;
  begin
    FileName:=ToSingleByteFileSystemEncodedFileName(UnicodeString(ModuleName));
    Result:=HMODULE(dlopen(PAnsiChar(FileName),RTLD_NOW or RTLD_NOLOAD));
    if Result<>0 then
      dlclose(Pointer(Result));
  end;


function IsStaleModuleAddress(P: Pointer; Module: HMODULE): Boolean;
  var
    low,high : PByte;
  begin
    if Module<>0 then
      begin
        PkgImageRange(Module,low,high);
        if (PByte(P)>=low) and (PByte(P)<high) then
          exit(True);
      end;
    { msync fails on a page that is not mapped }
    Result:=PkgMSync(Pointer(PtrUInt(P) and not PtrUInt(4095)),1,PkgMsAsync)<>0;
  end;
