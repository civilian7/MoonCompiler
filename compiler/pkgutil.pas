{
    Copyright (c) 2013-2016 by Free Pascal Development Team

    This unit implements basic parts of the package system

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

unit pkgutil;

{$i fpcdefs.inc}

interface

  uses
    fmodule,fpkg,link,cstreams,cclasses;

  procedure createimportlibfromexternals;
  Function RewritePPU(const PPUFn:String;OutStream:TCStream):Boolean;
  procedure export_unit(u:tmodule);
  procedure export_package_initfinal;
  procedure export_package_stringtables;
  procedure export_package_packageflags;
  procedure export_package_regprocs;
  procedure load_packages;
  procedure add_package(const name:string;ignoreduplicates:boolean;direct:boolean);
  procedure add_package_unit_ref(package:tpackage);
  procedure add_package_libs(l:tlinker);
  procedure check_for_indirect_package_usages(modules:tlinkedlist);

implementation

  uses
    sysutils,
    globtype,systems,
    cutils,
    globals,verbose,
    aasmbase,aasmdata,aasmcnst,
    symtype,symconst,symsym,symdef,symbase,symtable,
    node,nld,ncal,nutils,
    psub,pdecsub,
    ppu,entfile,fpcp,
    export;

  procedure procexport(const s : string);
    var
      hp : texported_item;
    begin
      hp:=texported_item.create;
      hp.name:=stringdup(s);
      hp.options:=hp.options+[eo_name];
      exportlib.exportprocedure(hp);
    end;


  procedure varexport(const s : string);
    var
      hp : texported_item;
    begin
      hp:=texported_item.create;
      hp.name:=stringdup(s);
      hp.options:=hp.options+[eo_name];
      exportlib.exportvar(hp);
    end;


  { True when a symtable ultimately lives in a unit's implementation part.
    For methods of (possibly nested) record/object types this walks up the
    defowner chain to the containing module-level symtable. }
  function ownedbystaticsymtable(st:tsymtable):boolean;
    begin
      while assigned(st) and (st.symtabletype in [objectsymtable,recordsymtable]) do
        st:=tdef(st.defowner).owner;
      result:=assigned(st) and (st.symtabletype=staticsymtable);
    end;


  function exportableprocdef(pd:tprocdef;symtable:tsymtable):boolean;
    begin
      result:=
        not(pd.proccalloption in [pocall_internproc]) and
        not (df_generic in pd.defoptions) and
        ((pd.procoptions*[po_external])=[]) and
        { a dispinterface's member (and its property accessors) has no body: a call is a late-bound dispatch }
        not (po_dispid in pd.procoptions) and
        (
          (symtable.symtabletype in [globalsymtable,recordsymtable,objectsymtable]) or
          (symtable.symtabletype=staticsymtable)
        ) and
        (
          { interface symbols are exported unconditionally;
            implementation-only symbols (unit level or methods of
            implementation types, however deeply nested) only when the
            object file actually carries them as globals -- i.e. public,
            or referenced from an inlined routine (df_has_global_ref).
            Exporting anything else would name symbols the linker
            cannot resolve. }
          not ownedbystaticsymtable(symtable) or
          ([po_public,po_has_public_name]*pd.procoptions<>[]) or
          (df_has_global_ref in pd.defoptions)
        );
    end;


  procedure exportprocsym(sym:tprocsym;symtable:tsymtable);
    var
      i : longint;
      pd : tprocdef;
    begin
      for i:=0 to tprocsym(sym).ProcdefList.Count-1 do
        begin
          pd:=tprocdef(tprocsym(sym).procdeflist[i]);
          if exportableprocdef(pd,symtable) then
            begin
              exportallprocdefnames(tprocsym(sym),pd,[eo_name,eo_no_sym_name]);
            end;
        end;
    end;


  { An overload declared only in the implementation, whose name already exists
    in the interface, is attached to the *interface* procsym -- it gets no
    procsym of its own in the implementation symtable. tprocsym.buildderef
    (symsym.pas) then persists only those procdefs whose owner is the procsym's
    own symtable, so the interface procsym in the .ppu carries the interface
    overloads alone.

    Such a procdef is in neither symlist walk of export_unit, and the package
    never exports it -- while the object file does define it globally, because
    an inlined interface routine calls it. Consumers of the package then hit
    "Undefined symbol" on the expanded inline body.

    Measured 2026-09-02 on sysutils:
      Trim(S:unicodestring)               -- interface, inline
      Trim(S:unicodestring;m:TTrimMode)   -- implementation only  <- missing
    The interface TRIM procsym carried 3 procdefs (the interface overloads);
    the 2-argument ones showed up in no walk at all.

    So reach them through the implementation DefList. Procdefs whose procsym
    does live in this symtable are already covered by the symlist walk. }
  procedure exportimplementationonlyprocdefs(u:tmodule);
    var
      i : longint;
      def : tdef;
      pd : tprocdef;
    begin
      if not assigned(u.localsymtable) then
        exit;
      for i:=0 to u.localsymtable.DefList.Count-1 do
        begin
          def:=tdef(u.localsymtable.DefList[i]);
          { deflist may hold NIL entries }
          if not assigned(def) or (def.typ<>procdef) then
            continue;
          pd:=tprocdef(def);
          if not assigned(pd.procsym) or (pd.procsym.owner=u.localsymtable) then
            continue;
          if exportableprocdef(pd,u.localsymtable) then
            exportallprocdefnames(tprocsym(pd.procsym),pd,[eo_name,eo_no_sym_name]);
        end;
    end;


  procedure exportabstractrecorddef(def:tabstractrecorddef;symtable:tsymtable); forward;
  procedure exportname(const s:tsymstr); forward;


  procedure exportabstractrecordsymproc(sym:tobject;arg:pointer);
    begin
      case tsym(sym).typ of
        typesym:
          begin
            { a nested type's tables, as export_typedef does for a unit's types: a consumer that reuses a
              specialization of this package (TList<string>) refers to the RTTI of its nested "TArrayOfT" }
            if (ttypesym(sym).typedef.owner=tsymtable(arg)) and
               ([df_internal,df_generic]*ttypesym(sym).typedef.defoptions=[]) then
              begin
                if ds_rtti_table_written in ttypesym(sym).typedef.defstates then
                  exportname(ttypesym(sym).typedef.rtti_mangledname(fullrtti));
                if (ds_init_table_written in ttypesym(sym).typedef.defstates) and
                   ttypesym(sym).typedef.needs_separate_initrtti then
                  exportname(ttypesym(sym).typedef.rtti_mangledname(initrtti));
              end;
            case ttypesym(sym).typedef.typ of
              objectdef,
              recorddef:
                exportabstractrecorddef(tabstractrecorddef(ttypesym(sym).typedef),tsymtable(arg));
              else
                ;
            end;
          end;
        procsym:
          begin
            { don't export methods of interfaces }
            if is_interface(tdef(tabstractrecordsymtable(arg).defowner)) then
              exit;
            exportprocsym(tprocsym(sym),tsymtable(arg));
          end;
        staticvarsym:
          begin
            { class vars of implementation types: same rule as unit-level
              statics in insert_export -- only when actually global }
            if ownedbystaticsymtable(tsymtable(arg)) and
                ([vo_is_public,vo_has_global_ref]*tstaticvarsym(sym).varoptions=[]) then
              exit;
            varexport(tsym(sym).mangledname);
          end;
        else
          ;
      end;
    end;


  procedure exportname(const s:tsymstr);
    var
      hp : texported_item;
    begin
      hp:=texported_item.create;
      hp.name:=stringdup(s);
      hp.options:=hp.options+[eo_name];
      exportlib.exportvar(hp);
    end;


  procedure exportabstractrecorddef(def:tabstractrecorddef;symtable:tsymtable);
    begin
      { for cross unit type aliases this might happen }
      if def.owner<>symtable then
        exit;
      { don't export generics or their nested types }
      if df_generic in def.defoptions then
        exit;
      def.symtable.SymList.ForEachCall(@exportabstractrecordsymproc,def.symtable);
      if def.typ=objectdef then
        begin
          if (oo_has_vmt in tobjectdef(def).objectoptions) then
            exportname(tobjectdef(def).vmt_mangledname);
          if is_interface(def) then
            begin
              if assigned(tobjectdef(def).iidguid) then
                exportname(make_mangledname('IID',def.owner,def.objname^));
              exportname(make_mangledname('IIDSTR',def.owner,def.objname^));
            end;
        end;
    end;


  procedure export_typedef(def:tdef;symtable:tsymtable;global:boolean);
    begin
      if ([df_internal,df_generic]*def.defoptions<>[]) or
          { happens with type renaming declarations ("abc = xyz") }
          (def.owner<>symtable) then
        exit;
      if not (global or is_class(def)) then
        begin
          { Implementation-only types used to be skipped entirely, but an
            inline routine in the interface may expand into a consumer of
            the package and call methods of such a type -- e.g. the system
            unit's heap manager: SYSTEM$_$HEAPINC_$_THREADSTATE_$__$$_ORPHAN
            is referenced by every program built against an rtl package and
            was not exported, so the DLL failed to load. Walk record/object
            types so their methods reach exportprocsym, which only exports
            the ones the object file actually carries as globals
            (po_public / df_has_global_ref). }
          if not (def.typ in [recorddef,objectdef]) then
            exit;
          { A specialization made in a unit's implementation (TProc<TObject>
            for a local TInterfacedSet<TObject>) is reused by a consumer
            that needs the same one: it refers to the package's RTTI of it,
            which was not exported - the IID and IIDSTR were, through
            exportabstractrecorddef - and the program did not start
            (RTTI_$$MGS_$$_TPROC$1$MGS..., lumiStudio over rtl.fpl). }
          if df_specialization in def.defoptions then
            begin
              if ds_rtti_table_written in def.defstates then
                exportname(def.rtti_mangledname(fullrtti));
              if (ds_init_table_written in def.defstates) and
                  def.needs_separate_initrtti then
                exportname(def.rtti_mangledname(initrtti));
            end;
        end
      else
        begin
          if ds_rtti_table_written in def.defstates then
            exportname(def.rtti_mangledname(fullrtti));
          if (ds_init_table_written in def.defstates) and
              def.needs_separate_initrtti then
            exportname(def.rtti_mangledname(initrtti));
        end;
      case def.typ of
        recorddef,
        objectdef:
          exportabstractrecorddef(tabstractrecorddef(def),symtable);
        else
          ;
      end;
    end;


  procedure insert_export(sym : TObject;arg:pointer);
    var
      isglobal,
      publiconly : boolean;
    begin
      publiconly:=tsymtable(arg).symtabletype=staticsymtable;
      isglobal:=tsymtable(arg).symtabletype=globalsymtable;
      case TSym(sym).typ of
        { ignore: }
        unitsym,
        syssym,
        namespacesym,
        propertysym,
        enumsym:
          ;
        constsym:
          begin
            { Both kinds must be checked. With a Unicode RTL a resourcestring
              is created as constwresourcestring (pdecl.pas); testing only
              constresourcestring here made a package export none of its
              individual resource strings, only the START/END markers. The rest
              of the compiler tests the set; these places in this unit were
              the exception. }
            if tconstsym(sym).consttyp in [constresourcestring,constwresourcestring] then
              varexport(make_mangledname('RESSTR',tsym(sym).owner,tsym(sym).name));
          end;
        typesym:
          begin
            export_typedef(ttypesym(sym).typedef,tsymtable(arg),isglobal);
          end;
        procsym:
          begin
            exportprocsym(tprocsym(sym),tsymtable(arg));
          end;
        staticvarsym:
          begin
            if publiconly and ([vo_is_public,vo_has_global_ref]*tstaticvarsym(sym).varoptions=[]) then
              exit;
            { HInstance: every image has its own }
            if tstaticvarsym(sym).mangledname=module_hinstance_name then
              exit;
            varexport(tsym(sym).mangledname);
          end;
        absolutevarsym:
          ;
        else
          begin
            //writeln('unknown: ',TSym(sym).typ);
            internalerror(2016080501);
          end;
      end;
    end;


  { The typed constants of a unit's inline routines (TC_$UNIT$_$ROUTINE_$$_NAME, System.Hash's
    THashSHA2.Reset seeds): a consumer that expands the routine refers to them, but no symlist walk of
    the unit reaches a routine's own symbols. The routine's local symtable is kept for inlining. }
  procedure exportinlinetypedconsts(st:tsymtable);
    var
      i,j : longint;
      def : tdef;
      sym : tsym;
    begin
      if not assigned(st) then
        exit;
      for i:=0 to st.DefList.Count-1 do
        begin
          def:=tdef(st.DefList[i]);
          if not assigned(def) then
            continue;
          case def.typ of
            procdef:
              if tprocdef(def).has_inlininginfo and assigned(tprocdef(def).localst) and
                 not (df_generic in def.defoptions) then
                for j:=0 to tprocdef(def).localst.SymList.Count-1 do
                  begin
                    sym:=tsym(tprocdef(def).localst.SymList[j]);
                    if (sym.typ=staticvarsym) and
                       (tstaticvarsym(sym).varoptions*[vo_is_external,vo_is_weak_external]=[]) then
                      varexport(tstaticvarsym(sym).mangledname);
                  end;
            objectdef,recorddef:
              if not (df_generic in def.defoptions) then
                exportinlinetypedconsts(tabstractrecorddef(def).symtable);
            else
              ;
          end;
        end;
    end;


  { RTTI_$$MGS_$$_<type>, INIT_$$MGS$_$<type>_$__$$_<nested type>, VMT_$$MGS_$$_<class>: a prefix in capital
    letters, then the place of the unit's name taken by $MGS (make_mangledname for a canonical
    specialization). A routine's name has no prefix ($MGS$_$...) and is not meant here: a routine is imported
    from the package of the unit its definition was read from. }
  function is_specialization_data_name(const name:TSymStr):boolean;
    var
      i,p : longint;
    begin
      result:=false;
      p:=pos('_$$MGS',name);
      if (p<2) or (p>16) then
        exit;
      for i:=1 to p-1 do
        if not (name[i] in ['A'..'Z']) then
          exit;
      result:=true;
    end;


  procedure export_unit(u: tmodule);
    var
      i : longint;
      sym : tasmsymbol;
    begin
      u.globalsymtable.symlist.ForEachCall(@insert_export,u.globalsymtable);
      { check localsymtable for exports too to get public symbols }
      u.localsymtable.symlist.ForEachCall(@insert_export,u.localsymtable);
      { neither walk reaches implementation-only overloads of interface names }
      exportimplementationonlyprocdefs(u);
      exportinlinetypedconsts(u.globalsymtable);
      exportinlinetypedconsts(u.localsymtable);

      { create special exports }
      if mf_init in u.moduleflags then
        procexport(make_mangledname('INIT$',u.globalsymtable,''));
      if mf_finalize in u.moduleflags then
        procexport(make_mangledname('FINALIZE$',u.globalsymtable,''));
      if mf_threadvars in u.moduleflags then
        varexport(make_mangledname('THREADVARLIST',u.globalsymtable,''));
      if mf_wideinits in u.moduleflags then
        varexport(make_mangledname('WIDEINITS',u.globalsymtable,''));
      if mf_resstrinits in u.moduleflags then
        varexport(make_mangledname('RESSTRINITS',u.globalsymtable,''));
      if mf_has_resourcestrings in u.moduleflags then
        begin
          varexport(ctai_typedconstbuilder.get_vectorized_dead_strip_section_symbol_start('RESSTR',u.localsymtable,[]).name);
          varexport(ctai_typedconstbuilder.get_vectorized_dead_strip_section_symbol_end('RESSTR',u.localsymtable,[]).name);
        end;

      if not (target_info.system in systems_indirect_var_imports) then
        for i:=0 to u.publicasmsyms.count-1 do
          begin
            sym:=tasmsymbol(u.publicasmsyms[i]);
            if sym.bind=AB_INDIRECT then
              varexport(sym.name);
          end;

      { The RTTI and init tables of types without a name (an "array of T"
        written in a declaration, def<number>): global in the object file, but
        no typesym leads export_typedef to them. A consumer that inlines or
        specializes code using such a type refers to its table (a unit of the
        sc package to INIT_$SYSTEM.THREADING_$$_def000008A4), which then was
        not exported and the package failed to load (0xC0000139). Named types
        are exported through their typesym above. }
      for i:=0 to u.publicasmsyms.count-1 do
        begin
          sym:=tasmsymbol(u.publicasmsyms[i]);
          if (sym.bind=AB_GLOBAL) and
             ((copy(sym.name,1,5)='RTTI_') or (copy(sym.name,1,5)='INIT_')) and
             (pos('_$$_def',sym.name)>0) then
            varexport(sym.name);
        end;

      { The tables and variables of specializations (RTTI_$$MGS_$$_TARRAY$1$MGS<hash>): their names carry no
        unit, so a module that refers to one - through a specialization it reuses from some unit's interface -
        takes it from the first package a unit of which has the name among its public symbols
        (findpackagewithsym). The symlist walks above do not export all of those: of a specialization made
        only in an implementation export_typedef left out whatever is no class, record or interface
        (System.Holiday's TArray<TNotifyEvent>, a variable's type there and an inline variable's; a
        procedural type). A program over rtl.fpl then imported the dynamic array's RTTI, which vclctrls.fpl
        exports and rtl.fpl did not: it did not start (0xC0000139; lumi refuses to link it, LUMI0011).
        Whatever findpackagewithsym accepts is exported, by the same test: a global data symbol of the unit
        with such a name. }
      for i:=0 to u.publicasmsyms.count-1 do
        begin
          sym:=tasmsymbol(u.publicasmsyms[i]);
          if (sym.bind=AB_GLOBAL) and
             (sym.typ in [AT_DATA,AT_DATA_FORCEINDIRECT,AT_DATA_NOINDIRECT]) and
             is_specialization_data_name(sym.name) then
            varexport(sym.name);
        end;
    end;


  procedure export_package_initfinal;
    begin
      { The table itself is emitted by tnodeutils.InsertInitFinalTable under
        the asm symbol INITFINAL. Publishing it lets a run-time loader find
        the package's units:

          GetProcAddress(handle, 'INITFINAL')

        yields a PInitFinalTable whose Procs[1..TableCount] hold the INIT$ /
        FINALIZE$ entry points of the units this package contains. The name is
        per-image, so it does not clash with the host program's own
        (unexported) INITFINAL. }
      varexport('INITFINAL');
    end;


  procedure export_package_stringtables;
    begin
      { Emitted by tnodeutils under the names a program has them under, for
        the units this package contains: the resourcestrings, the typed
        constants that follow a resourcestring and the WideString typed
        constants. A program lists the units it uses in tables of its own; a
        loader hands these to the RTL for a package loaded at run time
        (objpas.RegisterResourceStringTables, System.InitializeWideConstants).
        The names are per-image, as INITFINAL is. }
      varexport('FPC_RESOURCESTRINGTABLES');
      varexport('FPC_RESSTRINITTABLES');
      varexport('FPC_WIDEINITTABLES');
      { where the package's resources are, for FindResource on its handle }
      if (target_info.system=system_x86_64_linux) and (target_res.id=res_elf) then
        varexport('FPC_RESLOCATION');
    end;


  procedure export_package_packageflags;
    begin
      { Emitted by tnodeutils.InsertPackageFlags as the asm symbol
        PACKAGEFLAGS. A host that only ever sees the DLL -- it does not get
        the .pcp -- reads the package kind from here:

          bit 0  design-time only, must not be linked into a program
          bit 1  run-time only, must not be installed into an IDE

        Both clear means either use, which is Delphi's default. }
      varexport('PACKAGEFLAGS');
    end;


  procedure export_package_regprocs;
    begin
      { Emitted by tnodeutils.InsertRegProcsTable as the asm symbol REGPROCS.
        An IDE calls these at *install* time, never at link or load time --
        that is Delphi's contract, and it is why a run-time program never
        pays for the palette. The layout is

          TableCount : PtrUInt
          Procs      : array[1..TableCount] of record
                         Proc     : procedure;
                         UnitName : ^ShortString;
                       end;

        Not emitted at all for a RUNONLY package, so the absence of this
        export means "nothing here is installable", which is different from
        an export whose TableCount happens to be 0. }
      varexport('REGPROCS');
    end;

  Function RewritePPU(const PPUFn:String;OutStream:TCStream):Boolean;
    Var
      MakeStatic : Boolean;
    Var
      buffer : array[0..$1fff] of byte;
      inppu,
      outppu : tcompilerppufile;
      { lazy table index: where each entry of the unit's ppu went }
      lazyidx : tlongintarray;
      inpos,outpos : tlongintarray;
      npos : longint;
      b,
      untilb : byte;


      l,m    : longint;
      ext,
      s      : string;
      ppuversion : dword;
    procedure notepos;
      begin
        if npos>=length(inpos) then
          begin
            setlength(inpos,npos*2+4096);
            setlength(outpos,npos*2+4096);
          end;
        inpos[npos]:=inppu.nextentrypos;
        outpos[npos]:=outppu.nextentrypos;
        inc(npos);
      end;

    function newpos(old:longint;out moved:longint):boolean;
      var
        lo,hi,mid : longint;
      begin
        lo:=0;
        hi:=npos-1;
        while lo<=hi do
          begin
            mid:=(lo+hi) shr 1;
            if inpos[mid]=old then
              begin
                moved:=outpos[mid];
                exit(true);
              end;
            if inpos[mid]<old then
              lo:=mid+1
            else
              hi:=mid-1;
          end;
        moved:=-1;
        result:=false;
      end;

    procedure movelazyindex;
      var
        p,i,n : longint;
        ok : boolean;
      begin
        if length(lazyidx)<3 then
          exit;
        ok:=true;
        p:=3;
        for i:=0 to lazyidx[1]-1 do
          begin
            if p+5>length(lazyidx) then
              exit;
            ok:=newpos(lazyidx[p+1],lazyidx[p+1]) and ok;
            ok:=newpos(lazyidx[p+2],lazyidx[p+2]) and ok;
            n:=lazyidx[p+4];
            inc(p,5+n);
            if (n<0) or (p>=length(lazyidx)) then
              exit;
            n:=lazyidx[p];
            inc(p,1+n);
            if (n<0) or (p>length(lazyidx)) then
              exit;
          end;
        { the entries of the interface table }
        if ok and (p+3<length(lazyidx)) and (lazyidx[p]=longint(lazy_entries_magic)) then
          begin
            ok:=newpos(lazyidx[p+1],lazyidx[p+1]);
            n:=lazyidx[p+2];
            if (n<0) or (p+3+2*n>=length(lazyidx)) then
              exit;
            for i:=0 to n-1 do
              ok:=newpos(lazyidx[p+4+2*i],lazyidx[p+4+2*i]) and ok;
            p:=p+3+2*n;
            n:=lazyidx[p];
            if (n<0) or (p+1+3*n>length(lazyidx)) then
              exit;
            for i:=0 to n-1 do
              ok:=newpos(lazyidx[p+2+3*i],lazyidx[p+2+3*i]) and ok;
          end;
        if ok then
          outppu.lazy_writeraw(lazyidx);
      end;

    begin
      Result:=false;
      MakeStatic:=False;
      npos:=0;
      inppu:=tcompilerppufile.create(PPUFn);
      if not inppu.openfile then
       begin
         inppu.free;
         inppu := nil;
         Comment(V_Error,'Could not open : '+PPUFn);
         Exit;
       end;
    { Check the ppufile }
      if not inppu.CheckPPUId then
       begin
         inppu.free;
         inppu := nil;
         Comment(V_Error,'Not a PPU File : '+PPUFn);
         Exit;
       end;
      ppuversion:=inppu.getversion;
      if ppuversion<>CurrentPPUVersion then
       begin
         inppu.free;
         inppu := nil;
         Comment(V_Error,'Wrong PPU Version '+tostr(ppuversion)+' in '+PPUFn);
         Exit;
       end;
    { Already a lib? }
      if (inppu.header.common.flags and uf_in_library)<>0 then
       begin
         inppu.free;
         inppu := nil;
         Comment(V_Error,'PPU is already in a library : '+PPUFn);
         Exit;
       end;
    { We need a static linked unit, but we also accept those without .o file }
      if (inppu.header.common.flags and (uf_static_linked or uf_no_link))=0 then
       begin
         inppu.free;
         inppu := nil;
         Comment(V_Error,'PPU is not static linked : '+PPUFn);
         Exit;
       end;
    { Check if shared is allowed }
      if tsystem(inppu.header.common.target) in [system_i386_go32v2] then
       begin
         Comment(V_Error,'Shared library not supported for ppu target, switching to static library');
         MakeStatic:=true;
       end;
    { Create the new ppu }
      outppu:=tcompilerppufile.create(PPUFn);
      outppu.createstream(OutStream);
      inppu.lazy_readindex(lazyidx);
    { Create new header, with the new flags }
      outppu.header:=inppu.header;
      outppu.header.common.flags:=outppu.header.common.flags or uf_in_library;
      if MakeStatic then
       outppu.header.common.flags:=outppu.header.common.flags or uf_static_linked
      else
       outppu.header.common.flags:=outppu.header.common.flags or uf_shared_linked;
    { read until the object files are found }
      untilb:=iblinkunitofiles;
      repeat
        notepos;
        b:=inppu.readentry;
        if b in [ibendinterface,ibend] then
         begin
           inppu.free;
           inppu := nil;
           outppu.free;
           outppu := nil;
           Comment(V_Error,'No files to be linked found : '+PPUFn);
           Exit;
         end;
        if b<>untilb then
         begin
           repeat
             inppu.getdatabuf(buffer,sizeof(buffer),l);
             outppu.putdata(buffer,l);
           until l<sizeof(buffer);
           outppu.writeentry(b);
         end;
      until (b=untilb);
    { the object files. They are not added to the package module's own list: the
      unit is loaded, and tlinker.AddModuleFiles takes them from it, from the
      unit's folder. By its name alone a file is looked for elsewhere, and what
      is found there is linked beside the unit's own }
      case b of
        iblinkunitofiles :
          begin
            { add all o files, and save the entry when not creating a static
              library to keep staticlinking possible }
            while not inppu.endofentry do
             begin
               s:=inppu.getstring;
               m:=inppu.getlongint;
               if not MakeStatic then
                begin
                  outppu.putstring(s);
                  outppu.putlongint(m);
                end;
             end;
            if not MakeStatic then
             outppu.writeentry(b);
          end;
    {    iblinkunitstaticlibs :
          begin
            AddToLinkFiles(ExtractLib(inppu.getstring));
            if not inppu.endofentry then
             begin
               repeat
                 inppu.getdatabuf(buffer^,bufsize,l);
                 outppu.putdata(buffer^,l);
               until l<bufsize;
               outppu.writeentry(b);
             end;
           end; }
      end;
    { just add a new entry with the new lib }
      if MakeStatic then
       begin
         outppu.putstring('imp'+current_module.realmodulename^);
         outppu.putlongint(link_static);
         outppu.writeentry(iblinkunitstaticlibs)
       end
      else
       begin
         outppu.putstring('imp'+current_module.realmodulename^);
         outppu.putlongint(link_shared);
         outppu.writeentry(iblinkunitsharedlibs);
       end;
    { read all entries until the end and write them also to the new ppu }
      repeat
        notepos;
        b:=inppu.readentry;
      { don't write ibend, that's written automatically }
        if b<>ibend then
         begin
           if b=iblinkothersharedlibs then
             begin
               while not inppu.endofentry do
                 begin
                   s:=inppu.getstring;
                   m:=inppu.getlongint;

                   outppu.putstring(s);
                   outppu.putlongint(m);

                   { strip lib prefix }
                   if copy(s,1,3)='lib' then
                     delete(s,1,3);
                   ext:=ExtractFileExt(s);
                   if ext<>'' then
                     delete(s,length(s)-length(ext)+1,length(ext));

                   current_module.linkOtherSharedLibs.add(s,link_always);
                 end;
             end
           else
             repeat
               inppu.getdatabuf(buffer,sizeof(buffer),l);
               outppu.putdata(buffer,l);
             until l<sizeof(buffer);
           outppu.writeentry(b);
         end;
      until b=ibend;
    { write the last stuff and close }
      outppu.flush;
      outppu.writeheader;
      movelazyindex;
      outppu.free;
      outppu := nil;
      inppu.free;
      inppu := nil;
      Result:=True;
    end;


  procedure load_packages;
    var
      i,j : longint;
      pcp: tpcppackage;
      entry,
      entryreq : ppackageentry;
      name,
      uname : string;
    begin
      if not (tf_supports_packages in target_info.flags) then
        exit;
      i:=0;
      while i<packagelist.count do
        begin
          entry:=ppackageentry(packagelist[i]);
          if assigned(entry^.package) then
            internalerror(2013053104);
          Comment(V_Info,'Loading package: '+entry^.realpkgname);
          pcp:=tpcppackage.create(entry^.realpkgname);
          pcp.loadpcp;
          entry^.package:=pcp;

          { add all required packages that are not yet part of packagelist }
          for j:=0 to pcp.requiredpackages.count-1 do
            begin
              name:=pcp.requiredpackages.NameOfIndex(j);
              uname:=upper(name);
              if not assigned(packagelist.Find(uname)) then
                begin
                  New(entryreq);
                  entryreq^.realpkgname:=name;
                  entryreq^.package:=nil;
                  entryreq^.usedunits:=0;
                  entryreq^.direct:=false;
                  packagelist.add(uname,entryreq);
                end;
            end;

          Inc(i);
        end;

      { all packages are now loaded, so we can fill in the links of the required packages }
      for i:=0 to packagelist.count-1 do
        begin
          entry:=ppackageentry(packagelist[i]);
          if not assigned(entry^.package) then
            internalerror(2015111301);
          for j:=0 to entry^.package.requiredpackages.count-1 do
            begin
              if assigned(entry^.package.requiredpackages[j]) then
                internalerror(2015111303);
              entryreq:=packagelist.find(upper(entry^.package.requiredpackages.NameOfIndex(j)));
              if not assigned(entryreq) then
                internalerror(2015111302);
              entry^.package.requiredpackages[j]:=entryreq^.package;
            end;
        end;
    end;


  procedure add_package(const name:string;ignoreduplicates:boolean;direct:boolean);
    var
      entry : ppackageentry;
      i : longint;
    begin
      for i:=0 to packagelist.count-1 do
        begin
          if packagelist.nameofindex(i)=name then
            begin
              if not ignoreduplicates then
                Message1(package_e_duplicate_package,name);
              exit;
            end;
        end;
      new(entry);
      entry^.package:=nil;
      entry^.realpkgname:=name;
      entry^.usedunits:=0;
      entry^.direct:=direct;
      packagelist.add(upper(name),entry);
    end;


  procedure add_package_unit_ref(package: tpackage);
    var
      pkgentry : ppackageentry;
    begin
      pkgentry:=ppackageentry(packagelist.find(package.packagename^));
      if not assigned(pkgentry) then
        internalerror(2015100302);
      inc(pkgentry^.usedunits);
    end;


  procedure add_package_libs(l:tlinker);
    var
      pkgentry : ppackageentry;
      i : longint;
      pkgname : tpathstr;
    begin
      if target_info.system in systems_indirect_var_imports then
        { we're using import libraries anyway }
        exit;
      { the landing pads of the module's own code call into libgcc_s, which
        the module has from the System unit only when it contains it }
      if (packagelist.count>0) and (tf_use_psabieh in target_info.flags) then
        l.sharedlibfiles.concat('gcc_s');
      for i:=0 to packagelist.count-1 do
        begin
          pkgentry:=ppackageentry(packagelist[i]);
          if pkgentry^.usedunits>0 then
            begin
              //writeln('package used: ',pkgentry^.realpkgname);
              pkgname:=pkgentry^.package.pplfilename;
              if copy(pkgname,1,length(target_info.sharedlibprefix))=target_info.sharedlibprefix then
                delete(pkgname,1,length(target_info.sharedlibprefix));
              if copy(pkgname,length(pkgname)-length(target_info.sharedlibext)+1,length(target_info.sharedlibext))=target_info.sharedlibext then
                delete(pkgname,length(pkgname)-length(target_info.sharedlibext)+1,length(target_info.sharedlibext));
              //writeln('adding library: ', pkgname);
              l.sharedlibfiles.concat(pkgname);
            end
          else
            {writeln('ignoring package: ',pkgentry^.realpkgname)};
        end;
    end;


  procedure check_for_indirect_package_usages(modules:tlinkedlist);
    var
      uu : tused_unit;
      pentry : ppackageentry;
    begin
      uu:=tused_unit(modules.first);
      while assigned(uu) do
        begin
          if assigned(uu.u.package) then
            begin
              pentry:=ppackageentry(packagelist.find(uu.u.package.packagename^));
              if not assigned(pentry) then
                internalerror(2015112304);
              if not pentry^.direct then
                Message2(package_w_unit_from_indirect_package,uu.u.realmodulename^,uu.u.package.realpackagename^);
            end;

          uu:=tused_unit(uu.Next);
        end;
    end;


  { Symbols referenced from an inlined body are not registered on the
    consumer side.

    addsymref -> tmodule.addimportedsym runs while call and load nodes are
    parsed, but an inlined body is expanded from a copy of the node tree
    already parsed in the original unit, so that registration never happens in
    the consuming module. The symbol is then missing from unitimportsyms and
    no import entry is made: the object file references it and the package
    exports it, yet the linker reports "Undefined symbol".

    Reproduction: TEncoding.GetUTF8 is inline and its body passes
    @CreateUTF8. In a consumer built against the RTL package, addsymref sees
    GETUTF8 but never CREATEUTF8 -> Undefined symbol: ...TENCODING_$__$$_CREATEUTF8...

    So when an inline routine is imported, the symbols its body reaches are
    collected as well. processimportedsyms below runs over a work list, so a
    collected symbol that is itself inline is followed into its body too.

    The fix stays inside the package machinery: addsymref and inline
    expansion on the ordinary compilation path are left unchanged. }
  function collect_inlined_refs(var n: tnode; arg: pointer): foreachnoderesult;
    var
      lst : tfpobjectlist;
      sym : tsym;
    begin
      result:=fen_true;
      lst:=tfpobjectlist(arg);
      sym:=nil;
      case n.nodetype of
        loadn:
          if assigned(tloadnode(n).symtableentry) and
             (tloadnode(n).symtableentry.typ in [procsym,staticvarsym,constsym]) then
            sym:=tsym(tloadnode(n).symtableentry);
        calln:
          if assigned(tcallnode(n).procdefinition) and
             (tcallnode(n).procdefinition.typ=procdef) and
             assigned(tprocdef(tcallnode(n).procdefinition).procsym) then
            sym:=tsym(tprocdef(tcallnode(n).procdefinition).procsym);
        else
          ;
      end;
      if assigned(sym) and (lst.indexof(sym)<0) then
        lst.add(sym);
    end;


  procedure collectinlinerefs(pd:tprocdef;work:tfpobjectlist);
    begin
      if not pd.has_inlininginfo or not assigned(pd.inlininginfo) then
        exit;
      if not assigned(pd.inlininginfo^.code) then
        exit;
      foreachnodestatic(pd.inlininginfo^.code,@collect_inlined_refs,work);
    end;


  procedure createimportlibfromexternals;
    type
      tcacheentry=record
        pkg:tpackage;
        sym:tasmsymbol;
      end;
      pcacheentry=^tcacheentry;
    var
      cache : tfphashlist;
      alreadyloaded : tfpobjectlist;
      { packaged units whose implementation-level cross-unit references have
        already been imported -- see importlocalrefprocdefs }
      handledpkgmodules : tfpobjectlist;
      { alreadyloaded by identity, and every asm name its symbols stand for
        (a routine's mangled and alias names, its DLL import name; a
        variable's; a resource string's): a find each instead of walking
        all of them for every symbol (lumiStudio's program: about a third of
        the time of a build with nothing to compile) }
      alreadyloadedset : tfphashlist;
      alreadyloadednames : tfphashlist;


      function symkey(sym:tobject):TSymStr;
        begin
          result:=hexstr(ptruint(sym),sizeof(ptruint)*2);
        end;


      procedure addloadedname(const name:TSymStr;sym:tobject);
        begin
          if (name<>'') and not assigned(alreadyloadednames.find(name)) then
            alreadyloadednames.add(name,sym);
        end;


      { the names of alreadyloaded's symbols, once the first pass has made it }
      procedure collectloadednames;
        var
          j,k : longint;
          psym : tsymentry;
          pd : tprocdef;
          item : TCmdStrListItem;
        begin
          for j:=0 to alreadyloaded.count-1 do
            begin
              psym:=tsymentry(alreadyloaded[j]);
              case psym.typ of
                procsym:
                  for k:=0 to tprocsym(psym).procdeflist.count-1 do
                    begin
                      pd:=tprocdef(tprocsym(psym).procdeflist[k]);
                      addloadedname(pd.mangledname,psym);
                      item:=TCmdStrListItem(pd.aliasnames.first);
                      while assigned(item) do
                        begin
                          addloadedname(item.str,psym);
                          item:=TCmdStrListItem(item.next);
                        end;
                      if [po_external,po_has_importdll]*pd.procoptions=[po_external,po_has_importdll] then
                        addloadedname(proc_get_importname(pd),psym);
                    end;
                staticvarsym:
                  addloadedname(tstaticvarsym(psym).mangledname,psym);
                constsym:
                  begin
                    if not (tconstsym(psym).consttyp in [constresourcestring,constwresourcestring]) then
                      internalerror(2016072202);
                    addloadedname(make_mangledname('RESSTR',psym.owner,psym.name),psym);
                  end;
                else
                  internalerror(2014101003);
              end;
            end;
        end;


      function findpackagewithsym(symname:tsymstr):tcacheentry;
        var
          i,j : longint;
          pkgentry : ppackageentry;
          unitentry : pcontainedunit;
        begin
          result.sym:=nil;
          result.pkg:=nil;
          { A DLL import thunk (_$dll$kernel32$GetCurrentProcessId, see
            make_dllmangledname) belongs to the image that calls the DLL: every
            module imports the function from the DLL itself. A unit of a
            required package can list the same name among its public symbols,
            but the package does not export it, so resolving the thunk there
            made the module unloadable (STATUS_ENTRYPOINT_NOT_FOUND). }
          if (target_info.system in systems_all_windows+systems_nativent) and
             (copy(symname,1,6)='_$dll$') then
            exit;
          for i:=0 to packagelist.count-1 do
            begin
              pkgentry:=ppackageentry(packagelist[i]);
              for j:=0 to pkgentry^.package.containedmodules.count-1 do
                begin
                  unitentry:=pcontainedunit(pkgentry^.package.containedmodules[j]);
                  if not assigned(unitentry^.module) then
                    { the unit is not loaded }
                    continue;
                  result.sym:=tasmsymbol(tmodule(unitentry^.module).publicasmsyms.find(symname));
                  if assigned(result.sym) then
                    begin
                      { completely ignore other external symbols }
                      if result.sym.bind in [ab_external,ab_weak_external] then
                        begin
                          result.sym:=nil;
                          continue;
                        end;
                      { only accept global symbols of the used unit }
                      if result.sym.bind<>ab_global then
                        begin
                          result.sym:=nil;
                          result.pkg:=nil;
                        end
                      else
                        result.pkg:=pkgentry^.package;
                      exit;
                    end;
                end;
            end;
          result.sym:=nil;
          result.pkg:=nil;
        end;


    procedure processasmsyms(symlist:tfphashobjectlist);
      var
        i : longint;
        sym : tasmsymbol;
        cacheentry : pcacheentry;
        impname,symname : TSymStr;
        suffixidx : longint;
      begin
        for i:=0 to symlist.count-1 do
          begin
            sym:=tasmsymbol(symlist[i]);
            if not (sym.bind in [ab_external,ab_external_indirect]) then
              continue;

            { remove the indirect suffix }
            symname:=sym.name;
            if sym.bind=ab_external_indirect then
              begin
                suffixidx:=pos(suffix_indirect,symname);
                if suffixidx=length(symname)-length(suffix_indirect)+1 then
                  symname:=copy(symname,1,suffixidx-1)
                else
                  internalerror(2016062401);
              end;

            { did we already import the symbol? }
            cacheentry:=pcacheentry(cache.find(symname));
            if assigned(cacheentry) then
              continue;

            { was the symbol already imported in the previous pass? }
            if assigned(alreadyloadednames.find(symname)) then begin
              { add a dummy entry }
              new(cacheentry);
              cacheentry^.pkg:=nil;
              cacheentry^.sym:=sym;
              cache.add(symname,cacheentry);
              continue;
            end;

            new(cacheentry);
            cacheentry^:=findpackagewithsym(symname);
            cache.add(symname,cacheentry);

            { use cacheentry^.sym instead of sym, because for the later typ
              is always at_none in case of an external symbol }
            if assigned(cacheentry^.pkg) then
              begin
                impname:=symname;
                if cacheentry^.sym.typ=AT_DATA then
                  { import as the $indirect symbol if it as a variable }
                  impname:=symname+suffix_indirect;
                current_module.addexternalimport(cacheentry^.pkg.pplfilename,symname,impname,0,cacheentry^.sym.typ=at_data,false);
              end;
          end;
      end;


    { The package that defines the routine an "external name" declaration of a packaged unit names: sysutils'
      StrLen is external name 'FPC_PCHAR_LENGTH', System's. It used to be imported from the package of the
      declaring unit, which is wrong once System is in another package below it (the platform's win64 under
      its rtl): that package does not export it, and the module did not load (0xC0000139). }
    function definingpackage(const name:TSymStr;fallback:tpackage):tpackage;
      var
        i,j,k,l : longint;
        pkgentry : ppackageentry;
        unitentry : pcontainedunit;
        st : tsymtable;
        sym : tsym;
        def : tprocdef;
      begin
        for i:=0 to packagelist.count-1 do
          begin
            pkgentry:=ppackageentry(packagelist[i]);
            if not assigned(pkgentry^.package) then
              continue;
            for j:=0 to pkgentry^.package.containedmodules.count-1 do
              begin
                unitentry:=pcontainedunit(pkgentry^.package.containedmodules[j]);
                if not assigned(unitentry^.module) then
                  continue;
                st:=tmodule(unitentry^.module).globalsymtable;
                if not assigned(st) then
                  continue;
                { a routine that is not external has its name among the unit's
                  public symbols: a table read entry by entry is read whole
                  only for a unit that can hold it }
                if (st.lazystate>=4) and
                   not assigned(tmodule(unitentry^.module).publicasmsyms.find(name)) then
                  continue;
                for k:=0 to st.symlist.count-1 do
                  begin
                    sym:=tsym(st.symlist[k]);
                    if sym.typ<>procsym then
                      continue;
                    for l:=0 to tprocsym(sym).procdeflist.count-1 do
                      begin
                        def:=tprocdef(tprocsym(sym).procdeflist[l]);
                        if not (po_external in def.procoptions) and
                           (def.has_alias_name(name) or (def.mangledname=name)) then
                          exit(pkgentry^.package);
                      end;
                  end;
              end;
          end;
        result:=fallback;
      end;


    procedure import_proc_symbol(pd:tprocdef;pkg:tpackage);
      var
        item : TCmdStrListItem;
      begin
        if po_external in pd.procoptions then
          pkg:=definingpackage(pd.mangledname,pkg);
        item := TCmdStrListItem(pd.aliasnames.first);
        if not assigned(item) then
          { at least import the mangled name }
          current_module.addexternalimport(pkg.pplfilename,pd.mangledname,pd.mangledname,0,false,false);
        while assigned(item) do
          begin
            current_module.addexternalimport(pkg.pplfilename,item.str,item.str,0,false,false);
            item := TCmdStrListItem(item.next);
          end;
       end;


    { processimportedsyms below reaches a packaged unit's routines through the
      procsym recorded at the use site, and walks that procsym's procdeflist.
      An overload declared only in the implementation is attached to the
      *interface* procsym, and symsym.tprocsym.buildderef persists only the
      procdefs owned by that procsym's own symtable -- so it is not in the list
      and no import entry is generated for it. The reference itself is real: it
      comes from expanding an inlined interface routine that calls it, which is
      also why the compiler marked the def df_has_global_ref and the package
      exports it.

      So once per packaged unit we reach, import its implementation-level
      procdefs that carry that mark. The set is small (a handful per unit) and
      is exactly what exportprocsym on the package side lets out, so this adds
      no import that the package cannot satisfy. }
    procedure importlocalrefprocdefs(m:tmodule;pkg:tpackage);
      var
        i : longint;
        def : tdef;
      begin
        if not assigned(m.localsymtable) then
          exit;
        for i:=0 to m.localsymtable.DefList.Count-1 do
          begin
            def:=tdef(m.localsymtable.DefList[i]);
            { deflist may hold NIL entries }
            if not assigned(def) or (def.typ<>procdef) then
              continue;
            if not (df_has_global_ref in def.defoptions) then
              continue;
            { a routine of a DLL (GetCurrentProcessId in the system unit's
              implementation): imported from the DLL by every module, as
              processimportedsyms does for interface ones. The package does
              not export the import thunk; importing it from there made the
              module unloadable (STATUS_ENTRYPOINT_NOT_FOUND). }
            if [po_external,po_has_importdll]*tprocdef(def).procoptions=[po_external,po_has_importdll] then
              import_external_proc(tprocdef(def))
            else
              import_proc_symbol(tprocdef(def),pkg);
          end;
      end;


    procedure processimportedsyms(syms:tfpobjectlist);
      { syms is a list of tunitimportsym }
      var
        i,j,k,l : longint;
        pkgentry : ppackageentry;
        sym : TSymEntry;
        srsymtable : tsymtable;
        module : tmodule;
        unitentry : pcontainedunit;
        name : tsymstr;
        pd : tprocdef;
        work : tfpobjectlist;
      begin
        { Run over a work list, so that symbols collected from inlined bodies
          can be appended and get the same treatment (see collect_inlined_refs). }
        work:=tfpobjectlist.create(false);
        try
        for i:=0 to syms.count-1 do
          work.add(tunitimportsym(syms[i]).sym);
        i:=0;
        while i<work.count do
          begin
            sym:=tsym(work[i]);
            inc(i);
            if not (sym.typ in [staticvarsym,procsym,constsym]) or
                (
                  (sym.typ=constsym) and
                  not (tconstsym(sym).consttyp in [constresourcestring,constwresourcestring])
                ) then
              continue;
            if assigned(alreadyloadedset.find(symkey(sym))) then
              continue;
            { HInstance: every image has its own }
            if (sym.typ=staticvarsym) and
               (tstaticvarsym(sym).mangledname=module_hinstance_name) then
              continue;
            { determine the unit of the symbol }
            srsymtable:=sym.owner;
            while not (srsymtable.symtabletype in [staticsymtable,globalsymtable]) do
              srsymtable:=srsymtable.defowner.owner;
            module:=tmodule(loaded_units.first);
            while assigned(module) do
              begin
                if (module.globalsymtable=srsymtable) or (module.localsymtable=srsymtable) then
                  break;
                module:=tmodule(module.next);
              end;
            if not assigned(module) then
              internalerror(2014101001);
            if (uf_in_library and module.headerflags)=0 then
              { unit is not part of a package, so no need to handle it }
              continue;
            { loaded by a package? }
            for j:=0 to packagelist.count-1 do
              begin
                pkgentry:=ppackageentry(packagelist[j]);
                for k:=0 to pkgentry^.package.containedmodules.count-1 do
                  begin
                    unitentry:=pcontainedunit(pkgentry^.package.containedmodules[k]);
                    if unitentry^.module=module then
                      begin
                        if handledpkgmodules.indexof(module)<0 then
                          begin
                            handledpkgmodules.add(module);
                            importlocalrefprocdefs(module,pkgentry^.package);
                          end;
                        case sym.typ of
                          constsym:
                            begin
                              if not (tconstsym(sym).consttyp in [constresourcestring,constwresourcestring]) then
                                internalerror(2016072201);
                              name:=make_mangledname('RESSTR',sym.owner,sym.name);
                              current_module.addexternalimport(pkgentry^.package.pplfilename,name,name+suffix_indirect,0,true,false);
                            end;
                          staticvarsym:
                            begin
                              name:=tstaticvarsym(sym).mangledname;
                              current_module.addexternalimport(pkgentry^.package.pplfilename,name,name+suffix_indirect,0,true,false);
                            end;
                          procsym:
                            begin
                              for l:=0 to tprocsym(sym).procdeflist.count-1 do
                                begin
                                  pd:=tprocdef(tprocsym(sym).procdeflist[l]);
                                  if [po_external,po_has_importdll]*pd.procoptions=[po_external,po_has_importdll] then
                                    { if we use an external procedure of another unit we
                                      need to import it ourselves from the correct library }
                                    import_external_proc(pd)
                                  else
                                    import_proc_symbol(pd,pkgentry^.package);
                                  { for an inline routine, also collect what its body reaches }
                                  collectinlinerefs(pd,work);
                                end;
                            end;
                          else
                            internalerror(2014101002);
                        end;
                        alreadyloaded.add(sym);
                        alreadyloadedset.add(symkey(sym),sym);
                      end;
                  end;
              end;
          end;
        finally
          work.free;
        end;
      end;


    var
      module : tmodule;
      i : longint;
    begin
      cache:=tfphashlist.create;
      { check each external asm symbol of each unit of the package whether it is
        contained in the unit of a loaded package (and thus an import entry
        is needed) }
      alreadyloaded:=tfpobjectlist.create(false);
      alreadyloadedset:=tfphashlist.create;
      alreadyloadednames:=tfphashlist.create;
      handledpkgmodules:=tfpobjectlist.create(false);

      { first pass to find all symbols that were not loaded by asm name }
      module:=tmodule(loaded_units.first);
      while assigned(module) do
        begin
          if not assigned(module.package) then
            processimportedsyms(module.unitimportsyms);
          module:=tmodule(module.next);
        end;

      { second pass to find all symbols that were loaded by asm name }
      collectloadednames;
      module:=tmodule(loaded_units.first);
      while assigned(module) do
        begin
          if not assigned(module.package) then
            processasmsyms(module.externasmsyms);
          module:=tmodule(module.next);
        end;

      alreadyloaded.free;
      alreadyloaded := nil;
      alreadyloadedset.free;
      alreadyloadednames.free;
      handledpkgmodules.free;
      handledpkgmodules := nil;
      for i:=0 to cache.count-1 do
        dispose(pcacheentry(cache[i]));
      cache.free;
      cache := nil;
    end;


end.

