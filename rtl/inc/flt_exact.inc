{
    This file is part of the Free Pascal run time library.

    Correctly rounded conversion between a Double and its decimal text, for
    FLT_CORE.INC on 64-bit processors. FLT_CONV.INC includes it; it should not
    be used directly.

    See the file COPYING.FPC, included in this distribution,
    for details about the copyright.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.

 ****************************************************************************

  Reading: the product of the first 19 digits with a 128-bit power of five
  (Daniel Lemire, Number Parsing at a Gigabyte per Second, 2021, algorithm 1,
  after Michael Eisel); what 19 digits do not decide is compared, in whole
  numbers, with the half between two neighbours.
  Writing: the product of the mantissa with the same powers gives up to 17
  digits; when it lies too close to a half, whole numbers decide.
  Written from the paper; no code of another library is in here.
}

type
    TFltPow5 = record
        h, l: qword;
    end;

    // how a Double or a Single is stored
    TFltKind = record
        frac_bits: longint;
        // the smallest normal number is 2^min_exp2
        min_exp2: longint;
        inf_bits: qword;
        // the powers of ten with which up to 19 digits may be a half between two numbers
        min_tie, max_tie: longint;
    end;

    // a whole number. The largest here are 5^571 * 2^54 (a text of 255 characters
    // below the smallest Double) and 5^341 * 2^58 (its digits): under 1400 bits
    TFltBig = record
        count: longint;
        limbs: array [ 0 .. 63 ] of dword;
    end;

{$i flt_pow5.inc}

const
    C_FLT_DOUBLE: TFltKind = ( frac_bits: 52; min_exp2: -1022; inf_bits: qword($7FF0000000000000); min_tie: -4; max_tie: 23 );
    C_FLT_SINGLE: TFltKind = ( frac_bits: 23; min_exp2: -126; inf_bits: $7F800000; min_tie: -17; max_tie: 10 );
    C_FLT_EXACT_DIGITS = 17;
    C_FLT_SHORT_DIGITS = 8;

    flt_tens: array [ 0 .. C_FLT_EXACT_DIGITS ] of qword = (
        1, 10, 100, 1000, 10000, 100000, 1000000, 10000000, 100000000, 1000000000, 10000000000, 100000000000,
        1000000000000, 10000000000000, 100000000000000, 1000000000000000, 10000000000000000, 100000000000000000
    );
    flt_fives: array [ 1 .. 11 ] of dword = ( 5, 25, 125, 625, 3125, 15625, 78125, 390625, 1953125, 9765625, 48828125 );

(*-------------------------------------------------------
 | Whole numbers of any size
 *-------------------------------------------------------*)
procedure flt_big_set( out x: TFltBig; value: qword );
begin
    x.limbs[0] := dword( value );
    x.limbs[1] := dword( value shr 32 );
    x.count := 1 + ord( x.limbs[1] <> 0 );
end;

// x := x * factor + add
procedure flt_big_mul( var x: TFltBig; factor, add: dword );
var
    carry: qword;
    i: longint;
begin
    carry := add;
    for i := 0 to x.count - 1 do
    begin
        inc( carry, qword( x.limbs[i] ) * factor );
        x.limbs[i] := dword( carry );
        carry := carry shr 32;
    end;
    if ( carry <> 0 ) then
    begin
        x.limbs[x.count] := dword( carry );
        inc( x.count );
    end;
end;

procedure flt_big_mul_pow5( var x: TFltBig; power: longint );
begin
    while ( power >= 13 ) do
    begin
        flt_big_mul( x, 1220703125, 0 ); // 5^13
        dec( power, 13 );
    end;
    while ( power > 0 ) do
    begin
        flt_big_mul( x, 5, 0 );
        dec( power );
    end;
end;

procedure flt_big_shl( var x: TFltBig; bits: longint );
var
    whole, i: longint;
