{
    `T?`: a value of T, or nil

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
{ The type is a record of the fields HasValue and Value that the compiler
  makes for each T; Value is the default of T while HasValue is False. }
unit nnullable;

{$i fpcdefs.inc}

interface

    uses
      node,symtype,symdef;

    { the nullable type of elemdef, one per module. It reports a type that
      cannot have one and returns the error type }
    function get_nullable_def(elemdef:tdef):tdef;

    { def? exists: def is a value type and not nullable itself }
    function can_be_nullable(def:tdef):boolean;

    { the fields of n, a nullable value }
    function nullable_has_value(n:tnode):tnode;
    function nullable_raw_value(n:tnode):tnode;
    { n.Value: a run-time error if there is none. Takes n }
    function nullable_checked_value(n:tnode):tnode;
    { nil of the nullable type def }
    function nullable_nil(def:tdef):tnode;

    { n as def, where one of them is nullable, or nil if the general rules
      apply. Takes n if it returns a node }
    function convert_nullable(n:tnode;def:tdef;explicit:boolean):tnode;

    { the operation op on l and r, one of which is nullable, or nil if the
      general rules apply. Takes both if it returns a node }
    function nullable_binary(op:tnodetype;l,r:tnode):tnode;
    { the same for -n and not n }
    function nullable_unary(op:tnodetype;n:tnode):tnode;
    { l in r, where l is nullable: False for nil. Takes both }
    function nullable_in(l,r:tnode):tnode;

    { n ?? instead, where n is nullable }
    function nullable_coalesce(n,instead:tnode):tnode;

implementation

    uses
      cutils,globtype,globals,constexp,verbose,compinnr,fmodule,
      symconst,symbase,symsym,symtable,defutil,defcmp,
      systems,pass_1,
      nbas,nld,nmem,ncon,ncnv,ncal,nflw,nadd,nmat,ninl,nset,nutils;

    const
      { the run-time error of reading the Value of nil }
      no_value_error=237;


    function can_be_nullable(def:tdef):boolean;
      begin
        result:=(def.typ in [orddef,floatdef,enumdef,setdef,stringdef,recorddef,arraydef,undefineddef]) and
          not is_void(def) and not is_special_array(def) and not is_nullable(def);
      end;


    procedure add_field(rec:trecorddef;const name:string;def:tdef);
      var
        sym : tfieldvarsym;
      begin
        sym:=cfieldvarsym.create(name,vs_value,def,[]);
        trecordsymtable(rec.symtable).insertsym(sym);
        trecordsymtable(rec.symtable).addfield(sym,vis_public);
      end;


    function get_nullable_def(elemdef:tdef):tdef;
      var
        name : string;
        sym : tsym;
        owner : tsymtable;
        module : tmodule;
        rec : trecorddef;
      begin
        if elemdef.typ=errordef then
          exit(elemdef);
        if is_nullable(elemdef) then
          begin
            Comment(V_Error,'The type is nullable already: '+elemdef.typename);
            exit(elemdef);
          end;
        if not can_be_nullable(elemdef) then
          begin
            if elemdef.typ in [pointerdef,classrefdef,procvardef,objectdef,arraydef] then
              Comment(V_Error,'The type has nil already, `?` is for value types: '+elemdef.typename)
            else
              Comment(V_Error,'The type cannot be nullable: '+elemdef.typename);
            exit(generrordef);
          end;
        module:=current_module;
        if assigned(elemdef.owner) then
          begin
            module:=find_module_from_symtable(elemdef.owner);
            if not assigned(module) then
              module:=current_module;
          end;
        { as a symbol whose name starts with a $: it is found without it }
        name:=copy(nullable_name_prefix,2,255)+module.modulename^+'$'+upper(elemdef.unique_id_str);
        sym:=nil;
        owner:=nil;
        { a type of a routine, and the T of a generic one, is freed with it }
        if assigned(elemdef.owner) and
           (elemdef.owner.symtabletype in [localsymtable,parasymtable,blocksymtable]) then
          begin
            owner:=elemdef.owner;
            sym:=tsym(owner.find(name));
          end
        else
          begin
            if assigned(current_module.globalsymtable) then
              sym:=tsym(current_module.globalsymtable.find(name));
            if not assigned(sym) and assigned(current_module.localsymtable) then
              sym:=tsym(current_module.localsymtable.find(name));
          end;
        if assigned(sym) then
          exit(ttypesym(sym).typedef);
        if not assigned(owner) then
          if current_module.in_interface then
            owner:=current_module.globalsymtable
          else
            owner:=current_module.localsymtable;
        { the same layout everywhere, in a packed record as well }
        rec:=crecorddef.create_internal('$'+name,
          0,targetinfos[target_info.system]^.alignment.recordalignmin,owner);
        exclude(rec.defstates,ds_init_table_written);
        exclude(rec.defstates,ds_rtti_table_written);
        if assigned(elemdef.typesym) then
          ttypesym(rec.typesym).fprettyname:=elemdef.typesym.prettyname+'?'
        else
          ttypesym(rec.typesym).fprettyname:=elemdef.typename+'?';
        add_field(rec,'HasValue',pasbool8type);
        add_field(rec,'Value',elemdef);
        result:=rec;
      end;


    function nullable_has_value(n:tnode):tnode;
      begin
        if not assigned(n.resultdef) then
          typecheckpass(n);
        result:=csubscriptnode.create(nullable_field(n.resultdef,0),n);
      end;


    function nullable_raw_value(n:tnode):tnode;
      begin
        if not assigned(n.resultdef) then
          typecheckpass(n);
        result:=csubscriptnode.create(nullable_field(n.resultdef,1),n);
      end;


    function nullable_nil(def:tdef):tnode;
      begin
        result:=geninlinenode(in_default_x,false,ctypenode.create(def));
      end;


    procedure make_block(var block:tblocknode;var stat:tstatementnode);
      begin
        if not assigned(block) then
          block:=internalstatements(stat);
      end;


    { n in a temp if it cannot be evaluated twice, nil if it can. Not
      maybereplacewithtemp: that one may fill the temp only where it is first
      read, and the first read is often in a condition here }
    function hold(var n:tnode;var block:tblocknode;var stat:tstatementnode):ttempcreatenode;
      begin
        result:=nil;
        if (node_complexity(n)<=4) and
           not might_have_sideeffects(n,[mhs_exceptions,mhs_memory_reads]) then
          exit;
        make_block(block,stat);
        result:=ctempcreatenode.create(n.resultdef,n.resultdef.size,tt_persistent,true);
        addstatement(stat,result);
        addstatement(stat,cassignmentnode.create(ctemprefnode.create(result),n));
        n:=ctemprefnode.create(result);
        typecheckpass(n);
      end;


    { the value of temp at the end of block, which frees the operands held }
    function block_result(block:tblocknode;var stat:tstatementnode;temp:ttempcreatenode;const held:array of ttempcreatenode):tnode;
      var
        i : longint;
      begin
        for i:=low(held) to high(held) do
          if assigned(held[i]) then
            addstatement(stat,ctempdeletenode.create(held[i]));
        addstatement(stat,ctempdeletenode.create_normal_temp(temp));
        addstatement(stat,ctemprefnode.create(temp));
        exclude(block.blocknodeflags,bnf_strippable);
        result:=block;
        typecheckpass(result);
      end;


    { temp:=value, a value of the element type }
    procedure store_value(var stat:tstatementnode;temp:ttempcreatenode;value:tnode);
      begin
        addstatement(stat,cassignmentnode.create(
          nullable_raw_value(ctemprefnode.create(temp)),value));
        addstatement(stat,cassignmentnode.create(
          nullable_has_value(ctemprefnode.create(temp)),
          cordconstnode.create(1,pasbool8type,false)));
      end;


    function make_temp(var stat:tstatementnode;def:tdef):ttempcreatenode;
      begin
        result:=ctempcreatenode.create(def,def.size,tt_persistent,true);
        addstatement(stat,result);
      end;


    function nullable_checked_value(n:tnode):tnode;
      var
        block : tblocknode;
        stat : tstatementnode;
        temp,held : ttempcreatenode;
      begin
        typecheckpass(n);
        if is_typeparam(nullable_value_def(n.resultdef)) then
          exit(nullable_raw_value(n));
        block:=internalstatements(stat);
        held:=hold(n,block,stat);
        addstatement(stat,cifnode.create(
          cnotnode.create(nullable_has_value(n.getcopy)),
          ccallnode.createintern('fpc_handleerror',
            ccallparanode.create(genintconstnode(no_value_error),nil)),nil));
        temp:=make_temp(stat,nullable_value_def(n.resultdef));
        addstatement(stat,cassignmentnode.create(ctemprefnode.create(temp),
          nullable_raw_value(n)));
        result:=block_result(block,stat,temp,[held]);
      end;


    { the chain `A?.B` in n sets the variable of flag to False where it is cut
      short. False is returned for a tree of another form }
    function mark_cut_chain(n:tnode;flag:ttempcreatenode):boolean;
      var
        stat : tstatementnode;
        test : tifnode;
        block : tblocknode;
        inner : tstatementnode;
        rest : tnode;
      begin
        result:=false;
        test:=nil;
        stat:=tstatementnode(tblocknode(n).left);
        while assigned(stat) and not assigned(test) do
          begin
            if stat.left.nodetype=ifn then
              test:=tifnode(stat.left);
            stat:=tstatementnode(stat.right);
          end;
        if not assigned(test) or not assigned(test.t1) then
          exit;
        rest:=test.right;
        if (rest.nodetype=assignn) and
           (tassignmentnode(rest).right.nodetype=blockn) and
           (bnf_null_conditional in tblocknode(tassignmentnode(rest).right).blocknodeflags) then
          mark_cut_chain(tassignmentnode(rest).right,flag);
        block:=internalstatements(inner);
        addstatement(inner,cassignmentnode.create(ctemprefnode.create(flag),
          cordconstnode.create(0,pasbool8type,false)));
        addstatement(inner,test.t1);
        test.t1:=block;
        typecheckpass(test.t1);
        result:=true;
      end;


    { the type tag at the start of a variant }
    function variant_type(n:tnode):tnode;
      begin
        result:=cderefnode.create(ctypeconvnode.create_internal(
          caddrnode.create_internal(n),cpointerdef.getreusable(u16inttype)));
      end;


    function convert_nullable(n:tnode;def:tdef;explicit:boolean):tnode;

      function converted(value:tnode;todef:tdef):tnode;
        begin
          if explicit then
            result:=ctypeconvnode.create_explicit(value,todef)
          else
            result:=ctypeconvnode.create(value,todef);
        end;

      var
        block : tblocknode;
        stat,inner : tstatementnode;
        temp,flag,held : ttempcreatenode;
        filled : tblocknode;
        value : tdef;
      begin
        result:=nil;
        if n.resultdef.typ in [undefineddef,errordef] then
          exit;
        if not is_nullable(def) then
          begin
            value:=nullable_value_def(n.resultdef);
            if is_typeparam(value) then
              exit;
            if def.typ=variantdef then
              begin
                { Null stands for nil }
                block:=internalstatements(stat);
                held:=hold(n,block,stat);
                temp:=make_temp(stat,def);
                filled:=internalstatements(inner);
                addstatement(inner,cassignmentnode.create(ctemprefnode.create(temp),nullable_nil(def)));
                addstatement(inner,cassignmentnode.create(
                  variant_type(ctemprefnode.create(temp)),
                  cordconstnode.create(1,u16inttype,false)));
                addstatement(stat,cifnode.create(nullable_has_value(n.getcopy),
                  cassignmentnode.create(ctemprefnode.create(temp),
                    ctypeconvnode.create(nullable_raw_value(n.getcopy),def)),
                  filled));
                n.free;
                exit(block_result(block,stat,temp,[held]));
              end;
            if explicit and (def.typ<>formaldef) and
               (compare_defs_ext_simple(value,def,true)<>te_incompatible) then
              begin
                result:=ctypeconvnode.create_explicit(nullable_checked_value(n),def);
                typecheckpass(result);
              end;
            exit;
          end;

        value:=nullable_value_def(def);
        if n.nodetype=niln then
          begin
            n.free;
            result:=nullable_nil(def);
            typecheckpass(result);
            exit;
          end;
        if is_nullable(n.resultdef) then
          begin
            if equal_defs(nullable_value_def(n.resultdef),value) then
              exit;
            block:=internalstatements(stat);
            held:=hold(n,block,stat);
            temp:=make_temp(stat,def);
            filled:=internalstatements(inner);
            store_value(inner,temp,converted(nullable_raw_value(n.getcopy),value));
            addstatement(stat,cifnode.create(nullable_has_value(n.getcopy),filled,
              cassignmentnode.create(ctemprefnode.create(temp),nullable_nil(def))));
            n.free;
            exit(block_result(block,stat,temp,[held]));
          end;
        if (n.resultdef.typ=variantdef) then
          begin
            block:=internalstatements(stat);
            held:=hold(n,block,stat);
            temp:=make_temp(stat,def);
            filled:=internalstatements(inner);
            store_value(inner,temp,converted(n.getcopy,value));
            { Unassigned and Null are 0 and 1 }
            addstatement(stat,cifnode.create(
              caddnode.create(gtn,variant_type(n.getcopy),cordconstnode.create(1,u16inttype,false)),
              filled,
              cassignmentnode.create(ctemprefnode.create(temp),nullable_nil(def))));
            n.free;
            exit(block_result(block,stat,temp,[held]));
          end;

        block:=internalstatements(stat);
        temp:=make_temp(stat,def);
        if (n.nodetype=blockn) and
           (bnf_null_conditional in tblocknode(n).blocknodeflags) then
          begin
            { Order?.Total is nil if there is no order }
            flag:=make_temp(stat,pasbool8type);
            addstatement(stat,cassignmentnode.create(ctemprefnode.create(flag),
              cordconstnode.create(1,pasbool8type,false)));
            mark_cut_chain(n,flag);
            addstatement(stat,cassignmentnode.create(
              nullable_raw_value(ctemprefnode.create(temp)),converted(n,value)));
            addstatement(stat,cassignmentnode.create(
              nullable_has_value(ctemprefnode.create(temp)),ctemprefnode.create(flag)));
            addstatement(stat,ctempdeletenode.create(flag));
          end
        else
          store_value(stat,temp,converted(n,value));
        result:=block_result(block,stat,temp,[]);
      end;


    function create_binary(op:tnodetype;l,r:tnode):tnode;
      begin
        case op of
          divn,modn:
            result:=cmoddivnode.create(op,l,r);
          shln,shrn:
            result:=cshlshrnode.create(op,l,r);
          else
            result:=caddnode.create(op,l,r);
        end;
      end;


    function nullable_binary(op:tnodetype;l,r:tnode):tnode;

      { n.HasValue, or True for a value that cannot be nil }
      function has(n:tnode):tnode;
        begin
          if is_nullable(n.resultdef) then
            result:=nullable_has_value(n.getcopy)
          else
            result:=cordconstnode.create(1,pasbool8type,false);
        end;

      function value(n:tnode):tnode;
        begin
          if is_nullable(n.resultdef) then
            result:=nullable_raw_value(n.getcopy)
          else
            result:=n.getcopy;
        end;

      function both:tnode;
        begin
          if not is_nullable(l.resultdef) then
            result:=has(r)
          else if not is_nullable(r.resultdef) then
            result:=has(l)
          else
            result:=caddnode.create(andn,has(l),has(r));
        end;

      function value_def(n:tnode):tdef;
        begin
          result:=n.resultdef;
          if is_nullable(result) then
            result:=nullable_value_def(result);
        end;

      { a known answer of AND and OR although the other side is nil }
      function decides(n:tnode):tnode;
        begin
          result:=value(n);
          if op=andn then
            result:=cnotnode.create(result);
          if is_nullable(n.resultdef) then
            result:=caddnode.create(andn,has(n),result);
        end;

      var
        block,filled : tblocknode;
        stat,inner : tstatementnode;
        temp,lheld,rheld : ttempcreatenode;
        operation,known,instead : tnode;
        def : tdef;
        comparison : boolean;
      begin
        result:=nil;
        if not(op in [equaln,unequaln,ltn,lten,gtn,gten,addn,subn,muln,slashn,
             divn,modn,shln,shrn,andn,orn,xorn]) then
          exit;
        comparison:=op in [equaln,unequaln,ltn,lten,gtn,gten];
        { A=nil }
        if (l.nodetype=niln) or (r.nodetype=niln) then
          begin
            if not(op in [equaln,unequaln]) then
              exit;
            if l.nodetype=niln then
              begin
                l.free;
                l:=r;
              end
            else
              r.free;
            result:=nullable_has_value(l);
            if op=equaln then
              result:=cnotnode.create(result);
            result:=ctypeconvnode.create_internal(result,pasbool1type);
            typecheckpass(result);
            exit;
          end;
        { in the declaration of a generic }
        if is_typeparam(value_def(l)) or is_typeparam(value_def(r)) then
          begin
            l.free;
            r.free;
            if comparison then
              result:=cordconstnode.create(0,pasbool1type,false)
            else
              begin
                result:=cnothingnode.create;
                typecheckpass(result);
                result.resultdef:=cundefinedtype;
                exit;
              end;
            typecheckpass(result);
            exit;
          end;
        { [A,B] beside a set }
        if (l.nodetype=arrayconstructorn) and (value_def(r).typ=setdef) then
          inserttypeconv(l,value_def(r));
        if (r.nodetype=arrayconstructorn) and (value_def(l).typ=setdef) then
          inserttypeconv(r,value_def(l));
        { an operator of the other type }
        if (value_def(l).typ=variantdef) or (value_def(r).typ=variantdef) or
           (l.resultdef.typ=errordef) or (r.resultdef.typ=errordef) then
          exit;
        block:=nil;
        stat:=nil;
        lheld:=hold(l,block,stat);
        rheld:=hold(r,block,stat);
        make_block(block,stat);
        operation:=create_binary(op,value(l),value(r));
        typecheckpass(operation);
        if operation.nodetype=errorn then
          begin
            block.free;
            l.free;
            r.free;
            exit(operation);
          end;
        if comparison then
          begin
            temp:=make_temp(stat,pasbool1type);
            case op of
              equaln,unequaln:
                begin
                  { both nil are equal }
                  if is_nullable(l.resultdef) and is_nullable(r.resultdef) then
                    addstatement(stat,cifnode.create(both,
                      cassignmentnode.create(ctemprefnode.create(temp),operation),
                      cassignmentnode.create(ctemprefnode.create(temp),
                        caddnode.create(op,has(l),has(r)))))
                  else
                    addstatement(stat,cifnode.create(both,
                      cassignmentnode.create(ctemprefnode.create(temp),operation),
                      cassignmentnode.create(ctemprefnode.create(temp),
                        cordconstnode.create(ord(op=unequaln),pasbool1type,false))));
                end;
              else
                addstatement(stat,cifnode.create(both,
                  cassignmentnode.create(ctemprefnode.create(temp),operation),
                  cassignmentnode.create(ctemprefnode.create(temp),
                    cordconstnode.create(0,pasbool1type,false))));
            end;
          end
        else
          begin
            def:=get_nullable_def(operation.resultdef);
            if def.typ=errordef then
              begin
                operation.free;
                block.free;
                l.free;
                r.free;
                exit(cerrornode.create);
              end;
            temp:=make_temp(stat,def);
            filled:=internalstatements(inner);
            store_value(inner,temp,operation);
            if (op in [andn,orn]) and is_boolean(operation.resultdef) then
              begin
                { False and nil is False, True or nil is True }
                known:=caddnode.create(orn,decides(l),decides(r));
                typecheckpass(known);
                instead:=cassignmentnode.create(ctemprefnode.create(temp),
                  ctypeconvnode.create(cordconstnode.create(ord(op=orn),pasbool1type,false),def));
                if known.nodetype<>ordconstn then
                  instead:=cifnode.create(known,instead,
                    cassignmentnode.create(ctemprefnode.create(temp),nullable_nil(def)))
                else
                  begin
                    { the constant alone is the answer or says nothing }
                    if tordconstnode(known).value=0 then
                      begin
                        instead.free;
                        instead:=cassignmentnode.create(ctemprefnode.create(temp),nullable_nil(def));
                      end;
                    known.free;
                  end;
                addstatement(stat,cifnode.create(both,filled,instead));
              end
            else
              addstatement(stat,cifnode.create(both,filled,
                cassignmentnode.create(ctemprefnode.create(temp),nullable_nil(def))));
          end;
        l.free;
        r.free;
        result:=block_result(block,stat,temp,[rheld,lheld]);
      end;


    function nullable_in(l,r:tnode):tnode;
      var
        block : tblocknode;
        stat : tstatementnode;
        temp,held : ttempcreatenode;
      begin
        if is_typeparam(nullable_value_def(l.resultdef)) then
          begin
            l.free;
            r.free;
            result:=cordconstnode.create(0,pasbool1type,false);
            typecheckpass(result);
            exit;
          end;
        block:=nil;
        stat:=nil;
        held:=hold(l,block,stat);
        make_block(block,stat);
        temp:=make_temp(stat,pasbool1type);
        addstatement(stat,cassignmentnode.create(ctemprefnode.create(temp),
          cordconstnode.create(0,pasbool1type,false)));
        addstatement(stat,cifnode.create(nullable_has_value(l.getcopy),
          cassignmentnode.create(ctemprefnode.create(temp),
            cinnode.create(nullable_raw_value(l),r)),nil));
        result:=block_result(block,stat,temp,[held]);
      end;


    function nullable_unary(op:tnodetype;n:tnode):tnode;
      var
        block,filled : tblocknode;
        stat,inner : tstatementnode;
        temp,held : ttempcreatenode;
        operation : tnode;
        def : tdef;
      begin
        if is_typeparam(nullable_value_def(n.resultdef)) then
          exit(n);
        block:=internalstatements(stat);
        held:=hold(n,block,stat);
        operation:=nullable_raw_value(n.getcopy);
        if op=notn then
          operation:=cnotnode.create(operation)
        else
          operation:=cunaryminusnode.create(operation);
        typecheckpass(operation);
        if operation.nodetype=errorn then
          begin
            block.free;
            n.free;
            exit(operation);
          end;
        def:=get_nullable_def(operation.resultdef);
        temp:=make_temp(stat,def);
        filled:=internalstatements(inner);
        store_value(inner,temp,operation);
        addstatement(stat,cifnode.create(nullable_has_value(n),filled,
          cassignmentnode.create(ctemprefnode.create(temp),nullable_nil(def))));
        result:=block_result(block,stat,temp,[held]);
      end;


    function nullable_coalesce(n,instead:tnode):tnode;
      var
        block : tblocknode;
        stat : tstatementnode;
        temp,held : ttempcreatenode;
        other : tnode;
        def : tdef;
      begin
        typecheckpass(instead);
        def:=nullable_value_def(n.resultdef);
        if instead.nodetype<>raisen then
          if (instead.nodetype=niln) or is_nullable(instead.resultdef) then
            begin
              { still nullable, of the wider of the two types }
              if is_nullable(instead.resultdef) and
                 (compare_defs_ext_simple(instead.resultdef,n.resultdef,false)=te_incompatible) then
                def:=instead.resultdef
              else
                def:=n.resultdef;
            end
          else if (compare_defs_ext_simple(instead.resultdef,def,false)=te_incompatible) and
             (compare_defs_ext_simple(def,instead.resultdef,false)<>te_incompatible) then
            def:=instead.resultdef;
        block:=internalstatements(stat);
        held:=hold(n,block,stat);
        temp:=make_temp(stat,def);
        if instead.nodetype=raisen then
          other:=instead
        else
          other:=cassignmentnode.create(ctemprefnode.create(temp),instead);
        if is_nullable(def) then
          addstatement(stat,cifnode.create(nullable_has_value(n.getcopy),
            cassignmentnode.create(ctemprefnode.create(temp),n),other))
        else
          addstatement(stat,cifnode.create(nullable_has_value(n.getcopy),
            cassignmentnode.create(ctemprefnode.create(temp),nullable_raw_value(n)),other));
        result:=block_result(block,stat,temp,[held]);
      end;

end.
