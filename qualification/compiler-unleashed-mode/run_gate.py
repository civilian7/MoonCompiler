"""Check mode marker macros, single-character resourcestrings and the UTF-8
source default of unleashed mode."""

import argparse
import os
from pathlib import Path
import shutil
import subprocess
import sys

HERE = Path(__file__).resolve().parent

# id, program source, extra compiler options, expected output lines[,
# texts the compile log must contain (warnings, hints)]; expected None: the
# compiler must refuse it with those texts
CASES = [
    # A unit with its own $MODE must not change the mode markers of the
    # modules compiled after it.
    ('marker-cmdline-unleashed', 'marker_cmdline.pas', ['-Munleashed'],
     ['unit=delphi', 'program=unleashed']),
    ('marker-cmdline-objfpc', 'marker_cmdline.pas', ['-Mobjfpc'],
     ['unit=delphi', 'program=objfpc']),
    ('marker-directive-delphi', 'marker_directive.pas', [],
     ['unit=unleashed', 'program=delphi']),
    # One character outside ASCII is a WideChar constant.
    ('resourcestring-single-char', 'resstr_single_char.pas', [],
     ['1 50696', '1 233', '1 89', '2 50696 50836']),
    # The same with the code page given explicitly, independent of the
    # unleashed UTF-8 default below.
    ('resourcestring-single-char-fc', 'resstr_single_char.pas', ['-FcUTF8'],
     ['1 50696', '1 233', '1 89', '2 50696 50836']),
    # Unleashed reads a source without BOM or -Fc as UTF-8.
    ('utf8-unleashed-default', 'utf8_unleashed.pas', [],
     ['2 54620 44544']),
    # An interpolated string with arguments is a `string`, not an AnsiString.
    ('interpolated-string-unicode', 'interp_unicode.pas', [],
     ['10 44148 46']),
    # An if / case expression of string constants is a `string`.
    ('statement-expression-string', 'stmtexpr_string.pas', [],
     ['2 54620 300 2 45208']),
    # Auto-property initializers run in a class without a constructor.
    ('auto-property-no-constructor', 'autoprop_noctor.pas', [],
     ['800 group 800']),
    # A Delphi multi-line string whose lines end in a quote.
    ('multiline-string-quotes', 'multiline_quotes.pas', [],
     ["line 'two'/  it''s"]),
    # A Delphi multi-line string with non-ASCII text.
    ('multiline-string-unicode', 'multiline_unicode.pas', [],
     ['16 54620 32']),
    # An anonymous function inside a generic method specializes a generic.
    ('anonymous-function-in-generic', 'anon_in_generic.pas', [],
     ['2 0']),
    # Generic methods of a class from another unit specialized here: a
    # specialized class's method taken as a TProc, an anonymous function.
    ('generic-method-other-unit', 'generic_other_unit.pas', [],
     ['method anonymous 14']),
    # Fail is an ordinary name in unleashed constructors.
    ('fail-is-an-identifier', 'fail_identifier.pas', [],
     ['bad 1']),
    # "inherited;" in a message handler reaches a private handler in another unit.
    ('message-inherited-private', 'msg_inherited_private.pas', [],
     ['10']),
    # An array literal mixing an integer and a real keeps the real.
    ('array-literal-mixed', 'array_literal_mixed.pas', [],
     ['2.5 3.14 3']),
    # An Integer expression picks the Integer overload over Single (Delphi ranking).
    ('overload-integer-expression', 'overload_int_expr.pas', [],
     ['10 18 22']),
    # An inline variable inferred from an anonymous function can be called.
    ('anonymous-function-inferred-call', 'anon_inferred_call.pas', [],
     ['TRUE 42']),
    # An anonymous method picks the overload with the identical signature.
    ('anonymous-overload-exact', 'anon_overload_exact.pas', [],
     ['index 7']),
    # inherited in a class helper binds statically to the helped class.
    ('helper-inherited-static', 'helper_inherited_static.pas', [],
     ['leaf helper base 1']),
    # A field hides a visible ancestor field; const implements constref.
    ('field-hides-parent', 'field_hides_parent.pas', [],
     ['leaf 7 66']),
    # for var inside with; for var over string literals gives strings.
    ('with-for-var', 'with_for_var.pas', [],
     ['6 9']),
    # The same with UTF-8 source literals (wide string constants).
    ('with-for-var-utf8', 'with_for_var.pas', ['-FcUTF8'],
     ['6 9']),
    # A set cast to an integer of another size and back (Byte(Font.Style)).
    ('set-byte-cast', 'set_byte_cast.pas', [],
     ['5 TRUE FALSE TRUE']),
    # not (A > B) with a NaN is true: no turning it into A <= B.
    ('delphi-local-resourcestring-unleashed', 'delphi_local_resstr.pas', ['-Munleashed'],
     ['local a given']),
    ('cmdline-windows-rules', 'cmdline_windows_rules.pas', [],
     ['arguments 0']),
    ('not-float-nan', 'not_float_nan.pas', [],
     ['TRUE TRUE TRUE TRUE TRUE FALSE TRUE FALSE TRUE']),
    ('not-float-nan-o3', 'not_float_nan.pas', ['-O3'],
     ['TRUE TRUE TRUE TRUE TRUE FALSE TRUE FALSE TRUE']),
    # Helpers: an earlier helper's default property; two helpers with one name;
    # an earlier helper Delphi would not see.
    ('helper-multi-default', 'helper_multi_default.pas', [],
     ['item3 two']),
    ('helper-ambiguous', 'helper_ambiguous.pas', ['-vw'],
     ['second'], ['both provide']),
    ('helper-delphi-difference', 'helper_delphi_diff.pas', ['-vw'],
     ['old-helper'], ['Delphi would use']),
    # Delphi's type compatibility: pointer and class, dynamic array to Pointer.
    ('pointer-class', 'pointer_class.pas', [],
     ['TRUE TRUE 7']),
    # Delphi's compare options (natural digit order, ignore case).
    ('compare-options', 'compare_options.pas', [],
     ['-1 1 0']),
    # A method implementation without the declaration's parameter list.
    ('short-implementation-header', 'short_impl_header.pas', [],
     ['4 TRUE']),
    # X.(T).Member: a named helper's member, or the class's past a helper.
    ('helper-qualified', 'helper_qualified.pas', [],
     ['base helperA tagA tagB child']),
    # Delphi's TList.RemoveItem/IndexOfItem/ExtractItem with TList.TDirection.
    ('list-direction', 'list_direction.pas', [],
     ['2 2 TRUE 1']),
    # Chr gives a WideChar Char with unicode strings, as Delphi's.
    ('chr-widechar', 'chr_widechar.pas', [],
     ['2 TRUE TRUE']),
    # Delphi's public TWriter.WriteProperties.
    ('writer-properties', 'writer_properties.pas', [],
     ['TRUE']),
    # Delphi's [..] typed dynamic-array constant (FPC's (..) still works).
    ('dynarray-const-brackets', 'dynarray_const_brackets.pas', [],
     ['3 WHERE 2 0']),
    # An inline constant of a managed type with a run-time value: its implicit
    # initialization and finalization are no assignments to it (4032).
    ('inline-const-managed', 'inline_const_managed.pas', [],
     ['aa aa 2 5 0 bbbb cc TRUE', 'aa aa 2 7 0 bbbb cc TRUE', 'dd 2']),
    # ... and an assignment to one is still refused.
    ('inline-const-managed-assign', 'inline_const_managed.pas', ['-dASSIGN'],
     None, ["Can't assign values to const variable"]),
    # Routines nested in an anonymous function reach what it captures (they read
    # the frame of the routine around it, which is gone).
    ('nested-in-anonymous', 'nested_in_anonymous.pas', [],
     ['5 15 2', '2103 2 tx!', '3104 1 tx!', '28', '11201121', '63', '66', '102', '514', '7']),
    # Delphi's enum and set packing (and System.UITypes' one-byte TFontStyles).
    ('delphi-packing', 'delphi_packing.pas', [],
     ['1 1 1 3 2']),
    # A function's name in an expression of its body is a call, as in Delphi.
    ('function-name-call', 'function_name_call.pas', [],
     ['TRUE FALSE']),
    # A generic method returning its record specialized with its own type parameter.
    ('generic-method-own-param', 'generic_method_own_param.pas', [],
     ['child root TDataModule']),
    # Delphi's x64 assembler: an unbased global is RIP-relative.
    ('asm-rip-relative', 'asm_rip_relative.pas', [],
     ['50']),
    # TArray<...> after a generic method with Generics.Collections in scope.
    ('generic-method-then-tarray', 'generic_method_tarray.pas', [],
     ['3 7 2']),
    # Delphi mode keeps the historical ISO-8859-1 default.
    ('utf8-delphi-control', 'utf8_delphi_control.pas', [],
     ['6']),
    # An inline variable from a Word / Byte value keeps the type; a small constant is an Integer.
    ('inline-var-small-int', 'inline_var_small_int.pas', [],
     ['5 1 90000']),
    # An inline variable in a try body, finally / except part or case else is scoped to that part.
    ('inline-var-try-scope', 'inline_var_try_scope.pas', [],
     ['try finally second except else']),
    # Delphi x64 asm directives .NOFRAME, .PUSHNV and .SAVENV in unleashed mode.
    ('asm-noframe-pushnv', 'asm_noframe_pushnv.pas', [],
     ['42 5777 39']),
    # $ALIGN ON and $A+ are Delphi's $A8 (a C header's pointer after a 4-byte field at offset 8).
    ('align-on-delphi', 'align_on_delphi.pas', [],
     ['16 8 16 8 12']),
    # System.Error goes through ErrorProc (SysUtils raises ERangeError) instead of halting.
    ('system-error-errorproc', 'system_error_errorproc.pas', [],
     ['ERangeError']),
    # Call arguments are evaluated from left to right, as in Delphi.
    ('arg-order-left-to-right', 'arg_order_left_to_right.pas', [],
     ['ab 1/20 1x23y4 1234']),
    # ... in code written in unleashed mode: a Delphi-mode generic specialized there keeps its order.
    ('arg-order-generic-mode', 'arg_order_generic_mode.pas', [],
     ['71']),
    # An ASCII character literal picks the WideChar overload, as in Delphi; -Sew makes warning 4104 fail it.
    ('char-literal-widechar', 'char_literal_widechar.pas', ['-Sew'],
     ['000 2 ,;']),
    # A Currency next to a real operand: computed in double on the scaled value and rounded to four
    # decimals only when stored, as Delphi does (C * 0.03545 rounded the rate to 0.0355 first). The
    # program holds Delphi 13 Win64's values; the folded forms give what the run-time forms give.
    ('currency-real-mix', 'currency_real_mix.pas', [],
     ['fails 0']),
    ('currency-real-mix-o1', 'currency_real_mix.pas', ['-O1'],
     ['fails 0']),
    ('currency-real-mix-o2', 'currency_real_mix.pas', ['-O2'],
     ['fails 0']),
    ('currency-real-mix-o3', 'currency_real_mix.pas', ['-O3'],
     ['fails 0']),
    # Currency / integer stays unrounded until it is stored ((C / 3) * 3 is C, a Double takes all
    # the digits), Currency / Currency is a real number; stored in a Currency both are the exact
    # quotient. Delphi 13 Win64's values.
    ('currency-quotient', 'currency_quotient.pas', [],
     ['fails 0']),
    ('currency-quotient-o1', 'currency_quotient.pas', ['-O1'],
     ['fails 0']),
    ('currency-quotient-o2', 'currency_quotient.pas', ['-O2'],
     ['fails 0']),
    ('currency-quotient-o3', 'currency_quotient.pas', ['-O3'],
     ['fails 0']),
    # "O is TFoo and B" is "(O is TFoo) and B": a type on the right of "is" ends the test.
    # Delphi 13 Win64's values; parenthesized tests keep their meaning.
    ('is-type-operand', 'is_type_operand.pas', [],
     ['fails 0']),
    # ... and only a type: with a class reference variable "and" still belongs to the operand,
    # which is an error, as in Delphi.
    ('is-class-ref-operand', 'is_class_ref_operand.pas', [], None,
     ['Operator is not overloaded: "Class Of TObject" and "Boolean"']),
    # A bracket list in a for-in loop is an array: every value in its order, none cut to the 0..255
    # of a set; a list with a range is a set; lists in the list are dynamic arrays. Delphi 13 Win64's
    # output, in unleashed and in Delphi mode.
    ('forin-literal', 'forin_literal.pas', ['-Munleashed', '-FcUTF8'],
     ['tests 154 fails 0']),
    ('forin-literal-o3', 'forin_literal.pas', ['-Munleashed', '-FcUTF8', '-O3'],
     ['tests 154 fails 0']),
    ('forin-literal-delphi', 'forin_literal.pas',
     ['-Mdelphiunicode', '-Minlinevars', '-Manonymousfunctions', '-Mfunctionreferences', '-FcUTF8'],
     ['tests 154 fails 0']),
    # One character outside ASCII as an AnsiString initial value is stored like two of them are.
    ('ansi-const-single-char', 'ansi_const_single_char.pas', ['-Munleashed', '-FcUTF8'],
     ['65001:C3A9 65001:62 65001:C3A978 65001:EAB080',
      '65001:C3A9 65001:EAB080 65001:C3A9 65001:C3A9 65001:EAB080',
      '65001:C3A9 65001:EAB080 65001:C3A9', '1 233']),
    # ... and a code page the compiler has no table for is an error (it was an access violation).
    ('ansi-const-unknown-codepage', 'ansi_const_single_char.pas',
     ['-Munleashed', '-FcUTF8', '-dUNKNOWN_CODEPAGE'], None, ['Unknown codepage "949"']),
    # A routine nested in an anonymous function reads the const record parameters of the function
    # (internal error 200409241 with register variables).
    ('nested-param-in-anonymous', 'nested_param_in_anonymous.pas', [],
     ['697 32', '3904 32', '612 32', '620', '2', '3', '3 2 1']),
    ('nested-param-in-anonymous-o2', 'nested_param_in_anonymous.pas', ['-O2'],
     ['697 32', '3904 32', '612 32', '620', '2', '3', '3 2 1']),
    ('nested-param-in-anonymous-o3', 'nested_param_in_anonymous.pas', ['-O3'],
     ['697 32', '3904 32', '612 32', '620', '2', '3', '3 2 1']),
    # An if expression of bracket lists is a set where a set is asked for.
    ('if-expression-set', 'if_expression_set.pas', [],
     ['1;', ';', '2 3;', '2 3;', '1;', '1;', '2;', '2;', 'set 1;', '1 3;', '3;', 'TRUE FALSE TRUE', '1;', '1 2', '1 3;', ';', '0 1 2;', '0;', '2 3;', '2;', '1 3;', '0;', '1 2;', '3;', '2 3;', '2 700', '2 2']),
    ('if-expression-set-o3', 'if_expression_set.pas', ['-O3'],
     ['1;', ';', '2 3;', '2 3;', '1;', '1;', '2;', '2;', 'set 1;', '1 3;', '3;', 'TRUE FALSE TRUE', '1;', '1 2', '1 3;', ';', '0 1 2;', '0;', '2 3;', '2;', '1 3;', '0;', '1 2;', '3;', '2 3;', '2 700', '2 2']),
    # The number type of an if, case, match or try expression holds every value of its branches, whatever their
    # order; a warning would fail the build.
    ('branch-number-type', 'branch_number_type.pas', ['-Sew'],
     ['Currency Currency Currency Currency Currency Currency Currency Currency', 'Currency Currency Currency Currency Currency Currency Currency Currency', 'Double Double Double Double Double Single Single Double Double Integer Int64 UInt64', 'Currency Currency Currency Currency Currency Currency Currency Currency', 'Currency Currency Currency Currency Currency Currency Currency Currency', 'Double Double Double Double Double Single Single Double Double Integer Int64 UInt64', '12.3456 922337203685477.5807 7 922337203685477.5807 -922337203685477.5807 12.3456 922337203685477.5807 12.3456', '12.3456 Currency 12.3456 13.3456 TRUE 12.3456 12.3456', '12.3456 5 12.3456 0 12 12.3456 12.3456000', '0 1000 922337203685477.5807 7 4000000000 -922337203685477 0 0', '1000 Currency 0.0000 2 FALSE 0 2', '7 5 12.3456 0 12.3456 900719925474 0.1234567']),
    ('branch-number-type-o3', 'branch_number_type.pas', ['-O3'],
     ['Currency Currency Currency Currency Currency Currency Currency Currency', 'Currency Currency Currency Currency Currency Currency Currency Currency', 'Double Double Double Double Double Single Single Double Double Integer Int64 UInt64', 'Currency Currency Currency Currency Currency Currency Currency Currency', 'Currency Currency Currency Currency Currency Currency Currency Currency', 'Double Double Double Double Double Single Single Double Double Integer Int64 UInt64', '12.3456 922337203685477.5807 7 922337203685477.5807 -922337203685477.5807 12.3456 922337203685477.5807 12.3456', '12.3456 Currency 12.3456 13.3456 TRUE 12.3456 12.3456', '12.3456 5 12.3456 0 12 12.3456 12.3456000', '0 1000 922337203685477.5807 7 4000000000 -922337203685477 0 0', '1000 Currency 0.0000 2 FALSE 0 2', '7 5 12.3456 0 12.3456 900719925474 0.1234567']),
    # Number types without such a type: combined before, with a warning now, one per line.
    ('branch-number-loss', 'branch_number_loss.pas', [],
     ['16777216', '5.0000', '0.1235', '5', '6', '12.3456', '12.3456', '0.1235', '12.3456', '0.5000', '9007199254740992', '12.3456'],
     ['"Int64" value in an expression of type "Double", which does not hold every "Int64" value', *[f'branch_number_loss.pas({line},' for line in range(13, 25)]]),
    # Refused: Int64, UInt64 and Comp in front of Currency, and a number next to a value of another kind.
    ('branch-number-reject', 'branch_number_reject.pas', [], None,
     ['"Int64" and "Currency" in one expression: a "Currency" does not hold every "Int64" value',
      *[f'branch_number_reject.pas({line},' for line in range(15, 39)]]),
    # nil in front of an interface, a dynamic array, a function reference...: their type, counted, not a Pointer.
    ('branch-nil-type', 'branch_nil_type.pas', [],
     ['1 2 3 4 5 6 0', '7 8 9 10 11 12 0', '79 13 14 hello hello TBase 7 70000', 'TRUE TRUE TRUE 8', '0']),
    ('branch-nil-type-o3', 'branch_nil_type.pas', ['-O3'],
     ['1 2 3 4 5 6 0', '7 8 9 10 11 12 0', '79 13 14 hello hello TBase 7 70000', 'TRUE TRUE TRUE 8', '0']),
    # match, lock, trylock, defer and autofree as names next to the keywords.
    ('soft-keyword-name', 'soft_keyword_name.pas', [],
     ['A two three three 18 17  9', '31 3', 'NNN fourN 4N 40N  4', 'NNN eightNN 8NN 80N  8', 'big locked tried deferred', 'three eight >2 3 1..5 61 five 1', 'ML2T3L4MMM two 14 13 1 2', '6TRUE~ end']),
    # The name and the keyword are both possible, or neither is.
    ('soft-keyword-reject', 'soft_keyword_reject.pas', [], None,
     ['soft_keyword_reject.pas(28,3) Error: "defer" can be', 'soft_keyword_reject.pas(29,8) Error: "autofree" can be', 'soft_keyword_reject.pas(37,3) Error: Identifier not found "match"', 'soft_keyword_reject.pas(38,3) Error: Identifier not found "lock"', 'soft_keyword_reject.pas(39,8) Error: Identifier not found "match"']),
    # Values that are routines, methods, anonymous functions or nil.
    ('branch-procvar', 'branch_procvar.pas', [],
     ['11 11 11 11 -1 11 21 21 11', '102 102 -1 202 202 102 102', '11 1001 -1 8 -1', '7 8 7', '21 21 21 21 21 -1 -1 11 11', '202 202 202 -1 102 202 102', '202 -4989 9 21 21', '8 8 8']),
    ('branch-procvar-o3', 'branch_procvar.pas', ['-O3'],
     ['11 11 11 11 -1 11 21 21 11', '102 102 -1 202 202 102 102', '11 1001 -1 8 -1', '7 8 7', '21 21 21 21 21 -1 -1 11 11', '202 202 202 -1 102 202 102', '202 -4989 9 21 21', '8 8 8']),
    ('branch-procvar-reject', 'branch_procvar_reject.pas', [], None,
     ['branch_procvar_reject.pas(36,31) Error: Incompatible types', 'branch_procvar_reject.pas(37,22) Error: Incompatible types', 'branch_procvar_reject.pas(38,8) Error: Incompatible types: got "Pointer"', 'branch_procvar_reject.pas(39,8) Error: Incompatible types: got "Pointer"', 'branch_procvar_reject.pas(40,30) Error: Incompatible types', 'branch_procvar_reject.pas(41,22) Error: Invalid assignment, procedures return no value']),
    # var F: function(A: Integer): Integer := ... inside a statement.
    ('inline-procvar-type', 'inline_procvar_type.pas', [],
     ['1x', '2x', '1x 4 6 7 8 6 hello 5 6 7 8 8']),
    # A name in a with statement and in a helper's method is the one after a point (several helpers)
    ('helper-with-scope', 'helper_with_scope.pas', [], [
        'record: place-first integer 14 integer 14 ok',
        'record, anonymous: place-first integer 14 ok',
        'class: first-parent first-parent base-first base-second ok',
        'property: integer 3 integer 5 integer 2 ok',
        'anonymous: first-parent integer 3 ok',
        'two targets: place-first first-parent integer 3 integer 14 ok',
        'nested: base-first integer 3 integer 14 ok',
        'ancestor: base-first single integer 5 ok',
        'class reference: first-parent made ok',
        'class method: base-first integer 5 base-second ok',
        'descendant method: base-first integer 3 first-parent ok',
        'ancestor helper method: base-first integer 5 ok',
        'helper with a parent: first-parent integer 3 base-first ok',
        'helper method: first-parent integer 3 integer 5 ok',
        'helper with self: first-parent integer 3 ok',
        'record helper method: place-first integer 14 ok',
        'integer-first integer-first',
    ]),
    # The overload that takes one character, in ASCII and outside it, in a literal, a constant and a variable.
    ('char-overload', 'char_overload.pas', [], [
        'string=D55C string=D55C string=D55C string=D55C string=D83DDE00 string=006F string=006F0062 string=D55C',
        'string=D55C string=D55CAE00 string=006F',
        'pwide=D55C pwide=D55C pwide=D55C pwide=D83DDE00 pwide=006F pwide=006F0062',
        'pwide=D55C pwide=D55C pwide=D55CAE00 pwide=006F',
        'string=D55C string=D55C string=D55C ansichar=006F string=D55C',
        'ansichar=006F',
        'variant=D55C variant=D55CAE00 variant=006F variant=D55C',
        'variant=D55C ansichar=006F variant=D55C',
        'char=D55C string=D55C char=006F char=D55C',
        'widestring=D55C widestring=D55CAE00 widestring=006F',
        'ansi= open=D55C',
        'pwide=D55C pwide=D55C pwide=006F',
    ]),
    ('char-overload-o3', 'char_overload.pas', ['-O3'], [
        'string=D55C string=D55C string=D55C string=D55C string=D83DDE00 string=006F string=006F0062 string=D55C',
        'string=D55C string=D55CAE00 string=006F',
        'pwide=D55C pwide=D55C pwide=D55C pwide=D83DDE00 pwide=006F pwide=006F0062',
        'pwide=D55C pwide=D55C pwide=D55CAE00 pwide=006F',
        'string=D55C string=D55C string=D55C ansichar=006F string=D55C',
        'ansichar=006F',
        'variant=D55C variant=D55CAE00 variant=006F variant=D55C',
        'variant=D55C ansichar=006F variant=D55C',
        'char=D55C string=D55C char=006F char=D55C',
        'widestring=D55C widestring=D55CAE00 widestring=006F',
        'ansi= open=D55C',
        'pwide=D55C pwide=D55C pwide=006F',
    ]),
    # A generic that names itself for another type, and generics that name each other.
    ('generic-self-type', 'generic_self_type.pas', [], [
        '70000 200 1',
        'z9 65535 -5 far',
        '5k',
        '77 16 TRUE',
        'An b 65534 1',
        '12xss',
    ]),
    ('generic-self-type-unit', 'generic_self_type_unit.pas', [], [
        '65535 5 300 1',
        '4 11',
    ]),
    # Specializations that grow without end, in a declaration and in a body.
    ('generic-self-type-reject', 'generic_self_type_reject.pas', [], None, [
        'generic_self_type_reject.pas(8,18) Error: Type parameters of specializations of generics cannot reference',
        'generic_self_type_reject.pas(18,14) Error: Type parameters of specializations of generics cannot reference',
    ]),
    ('generic-self-body-reject', 'generic_self_body_reject.pas', [], None, [
        'generic_self_body_reject.pas(26,8) Error: Type parameters of specializations of generics cannot reference',
        'generic_self_body_reject.pas(32,24) Error: Type parameters of specializations of generics cannot reference',
    ]),
    # A class as a type argument of its own parent.
    ('generic-parent-self', 'generic_parent_self.pas', [], [
        '37 10',
        'o5',
        '4f',
        '85',
        'unit9 TPlainItem',
        '61z0',
        'TRUEFALSE',
    ]),
    ('generic-parent-self-reject', 'generic_parent_self_reject.pas', [], None, [
        'generic_parent_self_reject.pas(15,29) Error: Forward declaration of class',
        'generic_parent_self_reject.pas(19,34) Error: Type parameters of specializations of generics cannot reference',
        'generic_parent_self_reject.pas(23,33) Error: Record type expected',
    ]),
    # Pointers in the fields of generic types.
    ('generic-pointer-field', 'generic_pointer_field.pas', [], [
        '22 22 b700a32',
        '43 9222',
        'cddc',
        '2l12',
    ]),
    # ClassName of a generic that was first specialized as a parent.
    ('generic-class-name', 'generic_class_name.pas', [], [
        'TBase<System.Byte> TBase<System.Byte> TBase<System.Int64>',
        'TChild<System.Byte> TBase<System.Word>',
        'TMixed<generic_class_name.TBase<System.Byte>,generic_class_name.TBase<System.Word>> TOuter<System.Byte>',
        'TBox<generic_class_name.TBase<System.Word>> TRUE',
    ]),
    # The constructor constraint together with others.
    ('generic-constructor-constraint', 'generic_constructor_constraint.pas', [], [
        '42 42 43 42 42',
        'TBase TInterfacedObject',
        '5 TRUE',
    ]),
    ('generic-constructor-constraint-reject', 'generic_constructor_constraint_reject.pas', [], None, [
        'generic_constructor_constraint_reject.pas(14,20) Error: Illegal expression',
        'generic_constructor_constraint_reject.pas(16,21) Error: Illegal expression',
        'generic_constructor_constraint_reject.pas(18,23) Error: Illegal expression',
        'generic_constructor_constraint_reject.pas(26,13) Error: Type parameter "T" must have one public parameterless constructor',
        'generic_constructor_constraint_reject.pas(27,13) Error: Type parameter "T" must have one public parameterless constructor',
        'generic_constructor_constraint_reject.pas(28,13) Error: Class type expected',
    ]),
    # A specialization as an operand.
    ('generic-operand', 'generic_operand.pas', [], [
        'TRUE TRUE TRUE FALSE FALSE TRUE',
        'FALSE TRUE TRUE TRUE TRUE',
        '-4 4 -5 20 13 12 21',
    ]),
    # Enums, sets and tuples declared in a generic.
    ('generic-nested-enum', 'generic_nested_enum.pas', [], [
        'blue green TRUE FALSE 4 9 q 1 7 sky',
        '123w8 0 7 FALSE',
        '2 1 TRUE',
        '2 TRUE TRUE 2 TRUE 1',
    ]),
    ('generic-nested-enum-reject', 'generic_nested_enum_reject.pas', [], None, [
        'generic_nested_enum_reject.pas(29,8) Error: Incompatible types',
        'generic_nested_enum_reject.pas(30,22) Error: Identifier idents no member "One"',
        'generic_nested_enum_reject.pas(31,14) Error: Incompatible types',
        'generic_nested_enum_reject.pas(32,14) Error: Incompatible types',
    ]),
    # A generic method called by another method of its generic class.
    ('generic-method-self-call', 'generic_method_self_call.pas', [], [
        '101 808 404',
    ]),
    # Generics declared in generics.
    ('generic-nested-generic', 'generic_nested_generic.pas', [], [
        '05nodesub+node30xyy208 404 104',
        'q884 18 6 1110',
        'sub+nodeTRUE1 B',
        '408 105 809',
    ]),
    ('generic-nested-generic-units', 'generic_nested_generic_units.pas', [], [
        '22 11 55 5',
        '5 1.5 <base8>',
        '8<dig><base2>c7',
        'made12bagged6<base8>',
        'kk<base8>TRUE',
        'TItem',
        '2211 21',
    ]),
    ('generic-nested-generic-reject', 'generic_nested_generic_reject.pas', [], None, [
        'generic_nested_generic_reject.pas(22,25) Error: Class type expected, but got "Byte"',
        'generic_nested_generic_reject.pas(25,8) Error: Incompatible types',
    ]),
    # Records with class vars: values, and what walks their fields.
    ('static-field-value', 'static_field_value.pas', [], [
        '8 24 8 16 16',
        'FALSE TRUE FALSE TRUE TRUE TRUE',
        'a5 5 a7a6 100 4',
        '7',
        '45 a8',
        '66 none0',
        'l2l1l0',
        '11 TRUE 16',
        'w9',
        '9',
    ]),
    ('static-field-value-o3', 'static_field_value.pas', ['-O3'], [
        '8 24 8 16 16',
        'FALSE TRUE FALSE TRUE TRUE TRUE',
        'a5 5 a7a6 100 4',
        '7',
        '45 a8',
        '66 none0',
        'l2l1l0',
        '11 TRUE 16',
        'w9',
        '9',
    ]),
    ('static-field-access', 'static_field_access.pas', [], [
        '10 11 12',
        '22 21 20',
        '123 456 77',
        '488 199',
        'last first',
        '123 99 8',
        '5.0 5.0 5.0',
    ]),
    ('static-field-access-o3', 'static_field_access.pas', ['-O3'], [
        '10 11 12',
        '22 21 20',
        '123 456 77',
        '488 199',
        'last first',
        '123 99 8',
        '5.0 5.0 5.0',
    ]),
    ('static-field-reject', 'static_field_reject.pas', [], None, [
        'static_field_reject.pas(20,15) Error: A record with a flexible array member must have at least one other field',
        'static_field_reject.pas(23,8) Error: Record with flexible array member "TBuffer" cannot be embedded in another type',
        'static_field_reject.pas(29,40) Error: Illegal symbol for property access',
        "static_field_reject.pas(34,53) Error: This symbol isn't allowed as storage symbol",
        'static_field_reject.pas(39,19) Error: Unsupported symbol type for operand',
        'static_field_reject.pas(43,32) Error: Identifier idents no member "Count"',
        'static_field_reject.pas(47,39) Error: Unknown record field identifier "Count"',
    ]),
    # The RTTI flag ifHasGuid of interfaces with and without a GUID of their own.
    ('interface-guid-flag', 'intf_guid_flag.pas', [],
     ['INone FALSE', 'IOwn TRUE', 'IKid FALSE', 'TRef FALSE', 'IGen FALSE', 'IGenOwn TRUE', 'IInterface TRUE']),
    # The body of a generic method of a generic type names that type with the method's own parameter.
    ('generic-method-own-type-body', 'generic_method_own_type_body.pas', [],
     ['root/leaf TLeaf', 'root/item TItem', 'root', 'root/leaf!', 'TRUE root', 'root/leaf! TRUE']),
    # Constant expressions of Currency constants in declarations and in code.
    ('currency-const', 'currency_const.pas', [],
     ['0.035450000000 1.500000000000 5.000000000000 5.000000000000', '0.333333333333 0.333333333333 1.0000', '6.0000 6.0000 2.2500 -1.5000 2.500000000000', '1.2500 1.250000000000 7.0000 3.5000 21.0000', '6.0000 1.500000000000', '6.0000 6.0000 1.500000000000 -2.5000 7.0000', '2.8956 -2.8956', '36.0000 3.5000', 'FALSE TRUE 6']),
    ('currency-const-o3', 'currency_const.pas', ['-O3'],
     ['0.035450000000 1.500000000000 5.000000000000 5.000000000000', '0.333333333333 0.333333333333 1.0000', '6.0000 6.0000 2.2500 -1.5000 2.500000000000', '1.2500 1.250000000000 7.0000 3.5000 21.0000', '6.0000 1.500000000000', '6.0000 6.0000 1.500000000000 -2.5000 7.0000', '2.8956 -2.8956', '36.0000 3.5000', 'FALSE TRUE 6']),
]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--compiler', type=Path, required=True)
    parser.add_argument('--config', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=False)
    flags = 0x08000000 if os.name == 'nt' else 0
    failures = []

    for case_id, source, options, expected, *rest in CASES:
        must_log = rest[0] if rest else []
        work = output / case_id
        work.mkdir()
        for unit in HERE.glob('*.pas'):
            shutil.copy2(unit, work / unit.name)
        command = [str(args.compiler.resolve()), '-n', '@' + str(args.config.resolve()),
                   *options, '-FU' + str(work), '-FE' + str(work), '-Fu' + str(work),
                   str(work / source)]
        compiled = subprocess.run(command, cwd=work, capture_output=True, timeout=120,
                                  creationflags=flags)
        log = (compiled.stdout + compiled.stderr).decode(errors='replace')
        (work / 'compile.log').write_text(log, encoding='utf-8')
        if expected is None:
            missing = [text for text in must_log if text not in log]
            if compiled.returncode == 0 or missing:
                failures.append(f'{case_id}: compiled, or its log lacks {missing} (see {work / "compile.log"})')
            else:
                print(f'PASS {case_id}')
            continue
        if compiled.returncode != 0:
            failures.append(f'{case_id}: does not compile (see {work / "compile.log"})')
            continue
        missing = [text for text in must_log if text not in log]
        if missing:
            failures.append(f'{case_id}: compile log lacks {missing} (see {work / "compile.log"})')
            continue
        exe = work / Path(source).stem
        if os.name == 'nt':
            exe = exe.with_suffix('.exe')
        ran = subprocess.run([str(exe)], cwd=work, capture_output=True, timeout=60,
                             creationflags=flags)
        got = [line.strip() for line in ran.stdout.decode(errors='replace').splitlines()
               if line.strip()]
        (work / 'run.log').write_text('\n'.join(got) + '\n', encoding='utf-8')
        if ran.returncode != 0 or got != expected:
            failures.append(f'{case_id}: exit {ran.returncode}, output {got}, expected {expected}')
        else:
            print(f'PASS {case_id}')

    for failure in failures:
        print('FAIL ' + failure)
    print(f'UNLEASHED_MODE_GATE {"FAIL" if failures else "OK"} '
          f'cases={len(CASES)} failures={len(failures)}')
    return 1 if failures else 0


if __name__ == '__main__':
    sys.exit(main())