begin
    if ( bits and 31 <> 0 ) then
        flt_big_mul( x, dword(1) shl ( bits and 31 ), 0 );
    whole := bits shr 5;
    if ( whole = 0 ) then
        exit;
    for i := x.count - 1 downto 0 do
        x.limbs[i + whole] := x.limbs[i];
    for i := 0 to whole - 1 do
        x.limbs[i] := 0;
    inc( x.count, whole );
end;

// a * 10^exp10 against b * 2^exp2; both are overwritten
function flt_big_compare( var a: TFltBig; exp10: longint; var b: TFltBig; exp2: longint ): longint;
var
    i: longint;
begin
    if ( exp10 >= 0 ) then
        flt_big_mul_pow5( a, exp10 )
    else
        flt_big_mul_pow5( b, - exp10 );
    dec( exp2, exp10 );
    if ( exp2 >= 0 ) then
        flt_big_shl( b, exp2 )
    else
        flt_big_shl( a, - exp2 );
    flt_big_compare := a.count - b.count;
    if ( a.count <> b.count ) then
        exit;
    for i := a.count - 1 downto 0 do
        if ( a.limbs[i] <> b.limbs[i] ) then
        begin
            if ( a.limbs[i] > b.limbs[i] ) then
                flt_big_compare := 1
            else
                flt_big_compare := -1;
            exit;
        end;
end;

// the number "bits" is mantissa * 2^exp2
procedure flt_split( bits: qword; const kind: TFltKind; out mantissa: qword; out exp2: longint );
begin
    exp2 := longint( bits shr kind.frac_bits );
    mantissa := bits and ( ( qword(1) shl kind.frac_bits ) - 1 );
    if ( exp2 > 0 ) then
    begin
        mantissa := mantissa or ( qword(1) shl kind.frac_bits );
        dec( exp2 );
    end;
    inc( exp2, kind.min_exp2 - kind.frac_bits );
end;

// floor( power * log2(10) )
function flt_log2_pow10( power: longint ): longint; {$ifdef grisu1_inline}inline;{$endif}
begin
    flt_log2_pow10 := SarLongint( 217706 * power, 16 );
end;

(*-------------------------------------------------------
 | flt_nearest
 |
 | The bits of the number nearest to whole * 10^power, a half to the even
 | one. sure = FALSE: they may be off by one. (That is not known to happen;
 | Mushtak and Lemire, 2023, show that it cannot.)
 |
 *-------------------------------------------------------*)
function flt_nearest( whole: qword; power: longint; const kind: TFltKind; out sure: boolean ): qword;
var
    upper, lower, carried, mantissa, rest: qword;
    zeros, exp2, shift, top: longint;
begin
    sure := true;
    if ( whole = 0 ) or ( power < C_POW5_MIN ) then
    begin
        flt_nearest := 0;
        exit;
    end;
    if ( power > 308 ) then
    begin
        flt_nearest := kind.inf_bits;
        exit;
    end;
    zeros := 63 - BSRqword( whole );
    whole := whole shl zeros;
    lower := UMul64x64_128( whole, flt_pow5[power].h, upper );
    // all bits below the one that rounds are set: the rest of the power may carry into it
    rest := ( qword(1) shl ( 61 - kind.frac_bits ) ) - 1;
    if ( upper and rest = rest ) then
    begin
        UMul64x64_128( whole, flt_pow5[power].l, carried );
        inc( lower, carried );
        if ( lower < carried ) then
            inc( upper );
        if ( lower = high(qword) ) and ( ( power < -27 ) or ( power > 55 ) ) then
            sure := false;
    end;
    top := longint( upper shr 63 );
    shift := 61 - kind.frac_bits + top;
    mantissa := upper shr shift;
    exp2 := flt_log2_pow10( power ) + 63 - zeros + top;

    if ( exp2 < kind.min_exp2 ) then
    begin
        // denormal: 19 digits are never a half here
        shift := kind.min_exp2 - exp2;
        if ( shift >= 64 ) then
            mantissa := 0
        else
            mantissa := mantissa shr shift;
        flt_nearest := ( mantissa + ( mantissa and 1 ) ) shr 1;
        exit;
    end;

    // exactly a half above an even number: down
    if ( lower <= 1 ) and ( mantissa and 3 = 1 ) and ( power >= kind.min_tie ) and ( power <= kind.max_tie ) and
       ( mantissa shl shift = upper ) then
        dec( mantissa );
    mantissa := ( mantissa + ( mantissa and 1 ) ) shr 1;
    // the highest bit of the mantissa adds one to the exponent
    mantissa := ( qword( exp2 - kind.min_exp2 ) shl kind.frac_bits ) + mantissa;
    if ( mantissa > kind.inf_bits ) then
        mantissa := kind.inf_bits;
    flt_nearest := mantissa;
