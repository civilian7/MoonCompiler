{
    Copyright (c) 1998-2002 by Florian Klaempfl, Pierre Muller

    This unit handles the symbol tables

    This program is free software; you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation; either version 2 of the License, or
    (at your option) any later version.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with this program; if not, write to the Free Software
    Foundation, Inc., 675 Mass Ave, Cambridge, MA 02139, USA.
 ****************************************************************************
}
unit symbase;

{$i fpcdefs.inc}

interface

    uses
       { common }
       cutils,cclasses,
       { global }
       globtype,globals,
       { symtable }
       symconst
       ;

{************************************************
            Needed forward pointers
************************************************}

    type
       TSymtable = class;

       { THashedIDString }

       THashedIDString = record
       private
         FId   : TIDString;
         FHash : Longword;
         procedure SetId(const s:TIDString);
       public
         property Id:TIDString read FId write SetId;
         property Hash:longword read FHash;
       end;


{************************************************
                 TDefEntry
************************************************}

      TDefEntry = class
         typ   : tdeftyp;
         defid : longint;
         owner : TSymtable;
      end;


{************************************************
                   TSymEntry
************************************************}

      { this object is the base for all symbol objects }
      TSymEntry = class(TFPHashObject)
      private
         FRealName : {$ifdef symansistr}TSymStr{$else}pshortstring{$endif};
         function GetEscapedRealName: TSymStr;
         function  GetRealname: TSymStr;
         procedure SetRealname(const ANewName: TSymStr);
      public
         typ   : tsymtyp;
         SymId : longint;
         Owner : TSymtable;
         destructor destroy;override;
         property RealName: TSymStr read GetRealName write SetRealName;
         property EscapedRealName: TSymStr read GetEscapedRealName;
      end;

