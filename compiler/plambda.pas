{
    Lambda expressions: X => X.Age > 18, (A, B) => A - B, () => Run

    The body is recorded when it is read. It becomes an anonymous function once
    the type it goes to is known: that type gives the parameters their types.

    This program is free software; you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation; either version 2 of the License, or
    (at your option) any later version.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

 ****************************************************************************
}
unit plambda;

{$i fpcdefs.inc}

interface

    uses
      cclasses,globtype,node,symtype,symdef;

    const
      lambda_without_type = 'Nothing here gives the lambda a type: its parameters have those of the procedural type or method reference it goes to';

    { the current token starts a lambda: a name or names in parentheses, and => }
    function at_lambda:boolean;
    { the current token, a name, stands before := }
    function at_argument_name:boolean;
    { reads the lambda at the current token; its type is a tlambdadef }
    function parse_lambda:tnode;

implementation

    uses
      cutils,globals,systems,tokens,verbose,comphook,constexp,defutil,
      symconst,symbase,symsym,symtable,defcmp,
      pass_1,nbas,ncon,nld,nflw,ncnv,ncal,
      cgbase,scanner,pbase,pexpr,pstatmnt,pdecsub,pparautl,psub,procinfo;

    type
      tlambda = class(tlambdadef)
        names : array of TIDString;
        tokens : tdynamicarray;
        filepos : tfileposinfo;
        { begin .. end; with a value: it sets Result or calls Exit(Value) }
        is_block,
        has_value,
        { an assignment }
        is_statement,
        { it has an anonymous function, which cannot be read for its type only }
        has_routine : boolean;
        { the last types tried and what the body was with them }
        tried_types : tfplist;
        tried_result,
        tried_inferred : tdef;
        tried_node : tnodetype;
        { how often it became a routine: a copy of the node does again }
        instances : longint;
        constructor create;reintroduce;
        function matches(def_to:tdef;overloaded:boolean):tequaltype;override;
        function param_count:longint;override;
        function result_for(types:tfplist):tdef;override;
        function convert(def:tdef):tobject;override;
        procedure try_body(types:tfplist);
      end;

      tlambdanode = class(tnothingnode)
        def : tlambda;
        constructor create_lambda(adef:tlambda);
        function dogetcopy:tnode;override;
        function pass_typecheck:tnode;override;
        function pass_1:tnode;override;
        procedure det_temp;override;
        procedure pass_generate_code;override;
      end;

    var
      { the body of a lambda is read for its type only }
      trial_level : longint = 0;


