{
    Copyright (c) 1998-2002 by Florian Klaempfl

    Contains some helper routines for the parser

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
unit pbase;

{$i fpcdefs.inc}

interface

    uses
       widestr,cutils,cclasses,
       tokens,globtype,
       symconst,symbase,symtype,symdef,symsym,symtable
       ;

    const
       { tokens that end a block or statement. And don't require
         a ; on the statement before }
       endtokens = [_SEMICOLON,_END,_ELSE,_UNTIL,_EXCEPT,_FINALLY];

    var
       { true, if we are after an assignment }
       afterassignment : boolean = false;

       { how many parentheses and brackets are open }
       bracket_level : longint = 0;

       { bracket_level of the expression between CASE or MATCH and its OF, that
         is read now; -1 if there is none }
       of_header_level : longint = -1;

       { true, if we are parsing arguments }
       in_args : boolean = false;

       { true, if we are parsing arguments allowing named parameters }
       named_args_allowed : boolean = false;

       { true, if we got an @ to get the address }
       got_addrn  : boolean = false;

       { special for handling procedure vars }
       getprocvardef : tprocvardef = nil;

       { special for function reference vars }
       getfuncrefdef : tobjectdef = nil;

       { target context while parsing the compact string form of a typed
         static array of characters }
       getchararraydef : tarraydef = nil;

       { for operators }
       optoken : ttoken;

       { true, if only routine headers should be parsed }
       parse_only : boolean;

       { true, if we found a name for a named arg }
       found_arg_name : boolean;

       { true, if we are parsing generic declaration }
       parse_generic : boolean;

    procedure identifier_not_found(const s:string);
    procedure identifier_not_found(const s:string;const filepos:tfileposinfo);
    function get_or_create_labelsym(const s:TIDString; out labsym:tlabelsym; out labsymtable:TSymtable):boolean;
    function get_or_create_arraylabelsym(const s:TIDString; out labsym:tlabelsym; out labsymtable:TSymtable):boolean;
    function get_or_create_indexed_labelsym(const basename,suffix:TIDString; stringindex:boolean; ordinalindex:longint; out labsym:tlabelsym; out labsymtable:TSymtable):boolean;

{    function tokenstring(i : ttoken):string;}

    { consumes token i, if the current token is unequal i }
    { a syntax error is written                           }
    procedure consume(i : ttoken);

    { match, lock, trylock, defer, autofree and (thread)static are names in
      Delphi code, and are read as identifiers. True if the current token is
      such a word (atoken) used as the keyword. startstatement: at the start of
      a statement, otherwise in an expression. }
    function soft_keyword_ahead(atoken : ttoken;startstatement : boolean) : boolean;

    { Same as consume, but will not attempt to read next token if the token is a point }

    procedure consume_last_dot;

    {Tries to consume the token i, and returns true if it was consumed:
     if token=i.}
    function try_to_consume(i:Ttoken):boolean;

    { consumes all tokens til atoken (for error recovering }
    procedure consume_all_until(atoken : ttoken);

    { consumes tokens while they are semicolons }
    procedure consume_emptystats;

    { reads a list of identifiers into a string list }
    { consume a symbol, if not found give an error and
      and return an errorsym }
    function consume_sym(var srsym:tsym;var srsymtable:TSymtable):boolean;
    function consume_sym_orgid(var srsym:tsym;var srsymtable:TSymtable;var s : string):boolean;

    type
      tconsume_unitsym_flag = (
        cuf_consume_id,
        cuf_allow_specialize,
        cuf_check_attr_suffix
      );
      tconsume_unitsym_flags = set of tconsume_unitsym_flag;

    function try_consume_unitsym(var srsym:tsym;var srsymtable:TSymtable;var tokentoconsume:ttoken;flags:tconsume_unitsym_flags;out is_specialize:boolean;sympattern:TSymStr):boolean;
    function try_consume_unitsym_no_specialize(var srsym:tsym;var srsymtable:TSymtable;var tokentoconsume:ttoken;flags:tconsume_unitsym_flags;sympattern:TSymStr):boolean;

    function try_consume_hintdirective(var symopt:tsymoptions; var deprecatedmsg:pshortstring):boolean;
    function hintmessage_utf8(w:tcompilerwidestring):ansistring;

    { just for an accurate position of the end of a procedure (PM) }
    var
       last_endtoken_filepos: tfileposinfo;


implementation

    uses
       cmsgs,systems,globals,scanner,verbose,comphook,fmodule,procinfo,ngenutil;

{****************************************************************************
                               Token Parsing
****************************************************************************}

     procedure identifier_not_found(const s:string);
       begin
         Message1(sym_e_id_not_found,s);
         { show a fatal that you need -S2 or -Sd, but only
           if we just parsed the a token that has m_class }
         if not(m_class in current_settings.modeswitches) and
            (Upper(s)=current_scanner.pattern) and
            (m_class in tokeninfo^[current_scanner.idtoken].keyword) then
           Message(parser_f_need_objfpc_or_delphi_mode);
       end;


     procedure identifier_not_found(const s:string;const filepos:tfileposinfo);
       begin
         MessagePos1(filepos,sym_e_id_not_found,s);
         { show a fatal that you need -S2 or -Sd, but only
           if we just parsed the a token that has m_class }
         if not(m_class in current_settings.modeswitches) and
            (Upper(s)=current_scanner.pattern) and
            (m_class in tokeninfo^[current_scanner.idtoken].keyword) then
           MessagePos(filepos,parser_f_need_objfpc_or_delphi_mode);
       end;


     function get_or_create_labelsym(const s:TIDString; out labsym:tlabelsym; out labsymtable:TSymtable):boolean;
       var
         sym: tsym;
       begin
         searchsym(s,sym,labsymtable);
         if assigned(sym) then
           begin
             result:=sym.typ=labelsym;
             if result then
               labsym:=tlabelsym(sym)
             else
               labsym:=nil;
             exit;
           end;

         if not assigned(current_procinfo) or
            not assigned(current_procinfo.procdef) or
            not assigned(current_procinfo.procdef.localst) then
           begin
             labsymtable:=nil;
             result:=false;
             exit;
           end;

         labsym:=clabelsym.create(s);
         labsymtable:=current_procinfo.procdef.localst;
         labsymtable.insertsym(labsym);
         if m_non_local_goto in current_settings.modeswitches then
           begin
             if labsymtable.symtabletype=localsymtable then
               begin
                 labsym.jumpbuf:=clocalvarsym.create('LABEL$_'+labsym.name,vs_value,rec_jmp_buf,[]);
                 labsymtable.insertsym(labsym.jumpbuf);
               end
             else
               begin
                 labsym.jumpbuf:=cstaticvarsym.create('LABEL$_'+labsym.name,vs_value,rec_jmp_buf,[]);
                 labsymtable.insertsym(labsym.jumpbuf);
                 cnodeutils.insertbssdata(tstaticvarsym(labsym.jumpbuf));
               end;
             include(labsym.jumpbuf.symoptions,sp_internal);
             tabstractvarsym(labsym.jumpbuf).varstate:=vs_written;
           end;
         result:=true;
       end;


     function get_or_create_arraylabelsym(const s:TIDString; out labsym:tlabelsym; out labsymtable:TSymtable):boolean;
       var
         sym: tsym;
       begin
         searchsym(s,sym,labsymtable);
         if assigned(sym) then
           begin
             result:=(sym.typ=labelsym) and tlabelsym(sym).arraylabel;
             if result then
               labsym:=tlabelsym(sym)
             else
               labsym:=nil;
             exit;
           end;

         if not assigned(current_procinfo) or
            not assigned(current_procinfo.procdef) or
            not assigned(current_procinfo.procdef.localst) then
           begin
             labsymtable:=nil;
             result:=false;
             exit;
           end;

         labsym:=clabelsym.create(s);
         labsym.arraylabel:=true;
         labsym.arraylabel_lo:=1;
         labsym.arraylabel_hi:=0;
         labsymtable:=current_procinfo.procdef.localst;
         labsymtable.insertsym(labsym);
         result:=true;
       end;


     function get_or_create_indexed_labelsym(const basename,suffix:TIDString; stringindex:boolean; ordinalindex:longint; out labsym:tlabelsym; out labsymtable:TSymtable):boolean;
       var
         sentinel: tlabelsym;
         i: longint;
         found: boolean;
       begin
         if not get_or_create_arraylabelsym(basename,sentinel,labsymtable) then
           begin
             labsym:=nil;
             result:=false;
             exit;
           end;

         if stringindex then
           begin
             found:=false;
             for i:=0 to high(sentinel.arraylabel_strings) do
               if sentinel.arraylabel_strings[i]=suffix then
                 begin
                   found:=true;
                   break;
                 end;
             if not found then
               begin
                 i:=length(sentinel.arraylabel_strings);
                 setlength(sentinel.arraylabel_strings,i+1);
                 sentinel.arraylabel_strings[i]:=suffix;
               end;
           end
         else
           begin
             if sentinel.arraylabel_lo>sentinel.arraylabel_hi then
               begin
                 sentinel.arraylabel_lo:=ordinalindex;
                 sentinel.arraylabel_hi:=ordinalindex;
               end
             else
               begin
                 if ordinalindex<sentinel.arraylabel_lo then
                   sentinel.arraylabel_lo:=ordinalindex;
                 if ordinalindex>sentinel.arraylabel_hi then
                   sentinel.arraylabel_hi:=ordinalindex;
               end;
           end;

         result:=get_or_create_labelsym(basename+'$'+suffix,labsym,labsymtable);
       end;


    { consumes token i, write error if token is different }

    procedure count_bracket;
      begin
        case current_scanner.token of
          _LKLAMMER,_LECKKLAMMER:
            inc(bracket_level);
          _RKLAMMER,_RECKKLAMMER:
            dec(bracket_level);
          else
            ;
        end;
      end;


    procedure consume(i : ttoken);

    begin
        if (current_scanner.token<>i) and (current_scanner.idtoken<>i) then
          begin
            if current_scanner.had_multiline_string then
              Message2(scan_f_unterminated_multiline_string,
                       tostr(current_scanner.multiline_start_line),
                       tostr(current_scanner.multiline_start_column))
            else if current_scanner.token=_id then
              Message2(scan_f_syn_expected,tokeninfo^[i].str,'identifier '+current_scanner.pattern)
            else
              Message2(scan_f_syn_expected,tokeninfo^[i].str,tokeninfo^[current_scanner.token].str);
          end
        else
          begin
            if current_scanner.token=_END then
              last_endtoken_filepos:=current_tokenpos;
            count_bracket;
            current_scanner.readtoken(true);
          end;
      end;


    function soft_keyword_ahead(atoken : ttoken;startstatement : boolean) : boolean;
      var
        next,
        stop : ttoken;

      { What follows the word, without parsing it: next is the token behind it.
        If that opens a parenthesis or a bracket, or is a sign, stop is
          - for match the token that ends the expression after it: OF, a colon,
            or one no expression goes on with;
          - for the other words the token behind the closing parenthesis. }
      procedure look_ahead;
        var
          peekbuf : tdynamicarray;
          saved_level,
          depth,cases,ifs : longint;
          done : boolean;
        begin
          stop:=NOTOKEN;
          saved_level:=bracket_level;
          peekbuf:=tdynamicarray.create(64);
          current_scanner.startpeektokens(peekbuf);
          consume(_ID);
          next:=current_scanner.token;
          if (next=_LKLAMMER) or
             ((atoken=_MATCH) and (next in [_LECKKLAMMER,_PLUS,_MINUS])) then
            begin
              depth:=0;
              cases:=0;
              ifs:=0;
              repeat
                done:=current_scanner.token=_EOF;
                case current_scanner.token of
                  _LKLAMMER,_LECKKLAMMER:
                    inc(depth);
                  _RKLAMMER,_RECKKLAMMER:
                    begin
                      done:=done or (depth=0);
                      dec(depth);
                    end;
                  else
                    if depth=0 then
                      if atoken<>_MATCH then
                        done:=true
                      else
                        case current_scanner.token of
                          { their OF, THEN and ELSE belong to the expression }
                          _CASE:
                            inc(cases);
                          _IF:
                            inc(ifs,2);
                          _OF:
                            if cases>0 then
                              dec(cases)
                            else
                              done:=true;
                          _THEN,_ELSE:
                            if ifs>0 then
                              dec(ifs)
                            else
                              done:=true;
                          _COLON,_SEMICOLON,_COMMA,_ASSIGNMENT,_POINTPOINT,_END,
                          _DO,_TO,_DOWNTO,_UNTIL,_EXCEPT,_FINALLY,
                          _PLUSASN,_MINUSASN,_STARASN,_SLASHASN,
                          _BEGIN,_VAR,_CONST,_TYPE,_PROCEDURE,_FUNCTION:
                            done:=true;
                          else
                            ;
                        end;
                end;
                if not done then
                  consume(current_scanner.token);
              until done;
              stop:=current_scanner.token;
            end;
          current_scanner.stoprecordtokens;
          current_scanner.startreplaytokens(peekbuf,false);
          bracket_level:=saved_level;
        end;

      { an ordinary symbol of this name is in scope }
      function is_visible(out sym : tsym) : boolean;
        var
          symtable : TSymtable;
        begin
          result:=searchsym(current_scanner.pattern,sym,symtable) and assigned(sym);
        end;

      { a name is followed by one of these, an operand never starts with them }
      function follows_name : boolean;
        begin
          case next of
            _SEMICOLON,_COLON,_COMMA,_POINT,_POINTPOINT,_CARET,_RKLAMMER,_RECKKLAMMER,
            _ASSIGNMENT,_PLUSASN,_MINUSASN,_STARASN,_SLASHASN,
            _ANDASN,_ORASN,_XORASN,_DIVASN,_MODASN,_SHLASN,_SHRASN,
            _EQ,_NE,_LT,_GT,_LTE,_GTE,_STAR,_SLASH,_STARSTAR,_SYMDIF,_PIPE,_AMPERSAND,
            _OP_AS,_OP_IN,_OP_IS,_OP_OR,_OP_AND,_OP_DIV,_OP_MOD,_OP_SHL,_OP_SHR,_OP_XOR,
            _OF,_DO,_THEN,_ELSE,_OTHERWISE,_TO,_DOWNTO,_UNTIL,_EXCEPT,_FINALLY,_END,
            _QUEST,_QUESTQUEST,_QUESTQUESTASN,_INTERP_EXPR_END,_EOF:
              result:=true;
            else
              result:=false;
          end;
        end;

      var
        enabled : boolean;
        sym : tsym;
      begin
        { a generic of a unit compiled before they were read as identifiers }
        if current_scanner.token=atoken then
          exit(true);
        result:=false;
        if (current_scanner.token<>_ID) or (current_scanner.idtoken<>atoken) then
          exit;
        case atoken of
          _MATCH:
            enabled:=m_match in current_settings.modeswitches;
          _LOCK,_TRYLOCK:
            enabled:=startstatement and (m_lock in current_settings.modeswitches);
          _DEFER,_AUTOFREE:
            enabled:=m_autofree in current_settings.modeswitches;
          _YIELD:
            enabled:=startstatement and (m_unleashed in current_settings.modeswitches) and
              assigned(current_procinfo);
          else
            enabled:=true;
        end;
        if not enabled then
          exit;
        look_ahead;
        case atoken of
          _MATCH:
            if startstatement and (next=_END) then
              { an empty match, or the call of a Match before END }
              result:=not is_visible(sym)
            else if startstatement and (next in [_PLUS,_MINUS]) then
              result:=true
            else if stop=_OF then
              { Only CASE or MATCH reads OF after a name: "case Match(X) of" }
              result:=(of_header_level<>bracket_level) or not is_visible(sym)
            else if stop=_COLON then
              { a match without a subject, "match (A>1): ...". After a name the
                colon is a width, "Write(Match(X):5)", or ends a case label. }
              result:=startstatement or not is_visible(sym)
            else
              result:=(stop=NOTOKEN) and not follows_name;
          _LOCK,_TRYLOCK:
            { "lock do", "lock(A, B) do", "trylock(A) wait N do" }
            if next=_LKLAMMER then
              result:=(stop=_DO) or (stop=_ID)
            else
              result:=(next=_DO) or not(follows_name or (next=_LECKKLAMMER));
          _DEFER,_AUTOFREE:
            if next=_LKLAMMER then
              begin
                result:=not is_visible(sym);
                { "Defer(X);" is a call, "defer (X);" no statement }
                if not result and
                   ((atoken=_AUTOFREE) or not(stop in [_SEMICOLON,_END,_ELSE,_UNTIL,_EXCEPT,_FINALLY])) then
                  Message1(parser_e_soft_keyword_or_name,current_scanner.orgpattern);
              end
            else if (atoken=_DEFER) and (next in [_SEMICOLON,_END,_ELSE,_UNTIL,_EXCEPT,_FINALLY]) then
              { an empty statement deferred, or a call }
              result:=not is_visible(sym)
            else
              result:=not(follows_name or (next in [_LECKKLAMMER,_PLUS,_MINUS]));
          _YIELD:
            if current_procinfo.returns_enumerable and
               (next in [_SEMICOLON,_END,_ELSE,_UNTIL,_EXCEPT,_FINALLY]) then
              { its value is missing, or the call of a routine Yield }
              result:=not is_visible(sym)
            else if current_procinfo.returns_enumerable then
              { "yield (A+B)*2", "yield -1"; a call of a routine Yield needs its
                unit or Self in front of it here }
              result:=not follows_name
            else
              { an error, unless it is the name of something }
              result:=not(follows_name or (next in [_LKLAMMER,_LECKKLAMMER,_PLUS,_MINUS])) and
                not is_visible(sym);
          else
            { "static Count := 0", "static Count: Integer" }
            result:=next=_ID;
        end;
      end;


    procedure consume_last_dot;

    begin
        if (current_scanner.token<>_POINT) then
          begin
          if current_scanner.token=_id then
            Message2(scan_f_syn_expected,tokeninfo^[_POINT].str,'identifier '+current_scanner.pattern)
          else
            Message2(scan_f_syn_expected,tokeninfo^[_POINT].str,tokeninfo^[current_scanner.token].str)
          end
        else if current_scanner.c<>#0 then
          current_scanner.readtoken(true);
    end;

    function try_to_consume(i:Ttoken):boolean;
      begin
        try_to_consume:=false;
        if (current_scanner.token=i) or (current_scanner.idtoken=i) then
         begin
           try_to_consume:=true;
           if current_scanner.token=_END then
            last_endtoken_filepos:=current_tokenpos;
           count_bracket;
           current_scanner.readtoken(true);
         end;
      end;


    procedure consume_all_until(atoken : ttoken);
      begin
         while (current_scanner.token<>atoken) and (current_scanner.idtoken<>atoken) do
          begin
            Consume(current_scanner.token);
            if current_scanner.token=_EOF then
             begin
               Consume(atoken);
               if current_scanner.had_multiline_string then
                 Message2(scan_f_unterminated_multiline_string,
                          tostr(current_scanner.multiline_start_line),
                          tostr(current_scanner.multiline_start_column))
               else
                 Message(scan_f_end_of_file);
               exit;
             end;
          end;
      end;


    procedure consume_emptystats;
      begin
         repeat
         until not try_to_consume(_SEMICOLON);
      end;


    { check if a symbol contains the hint directive, and if so gives out a hint
      if required.

      If this code is changed, it's likly that consume_sym_orgid and factor_read_id
      must be changed as well (FK)
    }
    function consume_sym(var srsym:tsym;var srsymtable:TSymtable):boolean;
      var
        t : ttoken;
      begin
        { first check for identifier }
        if current_scanner.token<>_ID then
          begin
            consume(_ID);
            srsym:=generrorsym;
            srsymtable:=nil;
            result:=false;
            exit;
          end;
        searchsym(current_scanner.pattern,srsym,srsymtable);
        { handle unit specification like System.Writeln }
        try_consume_unitsym_no_specialize(srsym,srsymtable,t,[cuf_consume_id],current_scanner.pattern);
        { if nothing found give error and return errorsym }
        if assigned(srsym) then
          check_hints(srsym,srsym.symoptions,srsym.deprecatedmsg)
        else
          begin
            identifier_not_found(current_scanner.orgpattern);
            srsym:=generrorsym;
            srsymtable:=nil;
          end;
        consume(t);
        result:=assigned(srsym);
      end;


    { check if a symbol contains the hint directive, and if so gives out a hint
      if required and returns the id with it's original casing
    }
    function consume_sym_orgid(var srsym:tsym;var srsymtable:TSymtable;var s : string):boolean;
      var
        t : ttoken;
      begin
        { first check for identifier }
        if current_scanner.token<>_ID then
          begin
            consume(_ID);
            srsym:=generrorsym;
            srsymtable:=nil;
            result:=false;
            exit;
          end;
        searchsym(current_scanner.pattern,srsym,srsymtable);
        { handle unit specification like System.Writeln }
        try_consume_unitsym_no_specialize(srsym,srsymtable,t,[cuf_consume_id],current_scanner.pattern);
        { if nothing found give error and return errorsym }
        if assigned(srsym) then
          check_hints(srsym,srsym.symoptions,srsym.deprecatedmsg)
        else
          begin
            identifier_not_found(current_scanner.orgpattern);
            srsym:=generrorsym;
            srsymtable:=nil;
          end;
        s:=current_scanner.orgpattern;
        consume(t);
        result:=assigned(srsym);
      end;


    function try_consume_unitsym(var srsym:tsym;var srsymtable:TSymtable;var tokentoconsume:ttoken;flags:tconsume_unitsym_flags;out is_specialize:boolean;sympattern:TSymStr):boolean;
      var
        hmodule,
        sourcemodule: tmodule;
        ns:ansistring;
        nssym,
        sourcesym:tsym;
        sourcesymtable:TSymtable;
        nsitem : TCmdStrListItem;
        issysinit : boolean;

        procedure consume_namespace;
          begin
            while assigned(srsym) and (srsym.typ=namespacesym) do
              begin
                { we have a namespace. the next identifier should be either a namespace or a unit }
                searchsym_in_module(hmodule,ns+'.'+current_scanner.pattern,srsym,srsymtable);
                if assigned(srsym) and (srsym.typ in [namespacesym,unitsym]) then
                  begin
                    ns:=ns+'.'+current_scanner.pattern;
                    nssym:=srsym;
                    consume(_ID);
                    consume(_POINT);
                  end;
              end;
            { check if there is a hidden unit with this current_scanner.pattern in the namespace }
            if not assigned(srsym) and
               assigned(nssym) and (nssym.typ=namespacesym) and assigned(tnamespacesym(nssym).unitsym) then
              srsym:=tnamespacesym(nssym).unitsym;
          end;

      begin
        result:=false;
        tokentoconsume:=_ID;
        is_specialize:=false;

        if not assigned(srsym) and (current_scanner.pattern<>'') and (namespacelist.count>0) then
          begin
            hmodule:=get_module(current_filepos.moduleindex);
            if not assigned(hmodule) then
              internalerror(2018050301);

            nsitem:=TCmdStrListItem(namespacelist.first);
            while assigned(nsitem) do
              begin
                ns:=upper(nsitem.str)+'.'+sympattern;

                if searchsym_in_module(hmodule,ns,srsym,srsymtable) and
                    (srsym.typ in [unitsym,namespacesym]) then
                  break;

                nsitem:=TCmdStrListItem(nsitem.next);
              end;
          end;

        { Delphi's SysInit is used implicitly by every unit, as System is; the
          one name source asks it for is HInstance, which System declares here }
        issysinit:=(sympattern='SYSINIT') and
          (target_info.system in systems_module_hinstance) and
          (not assigned(srsym) or (srsym.typ=unitsym));
        if issysinit and not assigned(srsym) then
          begin
            hmodule:=get_module(current_filepos.moduleindex);
            if assigned(hmodule) and
               searchsym_in_module(hmodule,'SYSTEM',srsym,srsymtable) and
               (srsym.typ=namespacesym) then
              { a unit System.X in the uses clause hides the unit's own name }
              srsym:=tnamespacesym(srsym).unitsym;
            if not assigned(srsym) or (srsym.typ<>unitsym) then
              begin
                srsym:=nil;
                srsymtable:=nil;
              end;
          end;

        if assigned(srsym) and (srsym.typ in [unitsym,namespacesym]) then
          begin
            if not(srsym.owner.symtabletype in [staticsymtable,globalsymtable]) then
              internalerror(2005011503);
            { only allow unit.symbol access if the name was
              found in the current module
              we can use iscurrentunit because generic specializations does not
              change current_unit variable }
            hmodule:=find_module_from_symtable(srsym.Owner);
            if not Assigned(hmodule) then
              internalerror(2010011201);
            if hmodule.moduleid<>current_filepos.moduleindex then
              begin
                sourcemodule:=get_module(current_filepos.moduleindex);
                if assigned(sourcemodule) and
                   searchsym_in_module(sourcemodule,sympattern,
                     sourcesym,sourcesymtable) and
                   (sourcesym.typ in [unitsym,namespacesym]) then
                  begin
                    srsym:=sourcesym;
                    srsymtable:=sourcesymtable;
                    hmodule:=sourcemodule;
                  end;
              end;
            if hmodule.moduleid=current_filepos.moduleindex then
              begin
                if cuf_consume_id in flags then
                  consume(_ID);
                consume(_POINT);
                if srsym.typ=namespacesym then
                  begin
                    ns:=srsym.name;
                    nssym:=srsym;
                    consume_namespace;
                    if not assigned(srsym) and (namespacelist.count>0) then
                      begin
                        nsitem:=TCmdStrListItem(namespacelist.first);
                        while assigned(nsitem) do
                          begin
                            ns:=upper(nsitem.str)+'.'+nssym.name;

                            if searchsym_in_module(hmodule,ns,srsym,srsymtable) and
                                (srsym.typ in [unitsym,namespacesym]) then
                              begin
                                consume_namespace;
                                break;
                              end;

                            nsitem:=TCmdStrListItem(nsitem.next);
                          end;
                      end;
                    if assigned(srsym) and (srsym.typ<>unitsym) then
                      internalerror(2011082601);
                    if not assigned(srsym) then
                      begin
                        result:=true;
                        srsymtable:=nil;
                        exit;
                      end;
                  end;
                case current_scanner.token of
                  _ID:
                    begin
                      if cuf_check_attr_suffix in flags then
                        begin
                          if searchsym_in_module(tunitsym(srsym).module,current_scanner.pattern+custom_attribute_suffix,srsym,srsymtable) then
                            exit(true);
                        end;
                      { In object Pascal modes the implicit ObjPas unit
                        redefines Integer as LongInt on targets wider than
                        16 bit.  Keep an explicit System.Integer lookup
                        consistent with that language-level type instead of
                        exposing System's bootstrap SmallInt alias. }
                      if issysinit and (current_scanner.pattern='HINSTANCE') then
                        begin
                          srsym:=tsym(systemunit.Find('HINSTANCE'));
                          srsymtable:=systemunit;
                        end
                      else if issysinit and
                         (tmodule(tunitsym(srsym).module).globalsymtable=systemunit) then
                        begin
                          srsym:=nil;
                          srsymtable:=nil;
                        end
                      else if (current_scanner.pattern='INTEGER') and
                         (m_objpas in current_settings.modeswitches) and
                         (tmodule(tunitsym(srsym).module).globalsymtable=systemunit) then
                        begin
                          if voidpointertype.size>2 then
                            srsym:=s32inttype.typesym
                          else
                            srsym:=s16inttype.typesym;
                          srsymtable:=srsym.owner;
                        end
                      { system.char? (char=widechar comes from the implicit
                        uachar/uuchar unit -> override) }
                      else if (current_scanner.pattern='CHAR') and
                         (tmodule(tunitsym(srsym).module).globalsymtable=systemunit) then
                        begin
                          if m_default_unicodestring in current_settings.modeswitches then
                            searchsym_in_module(tunitsym(srsym).module,'WIDECHAR',srsym,srsymtable)
                          else
                            searchsym_in_module(tunitsym(srsym).module,'ANSICHAR',srsym,srsymtable)
                        end
                      else
                        if (cuf_allow_specialize in flags) and (current_scanner.idtoken=_SPECIALIZE) then
                          begin
                            consume(_ID);
                            is_specialize:=true;
                            if current_scanner.token=_ID then
                              begin
                                if (cuf_check_attr_suffix in flags) and
                                    searchsym_in_module(tunitsym(srsym).module,current_scanner.pattern+custom_attribute_suffix,srsym,srsymtable) then
                                  exit(true);
                                searchsym_in_module(tunitsym(srsym).module,current_scanner.pattern,srsym,srsymtable);
                              end;
                          end
                        else
                          searchsym_in_module(tunitsym(srsym).module,current_scanner.pattern,srsym,srsymtable);
                     end;
                  _STRING:
                    begin
                      if cs_compilesystem in current_settings.moduleswitches then
                        Message(parser_e_nostringaliasinsystem);
                      { system.string? }
                      if tmodule(tunitsym(srsym).module).globalsymtable=systemunit then
                        begin
                          if cs_refcountedstrings in current_settings.localswitches then
                            begin
                              if m_default_unicodestring in current_settings.modeswitches then
                                searchsym_in_module(tunitsym(srsym).module,'UNICODESTRING',srsym,srsymtable)
                              else
                                searchsym_in_module(tunitsym(srsym).module,'ANSISTRING',srsym,srsymtable)
                            end
                          else
                            searchsym_in_module(tunitsym(srsym).module,'SHORTSTRING',srsym,srsymtable);
                          tokentoconsume:=_STRING;
                        end;
                    end
                  else
                    ;
                  end;
              end
            else
              begin
                srsym:=nil;
                srsymtable:=nil;
              end;
            result:=true;
          end;
      end;


    function try_consume_unitsym_no_specialize(var srsym:tsym;var srsymtable:TSymtable;var tokentoconsume:ttoken;flags:tconsume_unitsym_flags;sympattern:TSymStr):boolean;
      var
        dummy: Boolean;
      begin
        exclude(flags,cuf_allow_specialize);
        result:=try_consume_unitsym(srsym,srsymtable,tokentoconsume,flags,dummy,sympattern);
      end;

    { a hint directive's message as UTF-8: a literal with non-ASCII text
      (deprecated '한글 메시지') is a wide string token }
    function hintmessage_utf8(w:tcompilerwidestring):ansistring;

      procedure put(b:longword);
        begin
          result:=result+chr(b);
        end;

      var
        i : sizeint;
        c,c2 : longword;
      begin
        result:='';
        i:=0;
        while i<w.len do
          begin
            c:=w.data[i];
            inc(i);
            if (c>=$D800) and (c<=$DBFF) and (i<w.len) then
              begin
                c2:=w.data[i];
                if (c2>=$DC00) and (c2<=$DFFF) then
                  begin
                    c:=$10000+((c-$D800) shl 10)+(c2-$DC00);
                    inc(i);
                  end;
              end;
            if c<$80 then
              put(c)
            else if c<$800 then
              begin
                put($C0 or (c shr 6)); put($80 or (c and $3F));
              end
            else if c<$10000 then
              begin
                put($E0 or (c shr 12)); put($80 or ((c shr 6) and $3F)); put($80 or (c and $3F));
              end
            else
              begin
                put($F0 or (c shr 18)); put($80 or ((c shr 12) and $3F));
                put($80 or ((c shr 6) and $3F)); put($80 or (c and $3F));
              end;
          end;
      end;

    function try_consume_hintdirective(var symopt:tsymoptions; var deprecatedmsg:pshortstring):boolean;
      var
        last_is_deprecated:boolean;
      begin
        try_consume_hintdirective:=false;
        if not(m_hintdirective in current_settings.modeswitches) then
          exit;
        repeat
          last_is_deprecated:=false;
          case current_scanner.idtoken of
            _LIBRARY:
              begin
                if sp_hint_library in symopt then
                  Message1(parser_e_dir_not_allowed,arraytokeninfo[current_scanner.idtoken].str)
                else
                  include(symopt,sp_hint_library);
                try_consume_hintdirective:=true;
              end;
            _DEPRECATED:
              begin
                if sp_hint_deprecated in symopt then
                  Message1(parser_e_dir_not_allowed,arraytokeninfo[current_scanner.idtoken].str)
                else
                  include(symopt,sp_hint_deprecated);
                try_consume_hintdirective:=true;
                last_is_deprecated:=true;
              end;
            _EXPERIMENTAL:
              begin
                if sp_hint_experimental in symopt then
                  Message1(parser_e_dir_not_allowed,arraytokeninfo[current_scanner.idtoken].str)
                else
                  include(symopt,sp_hint_experimental);
                try_consume_hintdirective:=true;
              end;
            _PLATFORM:
              begin
                if sp_hint_platform in symopt then
                  Message1(parser_e_dir_not_allowed,arraytokeninfo[current_scanner.idtoken].str)
                else
                  include(symopt,sp_hint_platform);
                try_consume_hintdirective:=true;
              end;
            _UNIMPLEMENTED:
              begin
                if sp_hint_unimplemented in symopt then
                  Message1(parser_e_dir_not_allowed,arraytokeninfo[current_scanner.idtoken].str)
                else
                  include(symopt,sp_hint_unimplemented);
                try_consume_hintdirective:=true;
              end;
            else
              break;
          end;
          consume(current_scanner.token);
          { handle deprecated message }
          if (current_scanner.token in [_CSTRING,_CCHAR,_CWSTRING,_CWCHAR]) and last_is_deprecated then
            begin
              if not assigned(deprecatedmsg) then
                begin
                  if current_scanner.token=_CSTRING then
                    deprecatedmsg:=stringdup(current_scanner.cstringpattern)
                  else if current_scanner.token in [_CWSTRING,_CWCHAR] then
                    deprecatedmsg:=stringdup(copy(hintmessage_utf8(current_scanner.patternw),1,255))
                  else
                    deprecatedmsg:=stringdup(current_scanner.pattern);
                end;
              consume(current_scanner.token);
              include(symopt,sp_has_deprecated_msg);
            end;
        until false;
      end;

{****************************************************************************
                    JSON diagnostics: what a message is about
****************************************************************************}

    const
      maxcandidates = 5;

    type
      tcandidates = record
        count : longint;
        names : array[0..maxcandidates-1] of TSymStr;
        distances : array[0..maxcandidates-1] of longint;
      end;

    { the edit distance of a and b (insert, delete, change, swap of two neighbours), at most limit+1 }
    function name_distance(const a,b:TSymStr;limit:longint):longint;
      var
        prev2,prev,cur : array of longint;
        i,j,cost,best : longint;
      begin
        if abs(length(a)-length(b))>limit then
          exit(limit+1);
        setlength(prev2,length(b)+1);
        setlength(prev,length(b)+1);
        setlength(cur,length(b)+1);
        for j:=0 to length(b) do
          prev[j]:=j;
        for i:=1 to length(a) do
          begin
            cur[0]:=i;
            best:=cur[0];
            for j:=1 to length(b) do
              begin
                if a[i]=b[j] then cost:=0 else cost:=1;
                cur[j]:=min(min(prev[j]+1,cur[j-1]+1),prev[j-1]+cost);
                if (i>1) and (j>1) and (a[i]=b[j-1]) and (a[i-1]=b[j]) then
                  cur[j]:=min(cur[j],prev2[j-2]+1);
                if cur[j]<best then
                  best:=cur[j];
              end;
            if best>limit then
              exit(limit+1);
            prev2:=copy(prev);
            prev:=copy(cur);
          end;
        result:=prev[length(b)];
      end;

    { the symbols of st whose names are near wanted (upper case) join the candidates, the nearest first }
    procedure add_candidates(st:TSymtable;const wanted:TSymStr;var c:tcandidates);
      var
        i,j,k,d,limit : longint;
        sym : tsym;
        known : boolean;
      begin
        if not assigned(st) then
          exit;
        limit:=length(wanted) div 3;
        if limit<1 then
          limit:=1;
        if limit>3 then
          limit:=3;
        for i:=0 to st.SymList.Count-1 do
          begin
            sym:=tsym(st.SymList[i]);
            if (sym.realname='') or (sym.realname[1]='$') or
               (sp_internal in sym.symoptions) or
               (sym.typ in [unitsym,namespacesym,macrosym,labelsym]) then
              continue;
            d:=name_distance(wanted,sym.name,limit);
            if (d=0) or (d>limit) then
              continue;
            known:=false;
            for j:=0 to c.count-1 do
              if c.names[j]=sym.realname then
                known:=true;
            if known then
              continue;
            { insertion by distance }
            j:=c.count;
            while (j>0) and (c.distances[j-1]>d) do
              dec(j);
            if j>=maxcandidates then
              continue;
            if c.count<maxcandidates then
              inc(c.count);
            for k:=c.count-1 downto j+1 do
              begin
                c.names[k]:=c.names[k-1];
                c.distances[k]:=c.distances[k-1];
              end;
            c.names[j]:=sym.realname;
            c.distances[j]:=d;
          end;
      end;

    function candidates_json(const c:tcandidates):ansistring;
      var
        i : longint;
      begin
        result:=',"candidates":[';
        for i:=0 to c.count-1 do
          begin
            if i>0 then
              result:=result+',';
            result:=result+JsonQuote(c.names[i]);
          end;
        result:=result+']';
      end;

    { verbose.diagnostic_context: "no member" with the type searched and its near members, "identifier not found"
      with the near names in scope (doc/COMPILER_DIAGNOSTICS_JSON.md) }
    function json_diagnostic_context(w:longint;const s1:TMsgStr):ansistring;
      var
        c : tcandidates;
        def : tabstractrecorddef;
        item : psymtablestackitem;
        wanted : TSymStr;
      begin
        result:='';
        c.count:=0;
        wanted:=upper(s1);
        if w=sym_e_id_no_member then
          begin
            def:=last_member_search_def;
            if assigned(def) and is_objectpascal_helper(def) then
              def:=tabstractrecorddef(tobjectdef(def).extendeddef);
            result:=',"symbol":'+JsonQuote(s1);
            if assigned(def) and (def.typ in [objectdef,recorddef]) then
              begin
                result:=result+',"type":'+JsonQuote(def.typename);
                while assigned(def) do
                  begin
                    add_candidates(def.symtable,wanted,c);
                    if def.typ=objectdef then
                      def:=tobjectdef(def).childof
                    else
                      def:=nil;
                  end;
                result:=result+candidates_json(c);
              end;
          end
        else if w=sym_e_id_not_found then
          begin
            result:=',"symbol":'+JsonQuote(s1);
            if assigned(symtablestack) then
              begin
                item:=symtablestack.stack;
                while assigned(item) do
                  begin
                    add_candidates(item^.symtable,wanted,c);
                    item:=item^.next;
                  end;
              end;
            result:=result+candidates_json(c);
          end;
      end;


initialization
  diagnostic_context:=@json_diagnostic_context;
end.