{************************************************
                 TSymtable
************************************************}

       TSymtable = class
       public
          name      : pshortstring;
          realname  : pshortstring;
          FDefList  : TFPObjectList;
          FSymList  : TFPHashObjectList;
          { A table whose entries are still in the ppu (lazy_* below):
            0 loaded, 1 pending, 2 being loaded, 3 abandoned }
          lazystate : byte;
          lazywantderef,
          lazywantderefimpl : boolean;
          lazyregion : longint;
          lazymodule : TObject;
          defowner  : TDefEntry; { for records and objects }
          { enclosing symtable for blocksymtable scope; nil for all other types }
          blockparentst : TSymtable;
          moduleid  : longint;
          refcount  : smallint;
          currentvisibility : tvisibility;
          currentlyoptional : boolean;
          tableoptions : tsymtableoptions;
          { level of symtable, used for nested procedures }
          symtablelevel : byte;
          { do not allow to add new definitions, can be extended to symbols probably }
          sealed : boolean;
          symtabletype  : TSymtabletype;
          function GetDefList:TFPObjectList;{$ifdef USEINLINE}inline;{$endif}
          function GetSymList:TFPHashObjectList;{$ifdef USEINLINE}inline;{$endif}
          { the lists as they are, for a table read entry by entry (lazystate 4): to put an entry in }
          function lazy_symlist:TFPHashObjectList;
          function lazy_deflist:TFPObjectList;
          { reads the entries of a pending table from its unit's ppu }
          procedure lazy_materialize;virtual;
          { a unit's interface table read entry by entry (lazystate 4, 5 while
            one is being put in): one def or sym by its id, a sym by its name }
          procedure lazy_load_entry(isdef:boolean;id:longint);virtual;
          function lazy_find(const s:TIDString;hash:longword):TSymEntry;virtual;
          property DefList:TFPObjectList read GetDefList write FDefList;
          property SymList:TFPHashObjectList read GetSymList write FSymList;
          constructor Create(const s:string);
          { attention: only execute the a child's destructor if refcount is 1! }
          destructor  destroy;override;
          procedure freeinstance;override;
          function  getcopy:TSymtable;
          procedure clear;virtual;
          function  checkduplicate(var s:THashedIDString;sym:TSymEntry):boolean;virtual;
          procedure insertsym(sym:TSymEntry;checkdup:boolean=true);virtual;
          procedure Deletesym(sym:TSymEntry);virtual;
          function  Find(const s:TIDString) : TSymEntry;
          function  FindWithHash(const s:THashedIDString) : TSymEntry;virtual;
          procedure insertdef(def:TDefEntry);virtual;
          procedure deletedef(def:TDefEntry);
          function  iscurrentunit:boolean;virtual;
          { includes the flag in this symtable and all parent symtables; if
            it's already set the flag is not set again }
          procedure includeoption(option:tsymtableoption);
       end;

       psymtablestackitem = ^TSymtablestackitem;
       TSymtablestackitem = record
         symtable : TSymtable;
         saved_moduleid : longint;
         next     : psymtablestackitem;
       end;

       TSymtablestack = class
         stack : psymtablestackitem;
         constructor create;
         destructor destroy;override;
         procedure clear;
         function finditem(st:TSymtable):psymtablestackitem;
         procedure push(st:TSymtable); virtual;
         procedure pushafter(st,afterst:TSymtable); virtual;
         procedure pop(st:TSymtable); virtual;
         { Remove st from anywhere in the stack without raising an error if
           it is not present.  Used by the CTask PPU-cycle fix to excise a
           symtable that is about to be freed (via tmodule.reset) from a
           suspended module's saved symtablestack before RestoreState runs. }
         procedure remove(st:TSymtable);
         function  top:TSymtable;
         function getcopyuntil(finalst: TSymtable): TSymtablestack;
       end;


    var
       initialmacrosymtable: TSymtable;   { macros initially defined by the compiler or
                                            given on the command line. Is common
                                            for all files compiled and do not change. }
       macrosymtablestack,
       symtablestack        : TSymtablestack;

{$ifdef MEMDEBUG}
    var
      memrealnames : tmemdebug;
{$endif MEMDEBUG}


    type
      { The entries of a record or object symtable in a ppu, which the
        loader may leave unread until the table is used }
      tlazyregion = record
        ownerdefid,
        startpos,
        endpos,
        parent : longint;
        table : TSymtable;
      end;
      tlazyregions = array of tlazyregion;
      tlongintarray = array of longint;

    var
      lazy_ppu_enabled,
      lazy_ppu_entries : boolean;
      lazy_stat_entries,
      lazy_stat_loadall : longint;
      lazy_depth,
      lazy_stat_deferred,
      lazy_stat_materialized : longint;

implementation

    uses
       verbose;

{****************************************************************************
                              THashedIDString
****************************************************************************}

    procedure THashedIDString.SetId(const s:TIDString);
      begin
        FId:=s;
{$ifdef symansistr}
        if length(FId)>maxidlen then
          SetLength(FId,maxidlen);
{$endif}
        FHash:=FPHash(FId);
      end;


{****************************************************************************
                                TSymEntry
****************************************************************************}

    destructor TSymEntry.destroy;
      begin
{$ifdef MEMDEBUG}
        memrealnames.start;
{$endif MEMDEBUG}
{$ifndef symansistr}
        stringdispose(Frealname);
{$endif}
{$ifdef MEMDEBUG}
        memrealnames.stop;
{$endif MEMDEBUG}
        inherited destroy;
      end;


    function TSymEntry.GetRealname:TSymStr;
      begin
{$ifndef symansistr}
        if not assigned(FRealname) then
          internalerror(200611011);
        result:=FRealname^;
{$else}
       if FRealName='' then
         internalerror(200611011);
       result:=FRealName;
{$endif}
      end;


    function TSymEntry.GetEscapedRealName: TSymStr;
      begin
        result:=GetRealname;
        if result=Name then
          result:='$'+result;
      end;


    procedure TSymEntry.SetRealname(const ANewName:TSymStr);
      begin
{$ifndef symansistr}
        stringdispose(FRealname);
        FRealname:=stringdup(ANewName);
{$else}
        FRealname:=ANewName;
{$endif}
        if Hash<>$ffffffff then
          begin
            if ANewName[1]='$' then
              Rename(Copy(ANewName,2,length(ANewName)))
            else
              Rename(Upper(ANewName));
          end;
      end;


{****************************************************************************
                                TSymtable
****************************************************************************}

    constructor TSymtable.Create(const s:string);
      begin
         if s<>'' then
           begin
             name:=stringdup(upper(s));
             realname:=stringdup(s);
           end
         else
           begin
             name:=nil;
             realname:=nil;
           end;
         symtabletype:=abstractsymtable;
         symtablelevel:=0;
         defowner:=nil;
         FDefList:=TFPObjectList.Create(true);
         FSymList:=TFPHashObjectList.Create(true);
         refcount:=1;
         currentvisibility:=vis_public;
         currentlyoptional:=false;
      end;


    destructor TSymtable.destroy;
      begin
        { freeinstance decreases refcount }
        if refcount>1 then
          exit;
        if lazystate in [1,4,5] then
          lazystate:=3;
        Clear;
        FDefList.Free;
        FDefList := nil;
        { SymList can already be disposed or set to nil for withsymtable, }
        { but in that case Free does nothing                              }
        FSymList.Free;
        FSymList := nil;
        stringdispose(name);
        stringdispose(realname);
      end;


    procedure TSymtable.freeinstance;
      begin
        dec(refcount);
        if refcount=0 then
          inherited freeinstance;
      end;


    function TSymtable.getcopy:TSymtable;
      begin
        inc(refcount);
        result:=self;
      end;


    function TSymtable.iscurrentunit:boolean;
      begin
        result:=false;
      end;

    procedure TSymtable.includeoption(option: tsymtableoption);
      var
        st: tsymtable;
      begin
        if option in tableoptions then
          exit;
        include(tableoptions,option);
        { iterative approach should be faster than recursion based on calls }
        st:=self;
        while assigned(st.defowner) do
          begin
            st:=st.defowner.owner;
            { this can happen for specializations of routines that are not yet
              owned cause they might be thrown away again }
            if not assigned(st) then
              break;
            { the flag is already set, so by definition it is set in the
              owning symtables as well }
            if option in st.tableoptions then
              break;
            include(st.tableoptions,option);
          end;
      end;


    procedure TSymtable.clear;
      var
        i : integer;
      begin
         if lazystate in [1,4,5] then
           lazystate:=3;
         FSymList.Clear;
         { Prevent recursive calls between TDef.destroy and TSymtable.Remove }
         if FDefList.OwnsObjects then
           begin
             for i := 0 to FDefList.Count-1 do
               TDefEntry(FDefList[i]).Owner:=nil;
           end;
         FDefList.Clear;
      end;


    function TSymtable.GetDefList:TFPObjectList;
      begin
        if lazystate in [1,4] then
          lazy_materialize;
        result:=FDefList;
      end;


    function TSymtable.GetSymList:TFPHashObjectList;
      begin
        if lazystate in [1,4] then
          lazy_materialize;
        result:=FSymList;
      end;


    function TSymtable.lazy_symlist:TFPHashObjectList;
      begin
        if lazystate>=4 then
          result:=FSymList
        else
          result:=SymList;
      end;


    function TSymtable.lazy_deflist:TFPObjectList;
      begin
        if lazystate>=4 then
          result:=FDefList
        else
          result:=DefList;
      end;


    procedure TSymtable.lazy_materialize;
      begin
        internalerror(2026122001);
      end;


    procedure TSymtable.lazy_load_entry(isdef:boolean;id:longint);
      begin
        internalerror(2026122004);
      end;


    function TSymtable.lazy_find(const s:TIDString;hash:longword):TSymEntry;
      begin
        result:=nil;
      end;


    function TSymtable.checkduplicate(var s:THashedIDString;sym:TSymEntry):boolean;
      begin
        result:=(FindWithHash(s)<>nil);
      end;


    procedure TSymtable.insertsym(sym:TSymEntry;checkdup:boolean=true);
      var
        hashedid : THashedIDString;
      begin
         if checkdup then
           begin
             if sym.realname[1]='$' then
               hashedid.id:=Copy(sym.realname,2,maxidlen+1)
             else
               hashedid.id:=Upper(sym.realname);
             { First check for duplicates, this can change the symbol name
               in case of a duplicate entry }
             checkduplicate(hashedid,sym);
           end;
         { Now we can insert the symbol, any duplicate entries
           are renamed to an unique (and for users inaccessible) name }
         if sym.realname[1]='$' then
           sym.ChangeOwnerAndName(lazy_symlist,Copy(sym.realname,2,maxidlen+1))
         else if length(sym.realname)>maxidlen then
           sym.ChangeOwnerAndName(lazy_symlist,Upper(Copy(sym.realname,1,maxidlen)))
         else
           sym.ChangeOwnerAndName(lazy_symlist,Upper(sym.realname));
         sym.Owner:=self;
      end;


    procedure TSymtable.Deletesym(sym:TSymEntry);
      begin
        if sym.Owner<>self then
          internalerror(200611121);
        SymList.Remove(sym);
      end;


    procedure TSymtable.insertdef(def:TDefEntry);
      begin
         lazy_deflist.Add(def);
         def.owner:=self;
      end;


    procedure TSymtable.deletedef(def:TDefEntry);
      begin
        if def.Owner<>self then
          internalerror(200611122);
        def.Owner:=nil;
        DefList.Remove(def);
      end;


    function TSymtable.Find(const s : TIDString) : TSymEntry;
      begin
        if lazystate>=4 then
          begin
            result:=TSymEntry(FSymList.Find(s));
            if not assigned(result) then
              result:=lazy_find(s,FPHash(s));
          end
        else
          result:=TSymEntry(SymList.Find(s));
      end;


    function TSymtable.FindWithHash(const s:THashedIDString) : TSymEntry;
      begin
        if lazystate>=4 then
          begin
            result:=TSymEntry(FSymList.FindWithHash(s.id,s.hash));
            if not assigned(result) then
              result:=lazy_find(s.id,s.hash);
          end
        else
          result:=TSymEntry(SymList.FindWithHash(s.id,s.hash));
      end;


{****************************************************************************
                            Symtable Stack
****************************************************************************}

    constructor TSymtablestack.create;
      begin
        stack:=nil;
      end;


    destructor TSymtablestack.destroy;
      begin
        clear;
      end;


    procedure TSymtablestack.clear;
      var
        hp : psymtablestackitem;
      begin
        while assigned(stack) do
          begin
            hp:=stack;
            stack:=hp^.next;
            dispose(hp);
          end;
      end;

    function TSymtablestack.finditem(st: TSymtable): psymtablestackitem;
      begin
        if not assigned(stack) then
          internalerror(200601233);
        result:=stack;
        while assigned(result)and(result^.symtable<>st) do
          result:=result^.next;
      end;

    procedure TSymtablestack.push(st:TSymtable);
      var
        hp : psymtablestackitem;
      begin
        new(hp);
        hp^.symtable:=st;
        hp^.next:=stack;
        stack:=hp;
      end;

    procedure TSymtablestack.pushafter(st,afterst:TSymtable);
      var
        hp,afteritem: psymtablestackitem;
      begin
        afteritem:=finditem(afterst);
        if assigned(afteritem) then
          begin
            new(hp);
            hp^.symtable:=st;
            hp^.next:=afteritem^.next;
            afteritem^.next:=hp;
          end
        else
          internalerror(201309171);
      end;

    procedure TSymtablestack.pop(st:TSymtable);
      var
        hp : psymtablestackitem;
      begin
        if not assigned(stack) then
          internalerror(200601231);
        if stack^.symtable<>st then
          internalerror(200601232);
        hp:=stack;
        stack:=hp^.next;
        dispose(hp);
      end;


    procedure TSymtablestack.remove(st: TSymtable);
      { Remove st from anywhere in the stack.  If st appears more than once
        (which should not happen in normal operation) all occurrences are
        removed.  A missing st is silently ignored. }
      var
        prev, cur, nxt: psymtablestackitem;
      begin
        prev:=nil;
        cur:=stack;
        while assigned(cur) do
          begin
            nxt:=cur^.next;
            if cur^.symtable=st then
              begin
                if assigned(prev) then
                  prev^.next:=nxt
                else
                  stack:=nxt;
                dispose(cur);
                { do NOT update prev ? the item at prev is still valid }
              end
            else
              prev:=cur;
            cur:=nxt;
          end;
      end;


    function TSymtablestack.top:TSymtable;
      begin
        if not assigned(stack) then
          internalerror(2006012304);
        result:=stack^.symtable;
      end;


  function addstitemreverse(st: TSymtablestack; finalst: tsymtable; curitem: psymtablestackitem): boolean;
    begin
      if not assigned(curitem) then
        begin
          result:=true;
          exit;
        end;
      if addstitemreverse(st,finalst,curitem^.next) then
        begin
          st.push(curitem^.symtable);
          result:=curitem^.symtable<>finalst
        end
      else
        result:=false
    end;


  function TSymtablestack.getcopyuntil(finalst: TSymtable): TSymtablestack;
    begin
      result:=TSymtablestack.create;
      addstitemreverse(result,finalst,stack);
    end;


{$ifdef MEMDEBUG}
initialization
  memrealnames:=TMemDebug.create('Realnames');
  memrealnames.stop;

finalization
  memrealnames.free;
  memrealnames := nil;
{$endif MEMDEBUG}
end.