end;

(*-------------------------------------------------------
 | flt_decide
 |
 | The bits of the number nearest to the text, found from "bits", a number
 | next to it. Val has checked the text, and it is not zero.
 |
 *-------------------------------------------------------*)
function flt_decide( const src: shortstring; bits: qword; const kind: TFltKind ): qword; noinline;
var
    digits: TFltBig;
    exp10: longint;

    // the text against the half between "low" and the next number
    function compare_with_half( low: qword ): longint;
    var
        a, b: TFltBig;
        mantissa: qword;
        exp2: longint;
    begin
        flt_split( low, kind, mantissa, exp2 );
        a := digits;
        flt_big_set( b, mantissa * 2 + 1 );
        compare_with_half := flt_big_compare( a, exp10, b, exp2 - 1 );
    end;

var
    i, exp_read, side: longint;
    chunk, scale: dword;
    after_dot, exp_minus: boolean;
    c: AnsiChar;
begin
    digits.count := 0;
    exp10 := 0;
    chunk := 0;
    scale := 1;
    after_dot := false;
    i := 1;
    while ( i <= length( src ) ) do
    begin
        c := src[i];
        inc( i );
        case c of
        '0' .. '9':
            begin
                chunk := chunk * 10 + dword( ord(c) - ord('0') );
                scale := scale * 10;
                if ( scale = 1000000000 ) then
                begin
                    flt_big_mul( digits, scale, chunk );
                    chunk := 0;
                    scale := 1;
                end;
                if after_dot then
                    dec( exp10 );
            end;
        '.':
            after_dot := true;
        'e', 'E':
            break;
        end;
    end;
    if ( scale > 1 ) then
        flt_big_mul( digits, scale, chunk );
    // exponent
    exp_minus := false;
    exp_read := 0;
    while ( i <= length( src ) ) do
    begin
        c := src[i];
        inc( i );
        if ( c = '-' ) then
            exp_minus := true
        else
        if ( c <> '+' ) and ( exp_read < 100000 ) then
            exp_read := exp_read * 10 + ord(c) - ord('0');
    end;
    if exp_minus then
        dec( exp10, exp_read )
    else
        inc( exp10, exp_read );

    while ( bits < kind.inf_bits ) do
    begin
        side := compare_with_half( bits );
        if ( side < 0 ) or ( ( side = 0 ) and not odd( bits ) ) then
            break;
        inc( bits );
    end;
    while ( bits > 0 ) do
    begin
        side := compare_with_half( bits - 1 );
        if ( side > 0 ) or ( ( side = 0 ) and not odd( bits ) ) then
            break;
        dec( bits );
    end;
    flt_decide := bits;
end;

(*-------------------------------------------------------
 | flt_compare_half
 |
 | The Double "bits" against ( whole + 1/2 ) * 10^power, which is near to it
 |
 *-------------------------------------------------------*)
function flt_compare_half( bits, whole: qword; power: longint ): longint; noinline;

    procedure compare_big( mantissa: qword; exp2: longint );
    var
        a, b: TFltBig;
    begin
        flt_big_set( a, whole * 2 + 1 );
        flt_big_set( b, mantissa );
        flt_compare_half := - flt_big_compare( a, power, b, exp2 + 1 );
    end;