{****************************************************************************
                                 Reading
****************************************************************************}

    function slow_lookahead(arrow:boolean):boolean;
      var
        peekbuf : tdynamicarray;
        saved_level : longint;
      begin
        result:=false;
        if current_scanner.is_peeking then
          exit;
        saved_level:=bracket_level;
        peekbuf:=tdynamicarray.create(64);
        current_scanner.startpeektokens(peekbuf);
        if not arrow then
          begin
            consume(_ID);
            result:=current_scanner.token=_ASSIGNMENT;
          end
        else if current_scanner.token=_ID then
          begin
            consume(_ID);
            result:=current_scanner.token=_ARROW;
          end
        else
          begin
            consume(_LKLAMMER);
            while current_scanner.token in [_ID,_COMMA] do
              consume(current_scanner.token);
            if current_scanner.token=_RKLAMMER then
              begin
                consume(_RKLAMMER);
                result:=current_scanner.token=_ARROW;
              end;
          end;
        current_scanner.stoprecordtokens;
        current_scanner.startreplaytokens(peekbuf,false);
        bracket_level:=saved_level;
      end;


    function at_lambda:boolean;
      begin
        result:=false;
        if not(m_unleashed in current_settings.modeswitches) or
           not(block_type in [bt_body,bt_except]) or
           not(current_scanner.token in [_ID,_LKLAMMER]) then
          exit;
        case current_scanner.look_ahead_for('=','>',_ARROW) of
          la_yes:
            result:=true;
          la_unknown:
            result:=slow_lookahead(true);
          else
            ;
        end;
      end;


    function at_argument_name:boolean;
      begin
        result:=false;
        if not(m_unleashed in current_settings.modeswitches) or
           (current_scanner.token<>_ID) then
          exit;
        case current_scanner.look_ahead_for(':','=',_ASSIGNMENT) of
          la_yes:
            result:=true;
          la_unknown:
            result:=slow_lookahead(false);
          else
            ;
        end;
      end;


    { records the body: to its end, or to the token an expression ends before }
    procedure record_body(lambda:tlambda);
      type
        tframekind = (fk_bracket,fk_string,fk_block,fk_choice,fk_if);
        tframe = record
          kind : tframekind;
          { a statement: it ends with end, also after an else }
          statement,
          in_else,
          { begins with a brace, and so ends with one }
          brace : boolean;
        end;
      var
        frames : array of tframe;
        { the A ? B : C that wait for their colon: the frames around each }
        questions : array of longint;
        count,
        open : longint;
        header_count : longint;
        at_statement,
        was_statement,
        in_header,
        done : boolean;
        t,prev : ttoken;

      procedure push(kind:tframekind;statement:boolean);
        begin
          if count=length(frames) then
            setlength(frames,count*2+8);
          frames[count].kind:=kind;
          frames[count].statement:=statement;
          frames[count].in_else:=false;
          frames[count].brace:=current_scanner.brace_token;
          inc(count);
        end;

      { what an expression ends with its surroundings: its ifs, and the cases
        that have an else and so no end }
      procedure pop_open_expressions;
        begin
          while (count>0) and
                ((frames[count-1].kind=fk_if) or
                 ((frames[count-1].kind=fk_choice) and not frames[count-1].statement and
                  frames[count-1].in_else)) do
            dec(count);
        end;

      { the frames that are open whatever the expression is }
      function outer_frames:longint;
        begin
          result:=count;
          while (result>0) and
                ((frames[result-1].kind=fk_if) or
                 ((frames[result-1].kind=fk_choice) and not frames[result-1].statement and
                  frames[result-1].in_else)) do
            dec(result);
        end;

      procedure drop_questions(level:longint);
        begin
          while (length(questions)>0) and (questions[high(questions)]>=level) do
            setlength(questions,length(questions)-1);
        end;

      begin
        frames:=nil;
        questions:=nil;
        count:=0;
        prev:=NOTOKEN;
        at_statement:=false;
        in_header:=false;
        header_count:=0;
        done:=false;
        repeat
          t:=current_scanner.token;
          was_statement:=at_statement;
          at_statement:=false;
          if t=_EOF then
            break;
          { the result type and the variables of an anonymous function }
          if in_header and (count=header_count) then
            if t in [_BEGIN,_ASM,_RKLAMMER,_RECKKLAMMER] then
              in_header:=false
            else if not(t in [_LKLAMMER,_LECKKLAMMER,_RECORD,_CASE,_END]) then
              begin
                prev:=t;
                consume(t);
                continue;
              end;
          { no operand behind it: the ? of a type, TList<Integer?> }
          if (prev=_QUESTION) and (length(questions)>0) and
             (t in [_RKLAMMER,_RECKKLAMMER,_COMMA,_SEMICOLON,_GT,_POINT,_EQ,_ASSIGNMENT]) then
            setlength(questions,length(questions)-1);
          case t of
            _LKLAMMER,_LECKKLAMMER:
              push(fk_bracket,false);
            _RKLAMMER,_RECKKLAMMER:
              begin
                while (count>0) and (frames[count-1].kind<>fk_bracket) do
                  dec(count);
                if count=0 then
                  done:=true
                else
                  dec(count);
              end;
            _BEGIN,_ASM,_RECORD,_TRY:
              if (t=_TRY) and not was_statement and (prev<>_BEGIN) then
                push(fk_choice,false)
              else
                begin
                  push(fk_block,true);
                  at_statement:=true;
                end;
            _REPEAT:
              begin
                push(fk_block,true);
                at_statement:=true;
              end;
            _CASE:
              push(fk_choice,was_statement);
            _IF:
              push(fk_if,was_statement);
            _END,_UNTIL:
              begin
                while (count>0) and (frames[count-1].kind=fk_if) do
                  dec(count);
                { the else of an expression has no end, but in parentheses it can }
                if (count>1) and (frames[count-1].kind=fk_choice) and not frames[count-1].statement and
                   frames[count-1].in_else and not(frames[count-2].kind in [fk_bracket,fk_string]) then
                  pop_open_expressions;
                if (count=0) or (frames[count-1].kind=fk_bracket) or
                   ((count=1) and (frames[0].kind=fk_choice) and not frames[0].statement and frames[0].in_else) then
                  done:=true
                else
                  begin
                    if frames[count-1].brace<>current_scanner.brace_token then
                      if frames[count-1].brace then
                        Message2(scan_f_syn_expected,'}','END')
                      else
                        Message2(scan_f_syn_expected,'END','}');
                    dec(count);
                    if (count=0) and lambda.is_block then
                      begin
                        consume(t);
                        done:=true;
                      end;
                  end;
              end;
            _THEN:
              if (count>0) and (frames[count-1].kind=fk_if) then
                at_statement:=frames[count-1].statement
              else
                begin
                  pop_open_expressions;
                  done:=count=0;
                end;
            _ELSE,_OTHERWISE,_EXCEPT:
              begin
                if t<>_ELSE then
                  while (count>0) and (frames[count-1].kind=fk_if) do
                    dec(count);
                { a case expression with its else ends before another one }
                while (count>0) and (frames[count-1].kind=fk_choice) and
                      not frames[count-1].statement and frames[count-1].in_else do
                  dec(count);
                if count=0 then
                  done:=true
                else
                  begin
                    at_statement:=frames[count-1].statement;
                    case frames[count-1].kind of
                      fk_if:
                        dec(count);
                      fk_choice:
                        frames[count-1].in_else:=true;
                      else
                        ;
                    end;
                  end;
              end;
            _FINALLY:
              at_statement:=true;
            _SEMICOLON:
              begin
                while (count>0) and (frames[count-1].kind=fk_if) do
                  dec(count);
                drop_questions(count);
                if (count>1) and not(frames[count-2].kind in [fk_bracket,fk_string]) or (count=1) then
                  pop_open_expressions;
                if (count=0) then
                  done:=true
                else
                  at_statement:=frames[count-1].statement;
              end;
            _COMMA:
              begin
                { also between the labels of a case }
                if (count>0) and (frames[count-1].kind=fk_if) or
                   (count>0) and (frames[count-1].kind=fk_choice) and frames[count-1].in_else then
                  pop_open_expressions;
                done:=count=0;
              end;
            _COLON:
              begin
                open:=outer_frames;
                drop_questions(open+1);
                if (length(questions)>0) and (questions[high(questions)]=open) then
                  begin
                    { B : C }
                    setlength(questions,length(questions)-1);
                    count:=open;
                    prev:=_COLON;
                    consume(_COLON);
                    continue;
                  end;
                open:=count;
                while (open>0) and (frames[open-1].kind=fk_if) do
                  dec(open);
                if (open>0) and (frames[open-1].kind=fk_string) then
                  begin
                    { the format of an interpolated value }
                    count:=open;
                    current_scanner.read_interp_mask;
                    prev:=_COLON;
                    continue;
                  end;
                if count=0 then
                  done:=true
                else
                  at_statement:=(frames[count-1].kind in [fk_choice,fk_block]) and frames[count-1].statement;
              end;
            _DO:
              if count=0 then
                done:=true
              else
                at_statement:=true;
            _OF,_TO,_DOWNTO,_EOF:
              done:=count=0;
            _ASSIGNMENT,_PLUSASN,_MINUSASN,_STARASN,_SLASHASN,
            _ANDASN,_ORASN,_XORASN,_DIVASN,_MODASN,_SHLASN,_SHRASN:
              if count=0 then
                lambda.is_statement:=true;
            _ID:
              begin
                if (current_scanner.pattern='RESULT') and (prev<>_POINT) then
                  lambda.has_value:=true;
                if (current_scanner.pattern='EXIT') and (prev<>_POINT) then
                  begin
                    consume(_ID);
                    if current_scanner.token=_LKLAMMER then
                      lambda.has_value:=true;
                    prev:=_ID;
                    continue;
                  end;
                if (current_scanner.idtoken=_MATCH) and (prev<>_POINT) and
                   soft_keyword_ahead(_MATCH,was_statement) then
                  push(fk_choice,was_statement);
              end;
            _PROCEDURE,_FUNCTION:
              begin
                lambda.has_routine:=true;
                in_header:=true;
                header_count:=count;
              end;
            else
              if t=_QUESTION then
                begin
                  setlength(questions,length(questions)+1);
                  questions[high(questions)]:=outer_frames;
                end
              else if (t=_QUESTQUESTASN) and (count=0) then
                lambda.is_statement:=true
              else if t=_INTERP_START then
                push(fk_string,false)
              else if t=_INTERP_END then
                begin
                  while (count>0) and (frames[count-1].kind<>fk_string) do
                    dec(count);
                  if count>0 then
                    dec(count);
                end
              else if (t=_INTERP_EXPR_END) and (count=0) then
                done:=true;
          end;
          prev:=t;
          if not done then
            consume(t);
        until done;
      end;


    function parse_lambda:tnode;
      var
        lambda : tlambda;
        saved_level,
        count : longint;
      begin
        lambda:=tlambda.create;
        lambda.filepos:=current_filepos;
        count:=0;
        if current_scanner.token=_ID then
          begin
            setlength(lambda.names,1);
            lambda.names[0]:=current_scanner.orgpattern;
            consume(_ID);
          end
        else
          begin
            consume(_LKLAMMER);
            if current_scanner.token<>_RKLAMMER then
              repeat
                setlength(lambda.names,count+1);
                lambda.names[count]:=current_scanner.orgpattern;
                inc(count);
                consume(_ID);
              until not try_to_consume(_COMMA);
            consume(_RKLAMMER);
          end;
        { _ is a parameter without a name }
        for count:=0 to high(lambda.names) do
          if lambda.names[count]='_' then
            lambda.names[count]:='$unused'+tostr(count);
        saved_level:=bracket_level;
        lambda.tokens:=tdynamicarray.create(256);
        current_scanner.startrecordtokens(lambda.tokens);
        { where the header of the routine would be }
        current_scanner.record_separator;
        consume(_ARROW);
        lambda.is_block:=current_scanner.token=_BEGIN;
        record_body(lambda);
        { the end: whoever reads the body stops here }
        for count:=1 to 8 do
          current_scanner.record_separator;
        current_scanner.stoprecordtokens;
        bracket_level:=saved_level;
        result:=tlambdanode.create_lambda(lambda);
        result.fileinfo:=lambda.filepos;
        do_typecheckpass(result);
      end;


