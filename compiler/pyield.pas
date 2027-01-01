{
    Iterator functions: a function with "yield" becomes a class that
    implements IEnumerator<T> (and IEnumerable<T>)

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
{$i fpcdefs.inc}
unit pyield;

interface

uses
  node,symtype,symdef,procinfo;

{ T if def is IEnumerable<T> or IEnumerator<T>, otherwise nil; enumerator is
  the IEnumerator<T> }
function iterator_element(def:tdef;out enumerator:tobjectdef):tdef;

{ the node of "yield value" in the routine that is parsed }
function create_yield(value:tnode):tnode;

{ The end of parsing a routine that returns an enumerable: turns a body with
  "yield" into the class, and prepares the try statements of any other. }
procedure finish_iterator(pi:tprocinfo);

implementation

uses
  globtype,globals,cutils,cclasses,constexp,verbose,fmodule,
  symconst,symbase,symsym,symtable,defutil,pparautl,
  pass_1,nbas,ncal,nmem,nmat,nld,ncnv,nflw,nadd,ncon,nset,nutils,nobj,
  ngenutil,optloop,procdefutil,psub;

const
  { values of the field State; 1.. are the places behind a yield }
  state_start = 0;
  state_done = -1;
  state_enumerable = -2;

type
  pvaruse = ^tvaruse;
  tvaruse = record
    sym : tabstractnormalvarsym;
    run : longint;
    hoist : boolean;
    { a field of the iterator or a local of the routine with the body }
    newsym : tsym;
    { the value a parameter had at the call }
    initial : tfieldvarsym;
  end;

  ptempuse = ^ttempuse;
  ttempuse = record
    info : ptempinfo;
    run : longint;
    hoist,
    isreference : boolean;
    field : tfieldvarsym;
  end;

  pregion = ^tregion;
  tregion = record
    parent : longint;
    code : tnode;
  end;

  titerator = class
    pi : tcgprocinfo;
    pd : tprocdef;
    { what a step gives }
    element : tdef;
    enumerator,
    clsdef : tobjectdef;
    enumerable : boolean;
    vars,
    temps,
    regions : tfplist;
    run : longint;
    { the labels behind the yields, and nodes that left the tree }
    labels,
    garbage : tfplist;
    forcehoist : boolean;
    statefield,
    currentfield,
    regionfield : tfieldvarsym;
    { the routine whose code is converted }
    target : tprocdef;
    step,
    leave : tprocdef;
    steppi,
    leavepi : tcgprocinfo;
    constructor create(api:tcgprocinfo);
    destructor destroy;override;
    function find_var(sym:tsym):pvaruse;
    function find_temp(info:ptempinfo):ptempuse;
    procedure use(n:tnode);
    procedure new_run;
    procedure convert_loops(var n:tnode);
    procedure scan(n:tnode);
    procedure transform(var n:tnode;region,loopregion:longint);
    procedure make_region(var n:tnode;region,loopregion:longint);
    procedure make_yield(var n:tnode);
    function check:boolean;
    function add_field(const name:string;def:tdef):tfieldvarsym;
    procedure add_fields;
    function new_method(const name:string;rettype:tdef;potype:tproctypeoption;isvirtual:boolean;out mpi:tcgprocinfo):tprocdef;
    function self_field(apd:tprocdef;f:tfieldvarsym):tnode;
    function leave_to(region:longint):tnode;
    procedure begin_code(api:tcgprocinfo);
    procedure end_code(api:tcgprocinfo;body:tnode);
    { replaces the variables and temps in n that are fields now }
    procedure convert_tree(var n:tnode);
    procedure convert(api:tcgprocinfo;var n:tnode);
    function generate_body:tnode;
    procedure generate_leave;
    procedure generate_methods;
    function generate_factory:tnode;
    procedure lower;
  end;


function iterator_element(def:tdef;out enumerator:tobjectdef):tdef;

  function is_objpas_generic(d:tdef;const name:string):boolean;
    begin
      result:=is_interface(d) and
        assigned(tobjectdef(d).genericdef) and
        (tobjectdef(d).genericdef.typ=objectdef) and
        assigned(tobjectdef(d).genericdef.owner) and
        assigned(tobjectdef(d).genericdef.owner.name) and
        (tobjectdef(d).genericdef.owner.name^='OBJPAS') and
        (copy(upper(tobjectdef(tobjectdef(d).genericdef).objname^),1,length(name))=name);
    end;

  function result_of(d:tobjectdef;const name:string):tdef;
    var
      sym : tsym;
    begin
      result:=nil;
      sym:=tsym(d.symtable.find(name));
      if assigned(sym) and (sym.typ=procsym) and (tprocsym(sym).procdeflist.count=1) then
        result:=tprocdef(tprocsym(sym).procdeflist[0]).returndef;
    end;

  begin
    result:=nil;
    enumerator:=nil;
    if not assigned(def) then
      exit;
    if is_objpas_generic(def,'IENUMERATOR$') then
      enumerator:=tobjectdef(def)
    else if is_objpas_generic(def,'IENUMERABLE$') then
      begin
        def:=result_of(tobjectdef(def),'GETENUMERATOR');
        if is_interface(def) then
          enumerator:=tobjectdef(def);
      end;
    if assigned(enumerator) then
      result:=result_of(enumerator,'GETCURRENT');
  end;


function create_yield(value:tnode):tnode;
  var
    sym : tlocalvarsym;
    enumerator : tobjectdef;
    element : tdef;
    block : tblocknode;
    statements : tstatementnode;
    pd : tprocdef;
  begin
    pd:=current_procinfo.procdef;
    element:=iterator_element(pd.returndef,enumerator);
    if not assigned(element) then
      begin
        if not(df_generic in pd.defoptions) then
          message(parser_e_yield_needs_enumerable);
        exit(value);
      end;
    if not assigned(current_procinfo.yieldsym) then
      begin
        if (pd.parast.symtablelevel>normal_function_level) or
           (po_anonymous in pd.procoptions) then
          message(parser_e_yield_nested);
        sym:=clocalvarsym.create('$yield',vs_value,element,[vo_is_internal]);
        pd.localst.insertsym(sym);
        sym.varstate:=vs_readwritten;
        addsymref(sym);
        current_procinfo.yieldsym:=sym;
      end;
    block:=internalstatements(statements);
    include(block.blocknodeflags,bnf_yield);
    addstatement(statements,cassignmentnode.create(
      cloadnode.create(tsym(current_procinfo.yieldsym),tsym(current_procinfo.yieldsym).owner),value));
    result:=block;
  end;


{ tree helpers }

function is_yield(n:tnode):boolean;inline;
  begin
    result:=(n.nodetype=blockn) and (bnf_yield in tblocknode(n).blocknodeflags);
  end;


function find_yield(var n:tnode;arg:pointer):foreachnoderesult;
  begin
    if is_yield(n) then
      result:=fen_norecurse_true
    else
      result:=fen_false;
  end;


function has_yield(n:tnode):boolean;
  begin
    result:=assigned(n) and foreachnodestatic(pm_postprocess,n,@find_yield,nil);
  end;


{ a Break or Continue for a loop around n }
function find_jump(var n:tnode;arg:pointer):foreachnoderesult;
  begin
    case n.nodetype of
      breakn,continuen:
        result:=fen_norecurse_true;
      whilerepeatn,forn:
        result:=fen_norecurse_false;
      else
        result:=fen_false;
    end;
  end;


function has_jump(n:tnode):boolean;
  begin
    result:=assigned(n) and foreachnodestatic(pm_postprocess,n,@find_jump,nil);
  end;


{ a try..finally that becomes a region }
function find_region(var n:tnode;arg:pointer):foreachnoderesult;
  begin
    if (n.nodetype=tryfinallyn) and has_yield(ttryfinallynode(n).left) then
      result:=fen_norecurse_true
    else
      result:=fen_false;
  end;


function outline_finalizer(var n:tnode;arg:pointer):foreachnoderesult;
  begin
    result:=fen_false;
    if n.nodetype=tryfinallyn then
      ttryfinallynode(n).outline_finalizer;
  end;


type
  pjumparg = ^tjumparg;
  tjumparg = record
    iterator : titerator;
    region,
    loopregion : longint;
  end;


{ code without yield in a region that is left by a Break or Continue }
function transform_jump(var n:tnode;arg:pointer):foreachnoderesult;
  var
    jump : pjumparg absolute arg;
    block : tblocknode;
    statements : tstatementnode;
  begin
    result:=fen_false;
    case n.nodetype of
      whilerepeatn,forn:
        result:=fen_norecurse_false;
      tryfinallyn:
        if has_jump(ttryfinallynode(n).left) then
          begin
            jump^.iterator.make_region(n,jump^.region,jump^.loopregion);
            result:=fen_norecurse_true;
          end;
      breakn,continuen:
        begin
          block:=internalstatements(statements);
          addstatement(statements,jump^.iterator.leave_to(jump^.loopregion));
          addstatement(statements,n);
          n:=block;
          typecheckpass(n);
          result:=fen_norecurse_true;
        end;
      else
        ;
    end;
  end;


procedure collect_use_in(var n:tnode;arg:pointer);forward;
procedure convert_node_in(var n:tnode;arg:pointer);forward;

function collect_use(var n:tnode;arg:pointer):foreachnoderesult;
  var
    iterator : titerator absolute arg;
    variable : pvaruse;
    temp : ptempuse;
  begin
    result:=fen_false;
    case n.nodetype of
      loadn:
        begin
          variable:=iterator.find_var(tloadnode(n).symtableentry);
          if not assigned(variable) then
            exit;
          if variable^.run=0 then
            variable^.run:=iterator.run
          else if variable^.run<>iterator.run then
            variable^.hoist:=true;
          if iterator.forcehoist then
            variable^.hoist:=true;
        end;
      calln:
        { an inherited call takes its Self from here; foreachnode does not come by }
        if assigned(tcallnode(n).call_self_node) then
          collect_use_in(tcallnode(n).call_self_node,arg);
      tempcreaten,
      temprefn,
      tempdeleten:
        begin
          temp:=iterator.find_temp(ttempbasenode(n).tempinfo);
          if temp^.run=0 then
            temp^.run:=iterator.run
          else if temp^.run<>iterator.run then
            temp^.hoist:=true;
          if (n.nodetype=tempcreaten) and
             (ti_reference in ttempcreatenode(n).tempflags) then
            temp^.isreference:=true;
        end;
      else
        ;
    end;
  end;


{ Result, Exit(Value) and nothing else that reads the function result }
function find_result(var n:tnode;arg:pointer):foreachnoderesult;
  begin
    result:=fen_false;
    if (n.nodetype=loadn) and
       (tloadnode(n).symtableentry.typ in [localvarsym,paravarsym]) and
       (vo_is_funcret in tabstractnormalvarsym(tloadnode(n).symtableentry).varoptions) then
      begin
        messagepos(n.fileinfo,parser_e_yield_result);
        result:=fen_norecurse_true;
      end
    else if (n.nodetype=exitn) and assigned(texitnode(n).left) then
      begin
        messagepos(n.fileinfo,parser_e_yield_result);
        result:=fen_norecurse_true;
      end;
  end;


procedure collect_use_in(var n:tnode;arg:pointer);
begin
  foreachnodestatic(pm_postprocess,n,@collect_use,arg);
end;

function convert_node(var n:tnode;arg:pointer):foreachnoderesult;
  var
    iterator : titerator absolute arg;
    variable : pvaruse;
    temp : ptempuse;
    usageflags : tnodeflags;
    oldpos : tfileposinfo;
    selfpointer : boolean;
    hp : tnode;
    statements : tstatementnode;
  begin
    result:=fen_false;
    oldpos:=current_filepos;
    current_filepos:=n.fileinfo;
    case n.nodetype of
      loadn:
        begin
          variable:=iterator.find_var(tloadnode(n).symtableentry);
          if assigned(variable) and assigned(variable^.newsym) then
            begin
              usageflags:=n.flags*[nf_write,nf_modify,nf_address_taken,nf_load_procvar];
              selfpointer:=loadnf_load_addr in tloadnode(n).loadnodeflags;
              if variable^.newsym.typ=fieldvarsym then
                begin
                  hp:=iterator.self_field(iterator.target,tfieldvarsym(variable^.newsym));
                  if selfpointer and not is_implicit_pointer_object_type(variable^.sym.vardef) then
                    hp:=caddrnode.create_internal(hp);
                end
              else
                begin
                  hp:=cloadnode.create(variable^.newsym,variable^.newsym.owner);
                  if loadnf_isinternal_ignoreconst in tloadnode(n).loadnodeflags then
                    include(tloadnode(hp).loadnodeflags,loadnf_isinternal_ignoreconst);
                end;
              hp.flags:=hp.flags+usageflags;
              n.free;
              n:=hp;
              typecheckpass(n);
              result:=fen_norecurse_true;
            end;
        end;
      calln:
        if assigned(tcallnode(n).call_self_node) then
          convert_node_in(tcallnode(n).call_self_node,arg);
      temprefn:
        begin
          temp:=iterator.find_temp(ttempbasenode(n).tempinfo);
          if temp^.hoist then
            begin
              usageflags:=n.flags*[nf_write,nf_modify,nf_address_taken,nf_load_procvar];
              hp:=iterator.self_field(iterator.target,temp^.field);
              if temp^.isreference then
                hp:=cderefnode.create(hp);
              hp.flags:=hp.flags+usageflags;
              n.free;
              n:=hp;
              typecheckpass(n);
              result:=fen_norecurse_true;
            end;
        end;
      tempcreaten:
        begin
          temp:=iterator.find_temp(ttempbasenode(n).tempinfo);
          if temp^.hoist then
            begin
              hp:=temp^.info^.tempinitcode;
              temp^.info^.tempinitcode:=nil;
              if not assigned(hp) then
                hp:=cnothingnode.create
              else if temp^.isreference then
                begin
                  iterator.convert_tree(hp);
                  hp:=cassignmentnode.create_internal(
                    iterator.self_field(iterator.target,temp^.field),
                    caddrnode.create_internal(hp));
                end
              else
                iterator.convert_tree(hp);
              { the references go on using the information of the temp }
              ttempcreatenode(n).ftemplvalue:=nil;
              iterator.garbage.add(n);
              n:=hp;
              typecheckpass(n);
              result:=fen_norecurse_true;
            end;
        end;
      tempdeleten:
        begin
          temp:=iterator.find_temp(ttempbasenode(n).tempinfo);
          if temp^.hoist then
            begin
              if is_managed_type(temp^.info^.typedef) and not temp^.isreference and
                 not ttempdeletenode(n).release_to_normal then
                begin
                  hp:=internalstatements(statements);
                  addstatement(statements,cnodeutils.finalize_data_node(
                    iterator.self_field(iterator.target,temp^.field)));
                  addstatement(statements,cnodeutils.initialize_data_node(
                    iterator.self_field(iterator.target,temp^.field),false));
                end
              else
                hp:=cnothingnode.create;
              iterator.garbage.add(n);
              n:=hp;
              typecheckpass(n);
              result:=fen_norecurse_true;
            end;
        end;
      else
        ;
    end;
    current_filepos:=oldpos;
  end;

procedure convert_node_in(var n:tnode;arg:pointer);
  begin
    foreachnodestatic(pm_postprocess,n,@convert_node,arg);
  end;


function find_self(apd:tprocdef):tsym;
  var
    i : longint;
  begin
    for i:=0 to apd.parast.symlist.count-1 do
      begin
        result:=tsym(apd.parast.symlist[i]);
        if (result.typ=paravarsym) and (vo_is_self in tparavarsym(result).varoptions) then
          exit;
      end;
    internalerror(2027010110);
    result:=nil;
  end;


function load(sym:tsym):tnode;
  begin
    result:=cloadnode.create(sym,sym.owner);
  end;


function int_const(value:longint):tnode;
  begin
    result:=cordconstnode.create(value,s32inttype,false);
  end;


{ titerator }

constructor titerator.create(api:tcgprocinfo);
  begin
    pi:=api;
    pd:=api.procdef;
    vars:=tfplist.create;
    temps:=tfplist.create;
    regions:=tfplist.create;
    labels:=tfplist.create;
    garbage:=tfplist.create;
    element:=iterator_element(pd.returndef,enumerator);
    enumerable:=enumerator<>pd.returndef;
  end;


destructor titerator.destroy;
  var
    i : longint;
  begin
    for i:=0 to vars.count-1 do
      dispose(pvaruse(vars[i]));
    for i:=0 to temps.count-1 do
      dispose(ptempuse(temps[i]));
    for i:=0 to regions.count-1 do
      dispose(pregion(regions[i]));
    { the nodes of temps that are fields now }
    for i:=0 to garbage.count-1 do
      tnode(garbage[i]).free; // no nil needed
    garbage.free;
    garbage:=nil;
    vars.free;
    vars:=nil;
    temps.free;
    temps:=nil;
    regions.free;
    regions:=nil;
    labels.free;
    labels:=nil;
    inherited destroy;
  end;


{ the entry of a local or a parameter of the function, nil for other symbols }
function titerator.find_var(sym:tsym):pvaruse;
  var
    i : longint;
    isblock : boolean;
  begin
    result:=nil;
    if not assigned(sym) or not(sym.typ in [localvarsym,paravarsym]) then
      exit;
    for i:=0 to vars.count-1 do
      if pvaruse(vars[i])^.sym=sym then
        exit(pvaruse(vars[i]));
    isblock:=assigned(pd.blocklocalsymtables) and
      (pd.blocklocalsymtables.indexof(sym.owner)>=0);
    if not isblock and (sym.owner<>pd.localst) and (sym.owner<>pd.parast) then
      exit;
    new(result);
    fillchar(result^,sizeof(result^),0);
    result^.sym:=tabstractnormalvarsym(sym);
    { Only a variable that is declared among the statements has no value from
      an earlier step. A managed one would be finalized in each step. }
    result^.hoist:=not isblock or is_managed_type(tabstractvarsym(sym).vardef);
    vars.add(result);
  end;


function titerator.find_temp(info:ptempinfo):ptempuse;
  var
    i : longint;
  begin
    for i:=0 to temps.count-1 do
      if ptempuse(temps[i])^.info=info then
        exit(ptempuse(temps[i]));
    new(result);
    fillchar(result^,sizeof(result^),0);
    result^.info:=info;
    temps.add(result);
  end;


procedure titerator.use(n:tnode);
  begin
    if assigned(n) then
      foreachnodestatic(pm_postprocess,n,@collect_use,self);
  end;


procedure titerator.new_run;
  begin
    inc(run);
  end;


{ A for loop keeps its bound in a register: with a yield in its body it has to
  be a while loop with temps. }
procedure titerator.convert_loops(var n:tnode);
  var
    i : longint;
    hp : tnode;
  begin
    if not has_yield(n) or is_yield(n) then
      exit;
    case n.nodetype of
      blockn:
        convert_loops(tblocknode(n).left);
      statementn:
        begin
          convert_loops(tstatementnode(n).left);
          convert_loops(tstatementnode(n).right);
        end;
      ifn:
        begin
          convert_loops(tifnode(n).right);
          convert_loops(tifnode(n).t1);
        end;
      whilerepeatn:
        convert_loops(twhilerepeatnode(n).right);
      casen:
        begin
          for i:=0 to tcasenode(n).blocks.count-1 do
            convert_loops(pcaseblock(tcasenode(n).blocks[i])^.statement);
          convert_loops(tcasenode(n).elseblock);
        end;
      tryfinallyn:
        convert_loops(ttryfinallynode(n).left);
      forn:
        begin
          convert_loops(tfornode(n).t2);
          hp:=tfornode(n).makewhileloop;
          typecheckpass(hp);
          n.free;
          n:=hp;
        end;
      else
        ;
    end;
  end;


{ Numbers the code between two places where the routine can be left and entered
  again: what is used in one such run only can stay a local variable. }
procedure titerator.scan(n:tnode);
  var
    i : longint;
  begin
    if not assigned(n) then
      exit;
    if not has_yield(n) then
      begin
        use(n);
        if n.nodetype=labeln then
          new_run;
        exit;
      end;
    if is_yield(n) then
      begin
        use(n);
        new_run;
        exit;
      end;
    case n.nodetype of
      blockn:
        scan(tblocknode(n).left);
      statementn:
        while assigned(n) do
          begin
            scan(tstatementnode(n).left);
            n:=tstatementnode(n).right;
          end;
      ifn:
        begin
          use(tifnode(n).left);
          scan(tifnode(n).right);
          new_run;
          scan(tifnode(n).t1);
          new_run;
        end;
      whilerepeatn:
        begin
          new_run;
          if lnf_testatbegin in twhilerepeatnode(n).loopflags then
            use(twhilerepeatnode(n).left);
          scan(twhilerepeatnode(n).right);
          scan(twhilerepeatnode(n).t1);
          if not(lnf_testatbegin in twhilerepeatnode(n).loopflags) then
            begin
              { until reads the variables of the body, and comes after any part of it with a Continue }
              new_run;
              forcehoist:=true;
              use(twhilerepeatnode(n).left);
              forcehoist:=false;
            end;
          new_run;
        end;
      casen:
        begin
          use(tcasenode(n).left);
          for i:=0 to tcasenode(n).blocks.count-1 do
            begin
              new_run;
              scan(pcaseblock(tcasenode(n).blocks[i])^.statement);
            end;
          new_run;
          scan(tcasenode(n).elseblock);
          new_run;
        end;
      tryfinallyn:
        begin
          if has_yield(ttryfinallynode(n).right) then
            messagepos(n.fileinfo,parser_e_yield_in_try);
          new_run;
          scan(ttryfinallynode(n).left);
          new_run;
          { this code goes to another routine }
          forcehoist:=true;
          use(ttryfinallynode(n).right);
          forcehoist:=false;
          new_run;
        end;
      else
        messagepos(n.fileinfo,parser_e_yield_in_try);
    end;
  end;


function titerator.leave_to(region:longint):tnode;
  begin
    result:=ccallnode.create(ccallparanode.create(int_const(region),nil),
      tprocsym(leave.procsym),clsdef.symtable,load(find_self(target)),[],nil);
  end;


{ The finally block runs when its try block is left, by an exception or when
  the iterator is released before its end: it becomes a part of the method
  that leaves the regions. }
procedure titerator.make_region(var n:tnode;region,loopregion:longint);
  var
    block : tblocknode;
    statements : tstatementnode;
    newregion : pregion;
    number : longint;
    body : tnode;
  begin
    new(newregion);
    newregion^.parent:=region;
    newregion^.code:=ttryfinallynode(n).right;
    ttryfinallynode(n).right:=nil;
    number:=regions.add(newregion)+1;
    body:=ttryfinallynode(n).left;
    ttryfinallynode(n).left:=nil;
    transform(body,number,loopregion);
    block:=internalstatements(statements);
    addstatement(statements,cassignmentnode.create(
      self_field(target,regionfield),int_const(number)));
    addstatement(statements,body);
    addstatement(statements,leave_to(region));
    n.free;
    n:=block;
    typecheckpass(n);
  end;


procedure titerator.make_yield(var n:tnode);
  var
    block : tblocknode;
    statements : tstatementnode;
    oldpos : tfileposinfo;
    lab : tlabelnode;
  begin
    oldpos:=current_filepos;
    current_filepos:=n.fileinfo;
    exclude(tblocknode(n).blocknodeflags,bnf_yield);
    lab:=clabelnode.create(cnothingnode.create,clabelsym.create('$yield'+tostr(labels.count+1)));
    lab.labsym.defined:=true;
    lab.labsym.used:=true;
    labels.add(lab.labsym);
    block:=internalstatements(statements);
    addstatement(statements,n);
    addstatement(statements,cassignmentnode.create(self_field(target,statefield),int_const(labels.count)));
    addstatement(statements,cassignmentnode.create(load(target.funcretsym),
      cordconstnode.create(1,pasbool1type,false)));
    addstatement(statements,cexitnode.create(nil));
    addstatement(statements,lab);
    addstatement(statements,cassignmentnode.create(self_field(target,statefield),int_const(state_done)));
    n:=block;
    typecheckpass(n);
    current_filepos:=oldpos;
  end;


{ Region is the innermost try..finally around n that became a region,
  loopregion the one around the innermost loop. }
procedure titerator.transform(var n:tnode;region,loopregion:longint);
  var
    i : longint;
    jump : tjumparg;
  begin
    if not assigned(n) then
      exit;
    if not has_yield(n) then
      begin
        if region<>loopregion then
          begin
            jump.iterator:=self;
            jump.region:=region;
            jump.loopregion:=loopregion;
            foreachnodestatic(pm_postprocess,n,@transform_jump,@jump);
          end;
        exit;
      end;
    if is_yield(n) then
      begin
        make_yield(n);
        exit;
      end;
    case n.nodetype of
      blockn:
        transform(tblocknode(n).left,region,loopregion);
      statementn:
        begin
          transform(tstatementnode(n).left,region,loopregion);
          transform(tstatementnode(n).right,region,loopregion);
        end;
      ifn:
        begin
          transform(tifnode(n).right,region,loopregion);
          transform(tifnode(n).t1,region,loopregion);
        end;
      whilerepeatn:
        transform(twhilerepeatnode(n).right,region,region);
      casen:
        begin
          for i:=0 to tcasenode(n).blocks.count-1 do
            transform(pcaseblock(tcasenode(n).blocks[i])^.statement,region,loopregion);
          transform(tcasenode(n).elseblock,region,loopregion);
        end;
      tryfinallyn:
        make_region(n,region,loopregion);
      else
        internalerror(2027010111);
    end;
  end;


function titerator.check:boolean;
  var
    i : longint;
    sym : tparavarsym;
    nested : tprocinfo;
  begin
    for i:=0 to pd.paras.count-1 do
      begin
        sym:=tparavarsym(pd.paras[i]);
        if vo_is_hidden_para in sym.varoptions then
          continue;
        if (sym.varspez in [vs_var,vs_out]) or
           (sym.vardef.typ=formaldef) or
           is_open_array(sym.vardef) or
           is_array_of_const(sym.vardef) or
           is_open_string(sym.vardef) then
          messagepos1(sym.fileinfo,parser_e_yield_parameter,sym.realname);
      end;
    nested:=pi.get_first_nestedproc;
    while assigned(nested) do
      begin
        if not(po_anonymous in nested.procdef.procoptions) and
           not nested.procdef.was_anonymous and
           (nested.procdef.proctypeoption<>potype_exceptfilter) then
          messagepos(nested.procdef.fileinfo,parser_e_yield_nested);
        nested:=tprocinfo(nested.next);
      end;
    foreachnodestatic(pm_postprocess,pi.code,@find_result,nil);
    result:=errorcount=0;
  end;


function titerator.add_field(const name:string;def:tdef):tfieldvarsym;
  var
    fieldname : string;
    i : longint;
  begin
    fieldname:=name;
    i:=1;
    while assigned(clsdef.symtable.find(upper(fieldname))) do
      begin
        inc(i);
        fieldname:=name+'$'+tostr(i);
      end;
    result:=cfieldvarsym.create(fieldname,vs_value,def,[]);
    clsdef.symtable.insertsym(result);
    tabstractrecordsymtable(clsdef.symtable).addfield(result,vis_public);
  end;


procedure titerator.add_fields;

  { the names of compiler variables start with a $ }
  function visible_name(sym:tsym):string;
    begin
      result:=sym.realname;
      if (result<>'') and (result[1]='$') then
        delete(result,1,1);
    end;

  var
    i : longint;
    variable : pvaruse;
    temp : ptempuse;
    local : tlocalvarsym;
    localname : string;
  begin
    for i:=0 to vars.count-1 do
      begin
        variable:=pvaruse(vars[i]);
        if variable^.sym=tsym(pi.yieldsym) then
          begin
            variable^.newsym:=currentfield;
            continue;
          end;
        if variable^.hoist then
          begin
            variable^.newsym:=add_field(visible_name(variable^.sym),variable^.sym.vardef);
            { the object can be enumerated again }
            if (variable^.sym.typ=paravarsym) and
               (variable^.sym.varspez=vs_value) and
               not(vo_is_self in variable^.sym.varoptions) and
               (variable^.sym.varstate in [vs_written,vs_readwritten]) then
              variable^.initial:=add_field('Initial'+visible_name(variable^.sym),variable^.sym.vardef);
          end
        else
          begin
            { the blocks of two variables of the same name are one scope here }
            localname:=variable^.sym.realname;
            if assigned(step.localst.find(upper(visible_name(variable^.sym)))) then
              localname:='$'+visible_name(variable^.sym)+tostr(i);
            local:=clocalvarsym.create(localname,vs_value,variable^.sym.vardef,
              variable^.sym.varoptions);
            local.fileinfo:=variable^.sym.fileinfo;
            step.localst.insertsym(local);
            local.varregable:=variable^.sym.varregable;
            local.addr_taken:=variable^.sym.addr_taken;
            local.varstate:=vs_readwritten;
            variable^.newsym:=local;
          end;
      end;
    for i:=0 to temps.count-1 do
      begin
        temp:=ptempuse(temps[i]);
        if not temp^.hoist then
          continue;
        if temp^.isreference then
          temp^.field:=add_field('Temp',cpointerdef.getreusable(temp^.info^.typedef))
        else
          temp^.field:=add_field('Temp',temp^.info^.typedef);
      end;
  end;


function titerator.new_method(const name:string;rettype:tdef;potype:tproctypeoption;isvirtual:boolean;out mpi:tcgprocinfo):tprocdef;
  var
    oldsymtablestack : tsymtablestack;
  begin
    oldsymtablestack:=symtablestack;
    symtablestack:=nil;
    mpi:=tcgprocinfo(cprocinfo.create(nil));
    result:=cprocdef.create(normal_function_level,false);
    result.struct:=clsdef;
    result.proctypeoption:=potype;
    result.returndef:=rettype;
    result.proccalloption:=pocall_default;
    include(result.procoptions,po_hascallingconvention);
    if isvirtual then
      include(result.procoptions,po_virtualmethod);
    if potype=potype_destructor then
      include(result.procoptions,po_overridingmethod);
    exclude(result.procoptions,po_delphi_nested_cc);
    result.procsym:=cprocsym.create(name);
    result.procsym.fileinfo:=pd.fileinfo;
    result.fileinfo:=pd.fileinfo;
    result.visibility:=vis_public;
    clsdef.symtable.insertsym(result.procsym);
    clsdef.symtable.insertdef(result);
    mpi.procdef:=result;
    mpi.entryswitches:=pi.entryswitches;
    mpi.exitswitches:=pi.exitswitches;
    symtablestack:=oldsymtablestack;
  end;


procedure finish_method(apd:tprocdef);
  var
    i : longint;
    sym : tsym;
    oldsymtablestack : tsymtablestack;
  begin
    oldsymtablestack:=symtablestack;
    symtablestack:=nil;
    handle_calling_convention(apd,hcc_default_actions_impl);
    proc_add_definition(apd);
    insert_funcret_local(apd);
    apd.calcparas;
    { the hidden vmt parameter of a destructor has a class reference type that
      is in no symtable, as there is no symtable stack }
    for i:=0 to apd.parast.symlist.count-1 do
      begin
        sym:=tsym(apd.parast.symlist[i]);
        if (sym.typ=paravarsym) and (vo_is_vmt in tparavarsym(sym).varoptions) and
           not assigned(tparavarsym(sym).vardef.owner) then
          current_module.localsymtable.insertdef(tparavarsym(sym).vardef);
      end;
    symtablestack:=oldsymtablestack;
  end;


function titerator.self_field(apd:tprocdef;f:tfieldvarsym):tnode;
  begin
    result:=csubscriptnode.create(f,load(find_self(apd)));
  end;


procedure titerator.begin_code(api:tcgprocinfo);
  begin
    target:=api.procdef;
    current_procinfo:=api;
    symtablestack.push(target.parast);
    symtablestack.push(target.localst);
  end;


{ the method is compiled at the end of the module }
procedure titerator.end_code(api:tcgprocinfo;body:tnode);
  begin
    typecheckpass(body);
    foreachnodestatic(pm_preprocess,body,@outline_finalizer,nil);
    finish_loop_unrolling(body);
    symtablestack.pop(target.localst);
    symtablestack.pop(target.parast);
    target.forwarddef:=true;
    api.code:=body;
    if not assigned(current_module.async_thunks) then
      current_module.async_thunks:=tfpobjectlist.create(true);
    current_module.async_thunks.add(api);
    current_procinfo:=pi;
  end;


procedure titerator.convert_tree(var n:tnode);
  begin
    foreachnodestatic(pm_postprocess,n,@convert_node,self);
  end;


procedure titerator.convert(api:tcgprocinfo;var n:tnode);
  begin
    target:=api.procdef;
    convert_tree(n);
  end;


{ The function that runs to the next yield:

    Result := False;
    case State of
      0: State := -1;
      1: goto yield1;
      ...
    else
      Exit;
    end;
    body }
function titerator.generate_body:tnode;
  var
    statements,
    start : tstatementnode;
    startblock : tblocknode;
    selection : tcasenode;
    i : longint;
  begin
    transform(pi.code,0,0);
    result:=internalstatements(statements);
    addstatement(statements,cassignmentnode.create(load(target.funcretsym),
      cordconstnode.create(0,pasbool1type,false)));
    selection:=ccasenode.create(self_field(target,statefield));
    startblock:=internalstatements(start);
    addstatement(start,cassignmentnode.create(self_field(target,statefield),int_const(state_done)));
    selection.addlabel(0,state_start,state_start);
    selection.addblock(0,startblock);
    for i:=1 to labels.count do
      begin
        selection.addlabel(i,i,i);
        selection.addblock(i,cgotonode.create(tlabelsym(labels[i-1])));
      end;
    selection.addelseblock(cexitnode.create(nil));
    addstatement(statements,selection);
    if pd.has_capturer then
      initialize_capturer(pi,statements);
    addstatement(statements,pi.code);
    pi.code:=nil;
  end;


{ Runs the finally blocks of the regions inside ATo, from the inside out:

    if Region > ATo then
      case Region of
        2:
          begin
            Region := 1;
            try
              finally block
            finally
              Leave(ATo);
            end;
          end;
        ...
      end; }
procedure titerator.generate_leave;
  var
    cases : tcasenode;
    block : tblocknode;
    statements : tstatementnode;
    region : pregion;
    i : longint;
    ato : tsym;
    body : tnode;
  begin
    begin_code(leavepi);
    ato:=tsym(leave.parast.find('ATO'));
    cases:=ccasenode.create(self_field(leave,regionfield));
    for i:=1 to regions.count do
      begin
        region:=pregion(regions[i-1]);
        convert(leavepi,region^.code);
        block:=internalstatements(statements);
        addstatement(statements,cassignmentnode.create(
          self_field(leave,regionfield),int_const(region^.parent)));
        if region^.parent=0 then
          addstatement(statements,region^.code)
        else
          addstatement(statements,ctryfinallynode.create(region^.code,
            ccallnode.create(ccallparanode.create(load(ato),nil),
              tprocsym(leave.procsym),clsdef.symtable,load(find_self(leave)),[],nil)));
        cases.addlabel(i-1,i,i);
        cases.addblock(i-1,block);
      end;
    body:=internalstatements(statements);
    addstatement(statements,cifnode.create(
      caddnode.create(gtn,self_field(leave,regionfield),load(ato)),cases,nil));
    end_code(leavepi,body);
  end;


procedure titerator.generate_methods;

  { sets the parameters of dest to their values at the call }
  procedure copy_parameters(var statements:tstatementnode;dest:tsym;all:boolean);
    var
      i : longint;
      variable : pvaruse;
      source : tfieldvarsym;
    begin
      for i:=0 to vars.count-1 do
        begin
          variable:=pvaruse(vars[i]);
          if variable^.sym.typ<>paravarsym then
            continue;
          source:=variable^.initial;
          if assigned(source) and all then
            addstatement(statements,cassignmentnode.create(
              csubscriptnode.create(source,load(dest)),self_field(target,source)));
          if not assigned(source) then
            if all then
              source:=tfieldvarsym(variable^.newsym)
            else
              continue;
          addstatement(statements,cassignmentnode.create(
            csubscriptnode.create(tfieldvarsym(variable^.newsym),load(dest)),self_field(target,source)));
        end;
    end;

  { the variables are empty again, as in an iterator that was just made }
  procedure clear_locals(var statements:tstatementnode);
    var
      i : longint;
      variable : pvaruse;
      def : tdef;
    begin
      for i:=0 to vars.count-1 do
        begin
          variable:=pvaruse(vars[i]);
          if (variable^.sym.typ<>localvarsym) or
             not assigned(variable^.newsym) or
             (variable^.newsym.typ<>fieldvarsym) then
            continue;
          def:=tfieldvarsym(variable^.newsym).vardef;
          if is_managed_type(def) then
            addstatement(statements,cnodeutils.finalize_data_node(
              self_field(target,tfieldvarsym(variable^.newsym))));
          addstatement(statements,ccallnode.createintern('fpc_zeromem',
            ccallparanode.create(genintconstnode(tstoreddef(def).size),
            ccallparanode.create(caddrnode.create_internal(
              self_field(target,tfieldvarsym(variable^.newsym))),nil))));
        end;
    end;

  var
    mpi : tcgprocinfo;
    mpd : tprocdef;
    body : tnode;
    statements,
    first,
    second,
    handler : tstatementnode;
    block,
    block2,
    handlerblock : tblocknode;
    iter : tlocalvarsym;
  begin
    { GetCurrent }
    mpd:=new_method('GetCurrent',element,potype_function,true,mpi);
    finish_method(mpd);
    begin_code(mpi);
    body:=internalstatements(statements);
    addstatement(statements,cassignmentnode.create(load(mpd.funcretsym),self_field(mpd,currentfield)));
    end_code(mpi,body);

    { Reset }
    mpd:=new_method('Reset',voidtype,potype_procedure,true,mpi);
    finish_method(mpd);
    begin_code(mpi);
    body:=internalstatements(statements);
    if regions.count>0 then
      addstatement(statements,leave_to(0));
    copy_parameters(statements,find_self(mpd),false);
    clear_locals(statements);
    addstatement(statements,cassignmentnode.create(self_field(mpd,statefield),int_const(state_start)));
    end_code(mpi,body);

    if regions.count>0 then
      begin
        { MoveNext: an exception and the end leave all regions }
        mpd:=new_method('MoveNext',pasbool1type,potype_function,true,mpi);
        finish_method(mpd);
        begin_code(mpi);
        body:=internalstatements(statements);
        block:=internalstatements(first);
        addstatement(first,cassignmentnode.create(load(mpd.funcretsym),
          ccallnode.create(nil,tprocsym(step.procsym),clsdef.symtable,load(find_self(mpd)),[],nil)));
        handlerblock:=internalstatements(handler);
        addstatement(handler,leave_to(0));
        addstatement(handler,craisenode.create(nil,nil,nil));
        addstatement(statements,ctryexceptnode.create(block,nil,handlerblock));
        addstatement(statements,cifnode.create(
          cnotnode.create(load(mpd.funcretsym)),leave_to(0),nil));
        end_code(mpi,body);

        { the iterator is released before its end }
        mpd:=new_method('Destroy',voidtype,potype_destructor,true,mpi);
        finish_method(mpd);
        begin_code(mpi);
        body:=internalstatements(statements);
        addstatement(statements,leave_to(0));
        end_code(mpi,body);
      end;

    if enumerable then
      begin
        { GetEnumerator: the object itself the first time, then a new one }
        mpd:=new_method('GetEnumerator',enumerator,potype_function,true,mpi);
        finish_method(mpd);
        iter:=clocalvarsym.create('Iterator',vs_value,clsdef,[]);
        mpd.localst.insertsym(iter);
        begin_code(mpi);
        body:=internalstatements(statements);
        block:=internalstatements(first);
        addstatement(first,cassignmentnode.create(load(iter),load(find_self(mpd))));
        block2:=internalstatements(second);
        addstatement(second,cassignmentnode.create(load(iter),
          ccallnode.create(nil,tprocsym(class_tobject.symtable.find('CREATE')),clsdef.symtable,
            cloadvmtaddrnode.create(ctypenode.create(clsdef)),[],nil)));
        copy_parameters(second,iter,true);
        addstatement(statements,cifnode.create(
          caddnode.create(equaln,
            ccallnode.createintern('INTERLOCKEDCOMPAREEXCHANGE',
              ccallparanode.create(int_const(state_enumerable),
                ccallparanode.create(int_const(state_start),
                  ccallparanode.create(self_field(mpd,statefield),nil)))),
            int_const(state_enumerable)),
          block,block2));
        addstatement(statements,cassignmentnode.create(load(mpd.funcretsym),load(iter)));
        end_code(mpi,body);
      end;
  end;


{ the function itself only creates the object and stores its parameters }
function titerator.generate_factory:tnode;
  var
    statements : tstatementnode;
    iter : tlocalvarsym;
    i : longint;
    variable : pvaruse;

  procedure set_field(f:tfieldvarsym;value:tnode);
    begin
      addstatement(statements,cassignmentnode.create(
        csubscriptnode.create(f,load(iter)),value));
    end;

  begin
    target:=pd;
    iter:=clocalvarsym.create('$iterator',vs_value,clsdef,[vo_is_internal]);
    pd.localst.insertsym(iter);
    addsymref(iter);
    result:=internalstatements(statements);
    addstatement(statements,cassignmentnode.create(load(iter),
      ccallnode.create(nil,tprocsym(class_tobject.symtable.find('CREATE')),clsdef.symtable,
        cloadvmtaddrnode.create(ctypenode.create(clsdef)),[],nil)));
    for i:=0 to vars.count-1 do
      begin
        variable:=pvaruse(vars[i]);
        if variable^.sym.typ<>paravarsym then
          continue;
        set_field(tfieldvarsym(variable^.newsym),load(variable^.sym));
        if assigned(variable^.initial) then
          set_field(variable^.initial,load(variable^.sym));
      end;
    if enumerable then
      set_field(statefield,int_const(state_enumerable));
    addstatement(statements,cassignmentnode.create(load(pd.funcretsym),load(iter)));
  end;


var
  iterator_count : longint = 0;


procedure titerator.lower;
  var
    oldsymtablestack : tsymtablestack;
    oldstructdef : tabstractrecorddef;
    oldpos : tfileposinfo;
    clssym : ttypesym;
    clsname : string;
    para : tparavarsym;
    body : tnode;
    i : longint;
    needregions : boolean;
    oldexcept : longint;
  begin
    if not check then
      exit;
    oldpos:=current_filepos;
    current_filepos:=pi.entrypos;
    { the variables that closures in the body share are fields of their objects
      before the rest becomes fields of this one }
    pi.convert_captured_syms;

    convert_loops(pi.code);
    run:=1;
    scan(pi.code);
    { a parameter or Self that only a closure uses }
    if pd.has_capturer then
      for i:=0 to pd.paras.count-1 do
        if tparavarsym(pd.paras[i]).is_captured then
          find_var(tsym(pd.paras[i]));
    if pd.has_capturer then
      begin
        find_var(get_or_create_capturer(pd));
        find_var(get_capturer_alive(pd));
      end;
    if errorcount<>0 then
      exit;
    needregions:=foreachnodestatic(pm_postprocess,pi.code,@find_region,nil);

    inc(iterator_count);
    clsname:='$'+pd.procsym.realname+'$iterator'+tostr(iterator_count);
    oldexcept:=current_exceptblock;
    current_exceptblock:=0;
    oldstructdef:=current_structdef;
    oldsymtablestack:=symtablestack;
    symtablestack:=nil;
    clsdef:=cobjectdef.create(odt_class,clsname,
      tobjectdef(search_system_type('TINTERFACEDOBJECT').typedef),false);
    current_module.localsymtable.insertdef(clsdef);
    clssym:=ctypesym.create(clsname,clsdef);
    include(clssym.symoptions,sp_internal);
    clssym.fileinfo:=pd.fileinfo;
    current_module.localsymtable.insertsym(clssym);
    clsdef.register_implemented_interface(enumerator,true);
    if enumerable then
      clsdef.register_implemented_interface(tobjectdef(pd.returndef),true);

    { the fields every step uses come first }
    statefield:=add_field('State',s32inttype);
    regionfield:=nil;
    if needregions then
      regionfield:=add_field('Region',s32inttype);
    currentfield:=add_field('Value',element);

    if needregions then
      begin
        step:=new_method('Step',pasbool1type,potype_function,false,steppi);
        leave:=new_method('Leave',voidtype,potype_procedure,false,leavepi);
        para:=cparavarsym.create('ATo',10,vs_value,s32inttype,[]);
        leave.parast.insertsym(para);
        finish_method(leave);
      end
    else
      step:=new_method('MoveNext',pasbool1type,potype_function,true,steppi);
    finish_method(step);
    add_fields;
    symtablestack:=oldsymtablestack;
    current_structdef:=clsdef;

    begin_code(steppi);
    body:=generate_body;
    convert(steppi,body);
    end_code(steppi,body);
    if regions.count>0 then
      generate_leave;
    generate_methods;
    tabstractrecordsymtable(clsdef.symtable).addalignmentpadding;
    build_vmt(clsdef);

    current_structdef:=oldstructdef;
    current_procinfo:=pi;
    { the object of the closures is created by the first step }
    pd.has_capturer:=false;
    exclude(pd.procoptions,po_inline);
    pi.code:=generate_factory;
    typecheckpass(pi.code);
    current_exceptblock:=oldexcept;
    current_filepos:=oldpos;
  end;


procedure finish_iterator(pi:tprocinfo);
  var
    iterator : titerator;
    yielding : boolean;
  begin
    pi.returns_enumerable:=false;
    if not assigned(tcgprocinfo(pi).code) then
      exit;
    yielding:=assigned(pi.yieldsym);
    if (df_generic in pi.procdef.defoptions) or (errorcount<>0) then
      exit;
    if not yielding then
      begin
        foreachnodestatic(pm_preprocess,tcgprocinfo(pi).code,@outline_finalizer,nil);
        exit;
      end;
    iterator:=titerator.create(tcgprocinfo(pi));
    iterator.lower;
    iterator.free;
  end;

end.