var
    mantissa, h, l, half_h, half_l: qword;
    exp2, shift: longint;
begin
    flt_split( bits, C_FLT_DOUBLE, mantissa, exp2 );
    // mantissa * 5^-power against ( whole * 2 + 1 ) * 2^( power - exp2 - 1 ), both shifted
    // to the left as far as the table's 5^-power is. Up to 5^27 it is one qword.
    shift := power - exp2 - 1 + 63 - ( flt_log2_pow10( - power ) + power );
    if ( power > 0 ) or ( power < -27 ) or ( shift < 1 ) or ( shift > 127 ) then
    begin
        compare_big( mantissa, exp2 );
        exit;
    end;
    l := UMul64x64_128( mantissa, flt_pow5[ - power ].h, h );
    whole := whole * 2 + 1;
    if ( shift >= 64 ) then
    begin
        half_h := whole shl ( shift - 64 );
        half_l := 0;
    end
    else
    begin
        half_h := whole shr ( 64 - shift );
        half_l := whole shl shift;
    end;
    if ( h = half_h ) and ( l = half_l ) then
        flt_compare_half := 0
    else
    if ( h > half_h ) or ( ( h = half_h ) and ( l > half_l ) ) then
        flt_compare_half := 1
    else
        flt_compare_half := -1;
end;

(*-------------------------------------------------------
 | flt_digits
 |
 | The Double "bits" (neither zero nor a special) in "count" [1..17] digits,
 | a half to the even digit: about result * 10^power.
 |
 *-------------------------------------------------------*)
function flt_digits( bits: qword; count: longint; out power: longint ): qword;
var
    mantissa, aligned, upper, middle, lower, carried, whole, half, rest: qword;
    exp2, highest, zeros, shift, p, side: longint;
begin
    flt_split( bits, C_FLT_DOUBLE, mantissa, exp2 );
    zeros := 63 - BSRqword( mantissa );
    aligned := mantissa shl zeros;
    highest := exp2 - zeros + 63;
    // floor( highest * log10(2) ): the decimal place of the first digit or the one below it
    p := count - 1 - SarLongint( highest * 1262611, 22 );
    repeat
        // the number times 10^p
        middle := UMul64x64_128( aligned, flt_pow5[p].h, upper );
        lower := UMul64x64_128( aligned, flt_pow5[p].l, carried );
        inc( middle, carried );
        if ( middle < carried ) then
            inc( upper );
        shift := 62 - highest - flt_log2_pow10( p );
        whole := upper shr shift;
        if ( whole < flt_tens[count] ) then
            break;
        dec( p );
    until false;

    rest := upper and ( ( qword(1) shl shift ) - 1 );
    half := qword(1) shl ( shift - 1 );
    if ( p >= 0 ) and ( p <= 55 ) then
    begin
        // the power is exact, and so is the product
        if ( rest <> half ) then
            side := ord( rest > half ) * 2 - 1
        else
            side := ord( middle or lower <> 0 );
    end
    else
    // the product is off by less than two in "middle"
    if ( ( rest = half ) and ( middle <= 1 ) ) or ( ( rest = half - 1 ) and ( middle >= high(qword) - 1 ) ) then
        side := flt_compare_half( bits, whole, - p )
    else
        side := ord( rest >= half ) * 2 - 1;
    if ( side > 0 ) or ( ( side = 0 ) and odd( whole ) ) then
    begin
        inc( whole );
        if ( whole = flt_tens[count] ) then
        begin
            whole := flt_tens[count - 1];
            dec( p );
        end;
    end;
    power := - p;
    flt_digits := whole;
end;