{****************************************************************************
                                  TLAMBDA
****************************************************************************}

    { the signature of a procedural type or a method reference, nil for another type }
    function signature_of(def:tdef):tabstractprocdef;
      begin
        if def.typ=procvardef then
          result:=tprocvardef(def)
        else if is_invokable(def) then
          result:=get_invoke_procdef(tobjectdef(def))
        else
          result:=nil;
      end;


    function visible_paras(pd:tabstractprocdef):tfplist;
      var
        i : longint;
      begin
        result:=tfplist.create;
        for i:=0 to pd.paras.count-1 do
          if not(vo_is_hidden_para in tparavarsym(pd.paras[i]).varoptions) then
            result.add(pd.paras[i]);
      end;


    function in_generic:boolean;
      begin
        result:=assigned(current_procinfo) and
          (df_generic in current_procinfo.procdef.defoptions);
      end;


    constructor tlambda.create;
      begin
        inherited create(false);
      end;


    function tlambda.param_count:longint;
      begin
        result:=length(names);
      end;


    { sets what the value of the body is with parameters of these types }
    procedure tlambda.try_body(types:tfplist);

      function tried:boolean;
        var
          i : longint;
        begin
          result:=assigned(tried_types) and (tried_types.count=types.count);
          if result then
            for i:=0 to types.count-1 do
              if tried_types[i]<>types[i] then
                exit(false);
        end;

      var
        st : tblocksymtable;
        vs : tlocalvarsym;
        i : longint;
        n : tnode;
        old_errors,old_warnings,old_notes,old_hints,
        depth : longint;
        recording : trecordstack;
        old_codegenerror,
        old_in_args,
        old_named_args,
        old_silent,
        aborted : boolean;
        old_level : longint;
        old_block_type : tblock_type;
        scope : tpatternscope;
        old_procvardef : tprocvardef;
        old_funcrefdef : tobjectdef;
      begin
        if tried then
          exit;
        if not assigned(tried_types) then
          tried_types:=tfplist.create
        else
          tried_types.clear;
        for i:=0 to types.count-1 do
          tried_types.add(types[i]);
        tried_result:=nil;
        tried_inferred:=nil;
        if is_block or is_statement or has_routine or in_generic or
           not assigned(current_procinfo) then
          exit;
        for i:=0 to types.count-1 do
          if is_undefined_recursive(tdef(types[i])) then
            exit;
        old_errors:=status.errorcount;
        old_warnings:=status.countwarnings;
        old_notes:=status.countnotes;
        old_hints:=status.counthints;
        recording:=current_scanner.suspendrecording;
        depth:=current_scanner.replay_stack_depth;
        old_codegenerror:=codegenerror;
        old_in_args:=in_args;
        old_named_args:=named_args_allowed;
        old_level:=bracket_level;
        old_block_type:=block_type;
        old_procvardef:=getprocvardef;
        old_funcrefdef:=getfuncrefdef;
        old_silent:=silent_messages;
        silent_messages:=true;
        codegenerror:=false;
        in_args:=false;
        named_args_allowed:=false;
        getprocvardef:=nil;
        getfuncrefdef:=nil;
        inc(trial_level);
        aborted:=false;
        n:=nil;
        st:=tblocksymtable.create(symtablestack.top);
        st.for_patterns:=true;
        symtablestack.push(st);
        try
          for i:=0 to high(names) do
            begin
              vs:=clocalvarsym.create(names[i],vs_value,tdef(types[i]),[]);
              vs.varstate:=vs_initialised;
              vs.refs:=1;
              st.insertsym(vs);
            end;
          current_scanner.startreplaytokens(tokens,false,current_filepos,current_tokenpos);
          consume(_SEMICOLON);
          consume(_ARROW);
          begin_pattern_scope(scope,false,false);
          n:=comp_expr([ef_accept_equal]);
          do_typecheckpass(n);
          if assigned(n.resultdef) and (status.errorcount=old_errors) and
             (current_scanner.token=_SEMICOLON) then
            begin
              tried_result:=n.resultdef;
              tried_node:=n.nodetype;
              if (tried_result.typ=errordef) or (tried_result is tlambdadef) then
                tried_result:=nil
              else if not is_void(tried_result) then
                begin
                  tried_inferred:=inline_inferred_def(n,true);
                  if (status.errorcount<>old_errors) or
                     assigned(tried_inferred) and (tried_inferred.typ=errordef) then
                    tried_inferred:=nil;
                end;
            end;
          n:=end_pattern_scope(scope,n);
        except
          on ECompilerAbort do
            aborted:=true;
        end;
        if aborted then
          begin
            tried_result:=nil;
            tried_inferred:=nil;
            while symtablestack.top<>st do
              symtablestack.pop(symtablestack.top);
          end
        else
          n.free;
        current_scanner.end_replay(depth);
        current_scanner.resumerecording(recording);
        symtablestack.pop(st);
        dec(trial_level);
        silent_messages:=old_silent;
        status.errorcount:=old_errors;
        status.countwarnings:=old_warnings;
        status.countnotes:=old_notes;
        status.counthints:=old_hints;
        codegenerror:=old_codegenerror;
        in_args:=old_in_args;
        named_args_allowed:=old_named_args;
        bracket_level:=old_level;
        block_type:=old_block_type;
        getprocvardef:=old_procvardef;
        getfuncrefdef:=old_funcrefdef;
      end;


    function tlambda.result_for(types:tfplist):tdef;
      begin
        try_body(types);
        result:=tried_inferred;
      end;


    { overloads: one the value of the body fits comes first, then one it is
      converted for, then a procedure, for which the value is dropped }
    function tlambda.matches(def_to:tdef;overloaded:boolean):tequaltype;
      var
        target : tabstractprocdef;
        paras,types : tfplist;
        i : longint;
        is_function : boolean;
        def : tdef;
      begin
        result:=te_incompatible;
        if def_to.typ=undefineddef then
          exit(te_convert_l6);
        target:=signature_of(def_to);
        if not assigned(target) then
          exit;
        paras:=visible_paras(target);
        { () takes no notice of the parameters, however many there are }
        if (paras.count=length(names)) or (length(names)=0) then
          begin
            is_function:=assigned(target.returndef) and not is_void(target.returndef);
            if is_statement then
              begin
                if not is_function then
                  result:=te_convert_l1;
              end
            else if is_block then
              begin
                if is_function=has_value then
                  result:=te_convert_l1
                else
                  result:=te_convert_l3;
              end
            else if not overloaded or has_routine or in_generic then
              begin
                if is_function then
                  result:=te_convert_l1
                else
                  result:=te_convert_l3;
              end
            else
              begin
                types:=tfplist.create;
                for i:=0 to paras.count-1 do
                  types.add(tparavarsym(paras[i]).vardef);
                try_body(types);
                def:=tried_result;
                types.free;
                if assigned(def) then
                  if not is_function then
                    result:=te_convert_l3
                  else if not is_void(def) then
                    case compare_defs(def,target.returndef,tried_node) of
                      te_incompatible:
                        ;
                      te_equal,te_exact:
                        result:=te_convert_l1;
                      else
                        result:=te_convert_l2;
                    end;
              end;
            { behind every one that has no parameters }
            if paras.count<>length(names) then
              case result of
                te_convert_l1:
                  result:=te_convert_l4;
                te_convert_l2:
                  result:=te_convert_l5;
                te_convert_l3:
                  result:=te_convert_l6;
                else
                  ;
              end;
          end;
        paras.free;
      end;


    function tlambda.convert(def:tdef):tobject;
      var
        target : tabstractprocdef;
        paras : tfplist;
        pd : tprocdef;
        i : longint;
        vs,source : tparavarsym;
        name : tsymstr;
        p : tnode;
        old_procvardef : tprocvardef;
        old_funcrefdef : tobjectdef;
        old_in_args,
        old_named_args : boolean;
        old_level : longint;
        old_block_type : tblock_type;
        old_filepos : tfileposinfo;
        kind : tlambda_body;
        depth : longint;
        recording : trecordstack;
      begin
        target:=signature_of(def);
        if (trial_level>0) or in_generic or (def.typ in [undefineddef,errordef]) then
          begin
            { only read: a value of the type }
            if (def.typ=errordef) or not assigned(target) and (def.typ<>undefineddef) then
              exit(cerrornode.create);
            p:=ctypeconvnode.create_internal(cnilnode.create,def);
            do_typecheckpass(p);
            exit(p);
          end;
        old_filepos:=current_filepos;
        if not assigned(target) then
          begin
            CommentPos(filepos,V_Error,'A lambda needs a procedural type or a method reference, got '+def.typename);
            exit(cerrornode.create);
          end;
        paras:=visible_paras(target);
        if (paras.count<>length(names)) and (length(names)>0) then
          begin
            CommentPos(filepos,V_Error,'The lambda has '+tostr(length(names))+' parameter(s), '+def.typename+' has '+tostr(paras.count));
            paras.free;
            exit(cerrornode.create);
          end;

        old_procvardef:=getprocvardef;
        old_funcrefdef:=getfuncrefdef;
        old_in_args:=in_args;
        old_named_args:=named_args_allowed;
        old_level:=bracket_level;
        old_block_type:=block_type;
        getprocvardef:=nil;
        getfuncrefdef:=nil;
        in_args:=false;
        named_args_allowed:=false;
        block_type:=bt_body;
        recording:=current_scanner.suspendrecording;
        depth:=current_scanner.replay_stack_depth;
        current_scanner.startreplaytokens(tokens,false,current_filepos,current_tokenpos);
        current_filepos:=filepos;
        { the names of what is made for the routine come from its position }
        inc(current_filepos.column,instances*256);
        inc(instances);
        current_tokenpos:=current_filepos;
        pd:=begin_lambda(target.returndef);
        if assigned(pd) then
          begin
            for i:=0 to paras.count-1 do
              begin
                source:=tparavarsym(paras[i]);
                if length(names)=0 then
                  name:='$unused'+tostr(i)
                else
                  name:=names[i];
                vs:=cparavarsym.create(name,(i+1)*10,source.varspez,source.vardef,[]);
                vs.fileinfo:=filepos;
                { what it does not use is no mistake }
                vs.refs:=1;
                pd.parast.insertsym(vs);
              end;
            pd.proccalloption:=target.proccalloption;
            if po_hascallingconvention in target.procoptions then
              include(pd.procoptions,po_hascallingconvention);
            if is_block then
              kind:=lb_block
            else if is_statement or not assigned(target.returndef) or is_void(target.returndef) then
              kind:=lb_statement
            else
              kind:=lb_expression;
            pd:=read_lambda(pd,target.returndef,kind);
            if current_scanner.token<>_SEMICOLON then
              consume(_SEMICOLON);
          end;
        current_scanner.end_replay(depth);
        current_scanner.resumerecording(recording);
        paras.free;
        bracket_level:=old_level;
        block_type:=old_block_type;
        getprocvardef:=old_procvardef;
        getfuncrefdef:=old_funcrefdef;
        in_args:=old_in_args;
        named_args_allowed:=old_named_args;
        current_filepos:=old_filepos;
        if not assigned(pd) then
          exit(cerrornode.create);
        p:=cloadnode.create_procvar(pd.procsym,nil,pd.owner);
        p.fileinfo:=filepos;
        do_typecheckpass(p);
        inserttypeconv(p,def);
        result:=p;
      end;


{****************************************************************************
                                TLAMBDANODE
****************************************************************************}

    constructor tlambdanode.create_lambda(adef:tlambda);
      begin
        inherited create;
        def:=adef;
      end;


    function tlambdanode.dogetcopy:tnode;
      begin
        result:=inherited dogetcopy;
        tlambdanode(result).def:=def;
      end;


    function tlambdanode.pass_typecheck:tnode;
      begin
        result:=nil;
        resultdef:=def;
      end;


    procedure tlambdanode.det_temp;
      begin
      end;


    { pass_1 has reported an error }
    procedure tlambdanode.pass_generate_code;
      begin
        internalerror(2027010103);
      end;


    function tlambdanode.pass_1:tnode;
      begin
        result:=nil;
        expectloc:=LOC_VOID;
        CommentPos(fileinfo,V_Error,lambda_without_type);
        codegenerror:=true;
      end;

end.