(*-------------------------------------------------------
 | flt_narrow
 |
 | Rounds the "count" digits "whole" that flt_digits made of "bits" to "keep"
 | digits [0 .. count-1], as if they were rounded only once: a half of the
 | number itself goes away from zero.
 |
 | Traditionally the number that was written counts too when enough digits
 | are left out: 1.005 is 1.01 with two places, though what is stored is
 | 1.00499999999999989. For a Double that is any half that reads back as
 | "bits", for a Single one that differs in the last two of its 10 digits.
 |
 | The digits can also be those of flt_short.
 |
 | dexp10: the number is 0.whole * 10^dexp10.
 |
 *-------------------------------------------------------*)
procedure flt_narrow( bits: qword; is_single: boolean; var whole: qword; var count, dexp10: longint; keep: longint );
var
    head, tail, half: qword;
    power: longint;
    round_up, sure: boolean;
begin
    // the number is about ( head + tail / ( half * 2 ) ) * 10^power
    power := dexp10 - keep;
    half := flt_tens[count - keep] shr 1;
    head := whole div flt_tens[count - keep];
    tail := whole - head * flt_tens[count - keep];
    round_up := ( tail > half );
    if ( count <= C_FLT_SHORT_DIGITS ) then
        round_up := ( tail >= half ) // from flt_short: exact
    else
    if not round_up then
        if ( is_single and ( keep <= 6 ) ) then
            round_up := ( half - tail <= 20 )
        else
        if ( keep <= 14 ) and not is_single then
        begin
            if ( half - tail <= 12 ) then
                round_up := ( tail = half ) or ( flt_nearest( head * 10 + 5, power - 1, C_FLT_DOUBLE, sure ) = bits );
        end
        else
        if ( tail = half ) then
            round_up := ( flt_compare_half( bits, head, power ) >= 0 );
    count := keep;
    if round_up then
    begin
        inc( head );
        if ( head = flt_tens[keep] ) then
        begin
            // all of them were nines
            inc( dexp10 );
            if ( keep = 0 ) then
                count := 1
            else
                head := flt_tens[keep - 1];
        end;
    end;
    whole := head;
end;

(*-------------------------------------------------------
 | flt_short
 |
 | The Double "bits" when its digits are few: a whole number below 2^53 with
 | max_digits at most, or one like 12.375, C_FLT_SHORT_DIGITS at most.
 | It is exactly 0.whole * 10^dexp10. FALSE: it is no such number.
 |
 *-------------------------------------------------------*)
function flt_short( bits: qword; max_digits: longint; out whole: qword; out count, dexp10: longint ): boolean;
var
    shift, places: longint;
begin
    flt_short := false;
    whole := 0;
    count := 0;
    dexp10 := 0;
    shift := 1075 - longint( bits shr 52 );
    if ( shift < 0 ) or ( shift > 63 ) then
        exit;
    whole := ( bits and qword($000FFFFFFFFFFFFF) ) or qword($0010000000000000);
    places := shift - longint( BSFqword( whole ) );
    if ( places <= 0 ) then
    begin
        places := 0;
        whole := whole shr shift;
    end
    else
    begin
        whole := whole shr ( shift - places );
        if ( places > 11 ) or ( whole >= flt_tens[C_FLT_SHORT_DIGITS] ) then
            exit;
        // whole / 2^places
        whole := whole * flt_fives[places];
        max_digits := C_FLT_SHORT_DIGITS;
    end;
    count := ( ( longint( BSRqword( whole ) ) + 1 ) * 1233 ) shr 12;
    if ( whole >= flt_tens[count] ) then
        inc( count );
    dexp10 := count - places;
    flt_short := ( count <= max_digits );
end;

(*-------------------------------------------------------
 | flt_put_digits
 |
 | The digits of "whole", without many of the zeros at its end.
 | Returns how many there are.
 |
 *-------------------------------------------------------*)
function flt_put_digits( var buf: TAsciiDigits; whole: qword ): longint;
var
    head: qword;
begin
    if ( whole >= 100000000 ) then
    begin
        head := whole div 100000000;
        if ( head * 100000000 = whole ) then
            whole := head;
    end;
    flt_put_digits := gen_digits_64( buf, 0, whole );
end;
