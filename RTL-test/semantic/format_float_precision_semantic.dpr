program format_float_precision_semantic;

{$APPTYPE CONSOLE}

{$ifdef FPC}
  {$mode delphi}
{$endif}

{ Semantic pin for the precision of a formatted Double, all expectations
  DCC64-measured (Delphi 13):

  - a Double has up to 17 significant digits: Format('%.17g', [1/3]) is
    0.33333333333333331 (it stopped at 15), and so do %e, FloatToStrF with
    ffGeneral and ffExponent, and the decimals of %f and %n;
  - a precision of 18 is 17; Format ignores a precision above 18 and uses
    the default (15 digits, or two decimals);
  - without a precision the default stays 15: FloatToStr(0.1) is 0.1.

  Each value runs through every format below; a row is here when Delphi and
  this RTL agree, which leaves out two kinds.  Delphi writes the exponent of
  the general format with three digits in Format (1E022) and switches the
  fixed formats to the exponent form from 1E18 on; that is not changed.  And
  Delphi's digits past the fifteenth are not always those of the value: it
  prints 0.1 as 0.1 with 17 digits, 2/3 as 0.66666666666666662 and Pi as
  3.1415926535897933.  This RTL gives the correctly rounded digits, which
  read back as the same Double; Exact pins them. }

uses
  {$ifdef FPC}
  mormot.core.fpcx64mm,
  {$ifdef UNIX}cthreads,cwstring,{$endif UNIX}
  {$endif}
  SysUtils;

var
  Fails: Integer = 0;
  FS: TFormatSettings;

procedure Check(const NameText, Actual, Expected: string);
begin
  if Actual <> Expected then
  begin
    Inc(Fails);
    WriteLn('FAIL ', NameText, ': "', Actual, '" <> "', Expected, '"');
  end;
end;

procedure Value0;
var
  V: Double;
begin
  V := 1/3;
  Check('1/3 %.15g', Format('%.15g', [V], FS), '0.333333333333333');
  Check('1/3 %.16g', Format('%.16g', [V], FS), '0.3333333333333333');
  Check('1/3 %.17g', Format('%.17g', [V], FS), '0.33333333333333331');
  Check('1/3 %.18g', Format('%.18g', [V], FS), '0.33333333333333331');
  Check('1/3 %.19g', Format('%.19g', [V], FS), '0.333333333333333');
  Check('1/3 %.20g', Format('%.20g', [V], FS), '0.333333333333333');
  Check('1/3 %g', Format('%g', [V], FS), '0.333333333333333');
  Check('1/3 %.15e', Format('%.15e', [V], FS), '3.33333333333333E-001');
  Check('1/3 %.16e', Format('%.16e', [V], FS), '3.333333333333333E-001');
  Check('1/3 %.17e', Format('%.17e', [V], FS), '3.3333333333333331E-001');
  Check('1/3 %.18e', Format('%.18e', [V], FS), '3.3333333333333331E-001');
  Check('1/3 %.20e', Format('%.20e', [V], FS), '3.33333333333333E-001');
  Check('1/3 %e', Format('%e', [V], FS), '3.33333333333333E-001');
  Check('1/3 %.15f', Format('%.15f', [V], FS), '0.333333333333333');
  Check('1/3 %.16f', Format('%.16f', [V], FS), '0.3333333333333333');
  Check('1/3 %.17f', Format('%.17f', [V], FS), '0.33333333333333331');
  Check('1/3 %.18f', Format('%.18f', [V], FS), '0.33333333333333331');
  Check('1/3 %.15n', Format('%.15n', [V], FS), '0.333333333333333');
  Check('1/3 %.17n', Format('%.17n', [V], FS), '0.33333333333333331');
  Check('1/3 FloatToStr', FloatToStr(V, FS), '0.333333333333333');
  Check('1/3 G15', FloatToStrF(V, ffGeneral, 15, 0, FS), '0.333333333333333');
  Check('1/3 G16', FloatToStrF(V, ffGeneral, 16, 0, FS), '0.3333333333333333');
  Check('1/3 G17', FloatToStrF(V, ffGeneral, 17, 0, FS), '0.33333333333333331');
  Check('1/3 G19', FloatToStrF(V, ffGeneral, 19, 0, FS), '0.33333333333333331');
  Check('1/3 E16', FloatToStrF(V, ffExponent, 16, 2, FS), '3.333333333333333E-01');
  Check('1/3 E17', FloatToStrF(V, ffExponent, 17, 2, FS), '3.3333333333333331E-01');
  Check('1/3 E19', FloatToStrF(V, ffExponent, 19, 2, FS), '3.3333333333333331E-01');
end;

procedure Value1;
var
  V: Double;
begin
  V := 0.1;
  Check('0.1 %.15g', Format('%.15g', [V], FS), '0.1');
  Check('0.1 %.16g', Format('%.16g', [V], FS), '0.1');
  Check('0.1 %.19g', Format('%.19g', [V], FS), '0.1');
  Check('0.1 %.20g', Format('%.20g', [V], FS), '0.1');
  Check('0.1 %g', Format('%g', [V], FS), '0.1');
  Check('0.1 %.15e', Format('%.15e', [V], FS), '1.00000000000000E-001');
  Check('0.1 %.16e', Format('%.16e', [V], FS), '1.000000000000000E-001');
  Check('0.1 %.20e', Format('%.20e', [V], FS), '1.00000000000000E-001');
  Check('0.1 %e', Format('%e', [V], FS), '1.00000000000000E-001');
  Check('0.1 %.15f', Format('%.15f', [V], FS), '0.100000000000000');
  Check('0.1 %.16f', Format('%.16f', [V], FS), '0.1000000000000000');
  Check('0.1 %.15n', Format('%.15n', [V], FS), '0.100000000000000');
  Check('0.1 FloatToStr', FloatToStr(V, FS), '0.1');
  Check('0.1 G15', FloatToStrF(V, ffGeneral, 15, 0, FS), '0.1');
  Check('0.1 G16', FloatToStrF(V, ffGeneral, 16, 0, FS), '0.1');
  Check('0.1 E16', FloatToStrF(V, ffExponent, 16, 2, FS), '1.000000000000000E-01');
end;

procedure Value2;
var
  V: Double;
begin
  V := 2/3;
  Check('2/3 %.15g', Format('%.15g', [V], FS), '0.666666666666667');
  Check('2/3 %.16g', Format('%.16g', [V], FS), '0.6666666666666666');
  Check('2/3 %.19g', Format('%.19g', [V], FS), '0.666666666666667');
  Check('2/3 %.20g', Format('%.20g', [V], FS), '0.666666666666667');
  Check('2/3 %g', Format('%g', [V], FS), '0.666666666666667');
  Check('2/3 %.15e', Format('%.15e', [V], FS), '6.66666666666667E-001');
  Check('2/3 %.16e', Format('%.16e', [V], FS), '6.666666666666666E-001');
  Check('2/3 %.20e', Format('%.20e', [V], FS), '6.66666666666667E-001');
  Check('2/3 %e', Format('%e', [V], FS), '6.66666666666667E-001');
  Check('2/3 %.15f', Format('%.15f', [V], FS), '0.666666666666667');
  Check('2/3 %.16f', Format('%.16f', [V], FS), '0.6666666666666666');
  Check('2/3 %.15n', Format('%.15n', [V], FS), '0.666666666666667');
  Check('2/3 FloatToStr', FloatToStr(V, FS), '0.666666666666667');
  Check('2/3 G15', FloatToStrF(V, ffGeneral, 15, 0, FS), '0.666666666666667');
  Check('2/3 G16', FloatToStrF(V, ffGeneral, 16, 0, FS), '0.6666666666666666');
  Check('2/3 E16', FloatToStrF(V, ffExponent, 16, 2, FS), '6.666666666666666E-01');
end;

procedure Value3;
var
  V: Double;
begin
  V := -1/3;
  Check('-1/3 %.15g', Format('%.15g', [V], FS), '-0.333333333333333');
  Check('-1/3 %.16g', Format('%.16g', [V], FS), '-0.3333333333333333');
  Check('-1/3 %.17g', Format('%.17g', [V], FS), '-0.33333333333333331');
  Check('-1/3 %.18g', Format('%.18g', [V], FS), '-0.33333333333333331');
  Check('-1/3 %.19g', Format('%.19g', [V], FS), '-0.333333333333333');
  Check('-1/3 %.20g', Format('%.20g', [V], FS), '-0.333333333333333');
  Check('-1/3 %g', Format('%g', [V], FS), '-0.333333333333333');
  Check('-1/3 %.15e', Format('%.15e', [V], FS), '-3.33333333333333E-001');
  Check('-1/3 %.16e', Format('%.16e', [V], FS), '-3.333333333333333E-001');
  Check('-1/3 %.17e', Format('%.17e', [V], FS), '-3.3333333333333331E-001');
  Check('-1/3 %.18e', Format('%.18e', [V], FS), '-3.3333333333333331E-001');
  Check('-1/3 %.20e', Format('%.20e', [V], FS), '-3.33333333333333E-001');
  Check('-1/3 %e', Format('%e', [V], FS), '-3.33333333333333E-001');
  Check('-1/3 %.15f', Format('%.15f', [V], FS), '-0.333333333333333');
  Check('-1/3 %.16f', Format('%.16f', [V], FS), '-0.3333333333333333');
  Check('-1/3 %.17f', Format('%.17f', [V], FS), '-0.33333333333333331');
  Check('-1/3 %.18f', Format('%.18f', [V], FS), '-0.33333333333333331');
  Check('-1/3 %.15n', Format('%.15n', [V], FS), '-0.333333333333333');
  Check('-1/3 %.17n', Format('%.17n', [V], FS), '-0.33333333333333331');
  Check('-1/3 FloatToStr', FloatToStr(V, FS), '-0.333333333333333');
  Check('-1/3 G15', FloatToStrF(V, ffGeneral, 15, 0, FS), '-0.333333333333333');
  Check('-1/3 G16', FloatToStrF(V, ffGeneral, 16, 0, FS), '-0.3333333333333333');
  Check('-1/3 G17', FloatToStrF(V, ffGeneral, 17, 0, FS), '-0.33333333333333331');
  Check('-1/3 G19', FloatToStrF(V, ffGeneral, 19, 0, FS), '-0.33333333333333331');
  Check('-1/3 E16', FloatToStrF(V, ffExponent, 16, 2, FS), '-3.333333333333333E-01');
  Check('-1/3 E17', FloatToStrF(V, ffExponent, 17, 2, FS), '-3.3333333333333331E-01');
  Check('-1/3 E19', FloatToStrF(V, ffExponent, 19, 2, FS), '-3.3333333333333331E-01');
end;

procedure Value4;
var
  V: Double;
begin
  V := -0.1;
  Check('-0.1 %.15g', Format('%.15g', [V], FS), '-0.1');
  Check('-0.1 %.16g', Format('%.16g', [V], FS), '-0.1');
  Check('-0.1 %.19g', Format('%.19g', [V], FS), '-0.1');
  Check('-0.1 %.20g', Format('%.20g', [V], FS), '-0.1');
  Check('-0.1 %g', Format('%g', [V], FS), '-0.1');
  Check('-0.1 %.15e', Format('%.15e', [V], FS), '-1.00000000000000E-001');
  Check('-0.1 %.16e', Format('%.16e', [V], FS), '-1.000000000000000E-001');
  Check('-0.1 %.20e', Format('%.20e', [V], FS), '-1.00000000000000E-001');
  Check('-0.1 %e', Format('%e', [V], FS), '-1.00000000000000E-001');
  Check('-0.1 %.15f', Format('%.15f', [V], FS), '-0.100000000000000');
  Check('-0.1 %.16f', Format('%.16f', [V], FS), '-0.1000000000000000');
  Check('-0.1 %.15n', Format('%.15n', [V], FS), '-0.100000000000000');
  Check('-0.1 FloatToStr', FloatToStr(V, FS), '-0.1');
  Check('-0.1 G15', FloatToStrF(V, ffGeneral, 15, 0, FS), '-0.1');
  Check('-0.1 G16', FloatToStrF(V, ffGeneral, 16, 0, FS), '-0.1');
  Check('-0.1 E16', FloatToStrF(V, ffExponent, 16, 2, FS), '-1.000000000000000E-01');
end;

procedure Value5;
var
  V: Double;
begin
  V := 1e22;
  Check('1e22 %.15e', Format('%.15e', [V], FS), '1.00000000000000E+022');
  Check('1e22 %.16e', Format('%.16e', [V], FS), '1.000000000000000E+022');
  Check('1e22 %.17e', Format('%.17e', [V], FS), '1.0000000000000000E+022');
  Check('1e22 %.18e', Format('%.18e', [V], FS), '1.0000000000000000E+022');
  Check('1e22 %.20e', Format('%.20e', [V], FS), '1.00000000000000E+022');
  Check('1e22 %e', Format('%e', [V], FS), '1.00000000000000E+022');
  Check('1e22 FloatToStr', FloatToStr(V, FS), '1E22');
  Check('1e22 G15', FloatToStrF(V, ffGeneral, 15, 0, FS), '1E22');
  Check('1e22 G16', FloatToStrF(V, ffGeneral, 16, 0, FS), '1E22');
  Check('1e22 G17', FloatToStrF(V, ffGeneral, 17, 0, FS), '1E22');
  Check('1e22 G19', FloatToStrF(V, ffGeneral, 19, 0, FS), '1E22');
  Check('1e22 E16', FloatToStrF(V, ffExponent, 16, 2, FS), '1.000000000000000E+22');
  Check('1e22 E17', FloatToStrF(V, ffExponent, 17, 2, FS), '1.0000000000000000E+22');
  Check('1e22 E19', FloatToStrF(V, ffExponent, 19, 2, FS), '1.0000000000000000E+22');
end;

procedure Value6;
var
  V: Double;
begin
  V := 1e23;
  Check('1e23 %.15e', Format('%.15e', [V], FS), '1.00000000000000E+023');
  Check('1e23 %.16e', Format('%.16e', [V], FS), '9.999999999999999E+022');
  Check('1e23 %.20e', Format('%.20e', [V], FS), '1.00000000000000E+023');
  Check('1e23 %e', Format('%e', [V], FS), '1.00000000000000E+023');
  Check('1e23 FloatToStr', FloatToStr(V, FS), '1E23');
  Check('1e23 G15', FloatToStrF(V, ffGeneral, 15, 0, FS), '1E23');
  Check('1e23 G16', FloatToStrF(V, ffGeneral, 16, 0, FS), '9.999999999999999E22');
  Check('1e23 E16', FloatToStrF(V, ffExponent, 16, 2, FS), '9.999999999999999E+22');
end;

procedure Value7;
var
  V: Double;
begin
  V := -1e22;
  Check('-1e22 %.15e', Format('%.15e', [V], FS), '-1.00000000000000E+022');
  Check('-1e22 %.16e', Format('%.16e', [V], FS), '-1.000000000000000E+022');
  Check('-1e22 %.17e', Format('%.17e', [V], FS), '-1.0000000000000000E+022');
  Check('-1e22 %.18e', Format('%.18e', [V], FS), '-1.0000000000000000E+022');
  Check('-1e22 %.20e', Format('%.20e', [V], FS), '-1.00000000000000E+022');
  Check('-1e22 %e', Format('%e', [V], FS), '-1.00000000000000E+022');
  Check('-1e22 FloatToStr', FloatToStr(V, FS), '-1E22');
  Check('-1e22 G15', FloatToStrF(V, ffGeneral, 15, 0, FS), '-1E22');
  Check('-1e22 G16', FloatToStrF(V, ffGeneral, 16, 0, FS), '-1E22');
  Check('-1e22 G17', FloatToStrF(V, ffGeneral, 17, 0, FS), '-1E22');
  Check('-1e22 G19', FloatToStrF(V, ffGeneral, 19, 0, FS), '-1E22');
  Check('-1e22 E16', FloatToStrF(V, ffExponent, 16, 2, FS), '-1.000000000000000E+22');
  Check('-1e22 E17', FloatToStrF(V, ffExponent, 17, 2, FS), '-1.0000000000000000E+22');
  Check('-1e22 E19', FloatToStrF(V, ffExponent, 19, 2, FS), '-1.0000000000000000E+22');
end;

procedure Value8;
var
  V: Double;
begin
  V := 123456789012345678.0;
  Check('123456789012345678.0 %.15e', Format('%.15e', [V], FS), '1.23456789012346E+017');
  Check('123456789012345678.0 %.16e', Format('%.16e', [V], FS), '1.234567890123457E+017');
  Check('123456789012345678.0 %.17e', Format('%.17e', [V], FS), '1.2345678901234568E+017');
  Check('123456789012345678.0 %.18e', Format('%.18e', [V], FS), '1.2345678901234568E+017');
  Check('123456789012345678.0 %.20e', Format('%.20e', [V], FS), '1.23456789012346E+017');
  Check('123456789012345678.0 %e', Format('%e', [V], FS), '1.23456789012346E+017');
  Check('123456789012345678.0 FloatToStr', FloatToStr(V, FS), '1.23456789012346E17');
  Check('123456789012345678.0 G15', FloatToStrF(V, ffGeneral, 15, 0, FS), '1.23456789012346E17');
  Check('123456789012345678.0 G16', FloatToStrF(V, ffGeneral, 16, 0, FS), '1.234567890123457E17');
  Check('123456789012345678.0 G17', FloatToStrF(V, ffGeneral, 17, 0, FS), '1.2345678901234568E17');
  Check('123456789012345678.0 G19', FloatToStrF(V, ffGeneral, 19, 0, FS), '1.2345678901234568E17');
  Check('123456789012345678.0 E16', FloatToStrF(V, ffExponent, 16, 2, FS), '1.234567890123457E+17');
  Check('123456789012345678.0 E17', FloatToStrF(V, ffExponent, 17, 2, FS), '1.2345678901234568E+17');
  Check('123456789012345678.0 E19', FloatToStrF(V, ffExponent, 19, 2, FS), '1.2345678901234568E+17');
end;

procedure Value9;
var
  V: Double;
begin
  V := 1.7976931348623157e308;
  Check('1.7976931348623157e308 %.15g', Format('%.15g', [V], FS), '1.79769313486232E308');
  Check('1.7976931348623157e308 %.16g', Format('%.16g', [V], FS), '1.797693134862316E308');
  Check('1.7976931348623157e308 %.19g', Format('%.19g', [V], FS), '1.79769313486232E308');
  Check('1.7976931348623157e308 %.20g', Format('%.20g', [V], FS), '1.79769313486232E308');
  Check('1.7976931348623157e308 %g', Format('%g', [V], FS), '1.79769313486232E308');
  Check('1.7976931348623157e308 %.15e', Format('%.15e', [V], FS), '1.79769313486232E+308');
  Check('1.7976931348623157e308 %.16e', Format('%.16e', [V], FS), '1.797693134862316E+308');
  Check('1.7976931348623157e308 %.20e', Format('%.20e', [V], FS), '1.79769313486232E+308');
  Check('1.7976931348623157e308 %e', Format('%e', [V], FS), '1.79769313486232E+308');
  Check('1.7976931348623157e308 FloatToStr', FloatToStr(V, FS), '1.79769313486232E308');
  Check('1.7976931348623157e308 G15', FloatToStrF(V, ffGeneral, 15, 0, FS), '1.79769313486232E308');
  Check('1.7976931348623157e308 G16', FloatToStrF(V, ffGeneral, 16, 0, FS), '1.797693134862316E308');
  Check('1.7976931348623157e308 E16', FloatToStrF(V, ffExponent, 16, 2, FS), '1.797693134862316E+308');
end;

procedure Value10;
var
  V: Double;
begin
  V := 5e-324;
  Check('5e-324 %.15g', Format('%.15g', [V], FS), '4.94065645841247E-324');
  Check('5e-324 %.16g', Format('%.16g', [V], FS), '4.940656458412465E-324');
  Check('5e-324 %.19g', Format('%.19g', [V], FS), '4.94065645841247E-324');
  Check('5e-324 %.20g', Format('%.20g', [V], FS), '4.94065645841247E-324');
  Check('5e-324 %g', Format('%g', [V], FS), '4.94065645841247E-324');
  Check('5e-324 %.15e', Format('%.15e', [V], FS), '4.94065645841247E-324');
  Check('5e-324 %.16e', Format('%.16e', [V], FS), '4.940656458412465E-324');
  Check('5e-324 %.20e', Format('%.20e', [V], FS), '4.94065645841247E-324');
  Check('5e-324 %e', Format('%e', [V], FS), '4.94065645841247E-324');
  Check('5e-324 %.15f', Format('%.15f', [V], FS), '0.000000000000000');
  Check('5e-324 %.16f', Format('%.16f', [V], FS), '0.0000000000000000');
  Check('5e-324 %.17f', Format('%.17f', [V], FS), '0.00000000000000000');
  Check('5e-324 %.18f', Format('%.18f', [V], FS), '0.00000000000000000');
  Check('5e-324 %.15n', Format('%.15n', [V], FS), '0.000000000000000');
  Check('5e-324 %.17n', Format('%.17n', [V], FS), '0.00000000000000000');
  Check('5e-324 FloatToStr', FloatToStr(V, FS), '4.94065645841247E-324');
  Check('5e-324 G15', FloatToStrF(V, ffGeneral, 15, 0, FS), '4.94065645841247E-324');
  Check('5e-324 G16', FloatToStrF(V, ffGeneral, 16, 0, FS), '4.940656458412465E-324');
  Check('5e-324 E16', FloatToStrF(V, ffExponent, 16, 2, FS), '4.940656458412465E-324');
end;

procedure Value11;
var
  V: Double;
begin
  V := 2.2250738585072014e-308;
  Check('2.2250738585072014e-308 %.15g', Format('%.15g', [V], FS), '2.2250738585072E-308');
  Check('2.2250738585072014e-308 %.19g', Format('%.19g', [V], FS), '2.2250738585072E-308');
  Check('2.2250738585072014e-308 %.20g', Format('%.20g', [V], FS), '2.2250738585072E-308');
  Check('2.2250738585072014e-308 %g', Format('%g', [V], FS), '2.2250738585072E-308');
  Check('2.2250738585072014e-308 %.15e', Format('%.15e', [V], FS), '2.22507385850720E-308');
  Check('2.2250738585072014e-308 %.20e', Format('%.20e', [V], FS), '2.22507385850720E-308');
  Check('2.2250738585072014e-308 %e', Format('%e', [V], FS), '2.22507385850720E-308');
  Check('2.2250738585072014e-308 %.15f', Format('%.15f', [V], FS), '0.000000000000000');
  Check('2.2250738585072014e-308 %.16f', Format('%.16f', [V], FS), '0.0000000000000000');
  Check('2.2250738585072014e-308 %.17f', Format('%.17f', [V], FS), '0.00000000000000000');
  Check('2.2250738585072014e-308 %.18f', Format('%.18f', [V], FS), '0.00000000000000000');
  Check('2.2250738585072014e-308 %.15n', Format('%.15n', [V], FS), '0.000000000000000');
  Check('2.2250738585072014e-308 %.17n', Format('%.17n', [V], FS), '0.00000000000000000');
  Check('2.2250738585072014e-308 FloatToStr', FloatToStr(V, FS), '2.2250738585072E-308');
  Check('2.2250738585072014e-308 G15', FloatToStrF(V, ffGeneral, 15, 0, FS), '2.2250738585072E-308');
end;

procedure Value12;
var
  V: Double;
begin
  V := 1.0;
  Check('1.0 %.15g', Format('%.15g', [V], FS), '1');
  Check('1.0 %.16g', Format('%.16g', [V], FS), '1');
  Check('1.0 %.17g', Format('%.17g', [V], FS), '1');
  Check('1.0 %.18g', Format('%.18g', [V], FS), '1');
  Check('1.0 %.19g', Format('%.19g', [V], FS), '1');
  Check('1.0 %.20g', Format('%.20g', [V], FS), '1');
  Check('1.0 %g', Format('%g', [V], FS), '1');
  Check('1.0 %.15e', Format('%.15e', [V], FS), '1.00000000000000E+000');
  Check('1.0 %.16e', Format('%.16e', [V], FS), '1.000000000000000E+000');
  Check('1.0 %.17e', Format('%.17e', [V], FS), '1.0000000000000000E+000');
  Check('1.0 %.18e', Format('%.18e', [V], FS), '1.0000000000000000E+000');
  Check('1.0 %.20e', Format('%.20e', [V], FS), '1.00000000000000E+000');
  Check('1.0 %e', Format('%e', [V], FS), '1.00000000000000E+000');
  Check('1.0 %.15f', Format('%.15f', [V], FS), '1.000000000000000');
  Check('1.0 %.16f', Format('%.16f', [V], FS), '1.0000000000000000');
  Check('1.0 %.17f', Format('%.17f', [V], FS), '1.00000000000000000');
  Check('1.0 %.18f', Format('%.18f', [V], FS), '1.00000000000000000');
  Check('1.0 %.15n', Format('%.15n', [V], FS), '1.000000000000000');
  Check('1.0 %.17n', Format('%.17n', [V], FS), '1.00000000000000000');
  Check('1.0 FloatToStr', FloatToStr(V, FS), '1');
  Check('1.0 G15', FloatToStrF(V, ffGeneral, 15, 0, FS), '1');
  Check('1.0 G16', FloatToStrF(V, ffGeneral, 16, 0, FS), '1');
  Check('1.0 G17', FloatToStrF(V, ffGeneral, 17, 0, FS), '1');
  Check('1.0 G19', FloatToStrF(V, ffGeneral, 19, 0, FS), '1');
  Check('1.0 E16', FloatToStrF(V, ffExponent, 16, 2, FS), '1.000000000000000E+00');
  Check('1.0 E17', FloatToStrF(V, ffExponent, 17, 2, FS), '1.0000000000000000E+00');
  Check('1.0 E19', FloatToStrF(V, ffExponent, 19, 2, FS), '1.0000000000000000E+00');
end;

procedure Value13;
var
  V: Double;
begin
  V := 0.5;
  Check('0.5 %.15g', Format('%.15g', [V], FS), '0.5');
  Check('0.5 %.16g', Format('%.16g', [V], FS), '0.5');
  Check('0.5 %.17g', Format('%.17g', [V], FS), '0.5');
  Check('0.5 %.18g', Format('%.18g', [V], FS), '0.5');
  Check('0.5 %.19g', Format('%.19g', [V], FS), '0.5');
  Check('0.5 %.20g', Format('%.20g', [V], FS), '0.5');
  Check('0.5 %g', Format('%g', [V], FS), '0.5');
  Check('0.5 %.15e', Format('%.15e', [V], FS), '5.00000000000000E-001');
  Check('0.5 %.16e', Format('%.16e', [V], FS), '5.000000000000000E-001');
  Check('0.5 %.17e', Format('%.17e', [V], FS), '5.0000000000000000E-001');
  Check('0.5 %.18e', Format('%.18e', [V], FS), '5.0000000000000000E-001');
  Check('0.5 %.20e', Format('%.20e', [V], FS), '5.00000000000000E-001');
  Check('0.5 %e', Format('%e', [V], FS), '5.00000000000000E-001');
  Check('0.5 %.15f', Format('%.15f', [V], FS), '0.500000000000000');
  Check('0.5 %.16f', Format('%.16f', [V], FS), '0.5000000000000000');
  Check('0.5 %.17f', Format('%.17f', [V], FS), '0.50000000000000000');
  Check('0.5 %.18f', Format('%.18f', [V], FS), '0.50000000000000000');
  Check('0.5 %.15n', Format('%.15n', [V], FS), '0.500000000000000');
  Check('0.5 %.17n', Format('%.17n', [V], FS), '0.50000000000000000');
  Check('0.5 FloatToStr', FloatToStr(V, FS), '0.5');
  Check('0.5 G15', FloatToStrF(V, ffGeneral, 15, 0, FS), '0.5');
  Check('0.5 G16', FloatToStrF(V, ffGeneral, 16, 0, FS), '0.5');
  Check('0.5 G17', FloatToStrF(V, ffGeneral, 17, 0, FS), '0.5');
  Check('0.5 G19', FloatToStrF(V, ffGeneral, 19, 0, FS), '0.5');
  Check('0.5 E16', FloatToStrF(V, ffExponent, 16, 2, FS), '5.000000000000000E-01');
  Check('0.5 E17', FloatToStrF(V, ffExponent, 17, 2, FS), '5.0000000000000000E-01');
  Check('0.5 E19', FloatToStrF(V, ffExponent, 19, 2, FS), '5.0000000000000000E-01');
end;

procedure Value14;
var
  V: Double;
begin
  V := 100.0;
  Check('100.0 %.15g', Format('%.15g', [V], FS), '100');
  Check('100.0 %.16g', Format('%.16g', [V], FS), '100');
  Check('100.0 %.17g', Format('%.17g', [V], FS), '100');
  Check('100.0 %.18g', Format('%.18g', [V], FS), '100');
  Check('100.0 %.19g', Format('%.19g', [V], FS), '100');
  Check('100.0 %.20g', Format('%.20g', [V], FS), '100');
  Check('100.0 %g', Format('%g', [V], FS), '100');
  Check('100.0 %.15e', Format('%.15e', [V], FS), '1.00000000000000E+002');
  Check('100.0 %.16e', Format('%.16e', [V], FS), '1.000000000000000E+002');
  Check('100.0 %.17e', Format('%.17e', [V], FS), '1.0000000000000000E+002');
  Check('100.0 %.18e', Format('%.18e', [V], FS), '1.0000000000000000E+002');
  Check('100.0 %.20e', Format('%.20e', [V], FS), '1.00000000000000E+002');
  Check('100.0 %e', Format('%e', [V], FS), '1.00000000000000E+002');
  Check('100.0 %.15f', Format('%.15f', [V], FS), '100.000000000000000');
  Check('100.0 %.16f', Format('%.16f', [V], FS), '100.0000000000000000');
  Check('100.0 %.17f', Format('%.17f', [V], FS), '100.00000000000000000');
  Check('100.0 %.18f', Format('%.18f', [V], FS), '100.00000000000000000');
  Check('100.0 %.15n', Format('%.15n', [V], FS), '100.000000000000000');
  Check('100.0 %.17n', Format('%.17n', [V], FS), '100.00000000000000000');
  Check('100.0 FloatToStr', FloatToStr(V, FS), '100');
  Check('100.0 G15', FloatToStrF(V, ffGeneral, 15, 0, FS), '100');
  Check('100.0 G16', FloatToStrF(V, ffGeneral, 16, 0, FS), '100');
  Check('100.0 G17', FloatToStrF(V, ffGeneral, 17, 0, FS), '100');
  Check('100.0 G19', FloatToStrF(V, ffGeneral, 19, 0, FS), '100');
  Check('100.0 E16', FloatToStrF(V, ffExponent, 16, 2, FS), '1.000000000000000E+02');
  Check('100.0 E17', FloatToStrF(V, ffExponent, 17, 2, FS), '1.0000000000000000E+02');
  Check('100.0 E19', FloatToStrF(V, ffExponent, 19, 2, FS), '1.0000000000000000E+02');
end;

procedure Value15;
var
  V: Double;
begin
  V := 123.456;
  Check('123.456 %.15g', Format('%.15g', [V], FS), '123.456');
  Check('123.456 %.16g', Format('%.16g', [V], FS), '123.456');
  Check('123.456 %.17g', Format('%.17g', [V], FS), '123.456');
  Check('123.456 %.18g', Format('%.18g', [V], FS), '123.456');
  Check('123.456 %.19g', Format('%.19g', [V], FS), '123.456');
  Check('123.456 %.20g', Format('%.20g', [V], FS), '123.456');
  Check('123.456 %g', Format('%g', [V], FS), '123.456');
  Check('123.456 %.15e', Format('%.15e', [V], FS), '1.23456000000000E+002');
  Check('123.456 %.16e', Format('%.16e', [V], FS), '1.234560000000000E+002');
  Check('123.456 %.17e', Format('%.17e', [V], FS), '1.2345600000000000E+002');
  Check('123.456 %.18e', Format('%.18e', [V], FS), '1.2345600000000000E+002');
  Check('123.456 %.20e', Format('%.20e', [V], FS), '1.23456000000000E+002');
  Check('123.456 %e', Format('%e', [V], FS), '1.23456000000000E+002');
  Check('123.456 %.15f', Format('%.15f', [V], FS), '123.456000000000000');
  Check('123.456 %.16f', Format('%.16f', [V], FS), '123.4560000000000000');
  Check('123.456 %.17f', Format('%.17f', [V], FS), '123.45600000000000000');
  Check('123.456 %.18f', Format('%.18f', [V], FS), '123.45600000000000000');
  Check('123.456 %.15n', Format('%.15n', [V], FS), '123.456000000000000');
  Check('123.456 %.17n', Format('%.17n', [V], FS), '123.45600000000000000');
  Check('123.456 FloatToStr', FloatToStr(V, FS), '123.456');
  Check('123.456 G15', FloatToStrF(V, ffGeneral, 15, 0, FS), '123.456');
  Check('123.456 G16', FloatToStrF(V, ffGeneral, 16, 0, FS), '123.456');
  Check('123.456 G17', FloatToStrF(V, ffGeneral, 17, 0, FS), '123.456');
  Check('123.456 G19', FloatToStrF(V, ffGeneral, 19, 0, FS), '123.456');
  Check('123.456 E16', FloatToStrF(V, ffExponent, 16, 2, FS), '1.234560000000000E+02');
  Check('123.456 E17', FloatToStrF(V, ffExponent, 17, 2, FS), '1.2345600000000000E+02');
  Check('123.456 E19', FloatToStrF(V, ffExponent, 19, 2, FS), '1.2345600000000000E+02');
end;

procedure Value16;
var
  V: Double;
begin
  V := 1e15;
  Check('1e15 %.16g', Format('%.16g', [V], FS), '1000000000000000');
  Check('1e15 %.17g', Format('%.17g', [V], FS), '1000000000000000');
  Check('1e15 %.18g', Format('%.18g', [V], FS), '1000000000000000');
  Check('1e15 %.15e', Format('%.15e', [V], FS), '1.00000000000000E+015');
  Check('1e15 %.16e', Format('%.16e', [V], FS), '1.000000000000000E+015');
  Check('1e15 %.17e', Format('%.17e', [V], FS), '1.0000000000000000E+015');
  Check('1e15 %.18e', Format('%.18e', [V], FS), '1.0000000000000000E+015');
  Check('1e15 %.20e', Format('%.20e', [V], FS), '1.00000000000000E+015');
  Check('1e15 %e', Format('%e', [V], FS), '1.00000000000000E+015');
  Check('1e15 %.15f', Format('%.15f', [V], FS), '1000000000000000.000000000000000');
  Check('1e15 %.16f', Format('%.16f', [V], FS), '1000000000000000.0000000000000000');
  Check('1e15 %.17f', Format('%.17f', [V], FS), '1000000000000000.00000000000000000');
  Check('1e15 %.18f', Format('%.18f', [V], FS), '1000000000000000.00000000000000000');
  Check('1e15 %.15n', Format('%.15n', [V], FS), '1,000,000,000,000,000.000000000000000');
  Check('1e15 %.17n', Format('%.17n', [V], FS), '1,000,000,000,000,000.00000000000000000');
  Check('1e15 FloatToStr', FloatToStr(V, FS), '1E15');
  Check('1e15 G15', FloatToStrF(V, ffGeneral, 15, 0, FS), '1E15');
  Check('1e15 G16', FloatToStrF(V, ffGeneral, 16, 0, FS), '1000000000000000');
  Check('1e15 G17', FloatToStrF(V, ffGeneral, 17, 0, FS), '1000000000000000');
  Check('1e15 G19', FloatToStrF(V, ffGeneral, 19, 0, FS), '1000000000000000');
  Check('1e15 E16', FloatToStrF(V, ffExponent, 16, 2, FS), '1.000000000000000E+15');
  Check('1e15 E17', FloatToStrF(V, ffExponent, 17, 2, FS), '1.0000000000000000E+15');
  Check('1e15 E19', FloatToStrF(V, ffExponent, 19, 2, FS), '1.0000000000000000E+15');
end;

procedure Value17;
var
  V: Double;
begin
  V := 1e16;
  Check('1e16 %.17g', Format('%.17g', [V], FS), '10000000000000000');
  Check('1e16 %.18g', Format('%.18g', [V], FS), '10000000000000000');
  Check('1e16 %.15e', Format('%.15e', [V], FS), '1.00000000000000E+016');
  Check('1e16 %.16e', Format('%.16e', [V], FS), '1.000000000000000E+016');
  Check('1e16 %.17e', Format('%.17e', [V], FS), '1.0000000000000000E+016');
  Check('1e16 %.18e', Format('%.18e', [V], FS), '1.0000000000000000E+016');
  Check('1e16 %.20e', Format('%.20e', [V], FS), '1.00000000000000E+016');
  Check('1e16 %e', Format('%e', [V], FS), '1.00000000000000E+016');
  Check('1e16 %.15f', Format('%.15f', [V], FS), '10000000000000000.000000000000000');
  Check('1e16 %.16f', Format('%.16f', [V], FS), '10000000000000000.0000000000000000');
  Check('1e16 %.17f', Format('%.17f', [V], FS), '10000000000000000.00000000000000000');
  Check('1e16 %.18f', Format('%.18f', [V], FS), '10000000000000000.00000000000000000');
  Check('1e16 %.15n', Format('%.15n', [V], FS), '10,000,000,000,000,000.000000000000000');
  Check('1e16 %.17n', Format('%.17n', [V], FS), '10,000,000,000,000,000.00000000000000000');
  Check('1e16 FloatToStr', FloatToStr(V, FS), '1E16');
  Check('1e16 G15', FloatToStrF(V, ffGeneral, 15, 0, FS), '1E16');
  Check('1e16 G16', FloatToStrF(V, ffGeneral, 16, 0, FS), '1E16');
  Check('1e16 G17', FloatToStrF(V, ffGeneral, 17, 0, FS), '10000000000000000');
  Check('1e16 G19', FloatToStrF(V, ffGeneral, 19, 0, FS), '10000000000000000');
  Check('1e16 E16', FloatToStrF(V, ffExponent, 16, 2, FS), '1.000000000000000E+16');
  Check('1e16 E17', FloatToStrF(V, ffExponent, 17, 2, FS), '1.0000000000000000E+16');
  Check('1e16 E19', FloatToStrF(V, ffExponent, 19, 2, FS), '1.0000000000000000E+16');
end;

procedure Value18;
var
  V: Double;
begin
  V := 9007199254740993.0;
  Check('9007199254740993.0 %.16g', Format('%.16g', [V], FS), '9007199254740992');
  Check('9007199254740993.0 %.17g', Format('%.17g', [V], FS), '9007199254740992');
  Check('9007199254740993.0 %.18g', Format('%.18g', [V], FS), '9007199254740992');
  Check('9007199254740993.0 %.15e', Format('%.15e', [V], FS), '9.00719925474099E+015');
  Check('9007199254740993.0 %.16e', Format('%.16e', [V], FS), '9.007199254740992E+015');
  Check('9007199254740993.0 %.17e', Format('%.17e', [V], FS), '9.0071992547409920E+015');
  Check('9007199254740993.0 %.18e', Format('%.18e', [V], FS), '9.0071992547409920E+015');
  Check('9007199254740993.0 %.20e', Format('%.20e', [V], FS), '9.00719925474099E+015');
  Check('9007199254740993.0 %e', Format('%e', [V], FS), '9.00719925474099E+015');
  Check('9007199254740993.0 %.15f', Format('%.15f', [V], FS), '9007199254740992.000000000000000');
  Check('9007199254740993.0 %.16f', Format('%.16f', [V], FS), '9007199254740992.0000000000000000');
  Check('9007199254740993.0 %.17f', Format('%.17f', [V], FS), '9007199254740992.00000000000000000');
  Check('9007199254740993.0 %.18f', Format('%.18f', [V], FS), '9007199254740992.00000000000000000');
  Check('9007199254740993.0 %.15n', Format('%.15n', [V], FS), '9,007,199,254,740,992.000000000000000');
  Check('9007199254740993.0 %.17n', Format('%.17n', [V], FS), '9,007,199,254,740,992.00000000000000000');
  Check('9007199254740993.0 FloatToStr', FloatToStr(V, FS), '9.00719925474099E15');
  Check('9007199254740993.0 G15', FloatToStrF(V, ffGeneral, 15, 0, FS), '9.00719925474099E15');
  Check('9007199254740993.0 G16', FloatToStrF(V, ffGeneral, 16, 0, FS), '9007199254740992');
  Check('9007199254740993.0 G17', FloatToStrF(V, ffGeneral, 17, 0, FS), '9007199254740992');
  Check('9007199254740993.0 G19', FloatToStrF(V, ffGeneral, 19, 0, FS), '9007199254740992');
  Check('9007199254740993.0 E16', FloatToStrF(V, ffExponent, 16, 2, FS), '9.007199254740992E+15');
  Check('9007199254740993.0 E17', FloatToStrF(V, ffExponent, 17, 2, FS), '9.0071992547409920E+15');
  Check('9007199254740993.0 E19', FloatToStrF(V, ffExponent, 19, 2, FS), '9.0071992547409920E+15');
end;

procedure Value19;
var
  V: Double;
begin
  V := 3.141592653589793;
  Check('3.141592653589793 %.15g', Format('%.15g', [V], FS), '3.14159265358979');
  Check('3.141592653589793 %.16g', Format('%.16g', [V], FS), '3.141592653589793');
  Check('3.141592653589793 %.19g', Format('%.19g', [V], FS), '3.14159265358979');
  Check('3.141592653589793 %.20g', Format('%.20g', [V], FS), '3.14159265358979');
  Check('3.141592653589793 %g', Format('%g', [V], FS), '3.14159265358979');
  Check('3.141592653589793 %.15e', Format('%.15e', [V], FS), '3.14159265358979E+000');
  Check('3.141592653589793 %.16e', Format('%.16e', [V], FS), '3.141592653589793E+000');
  Check('3.141592653589793 %.20e', Format('%.20e', [V], FS), '3.14159265358979E+000');
  Check('3.141592653589793 %e', Format('%e', [V], FS), '3.14159265358979E+000');
  Check('3.141592653589793 %.15f', Format('%.15f', [V], FS), '3.141592653589793');
  Check('3.141592653589793 %.15n', Format('%.15n', [V], FS), '3.141592653589793');
  Check('3.141592653589793 FloatToStr', FloatToStr(V, FS), '3.14159265358979');
  Check('3.141592653589793 G15', FloatToStrF(V, ffGeneral, 15, 0, FS), '3.14159265358979');
  Check('3.141592653589793 G16', FloatToStrF(V, ffGeneral, 16, 0, FS), '3.141592653589793');
  Check('3.141592653589793 E16', FloatToStrF(V, ffExponent, 16, 2, FS), '3.141592653589793E+00');
end;

procedure Value20;
var
  V: Double;
begin
  V := 0.000123456789012345678;
  Check('0.000123456789012345678 %.15g', Format('%.15g', [V], FS), '0.000123456789012346');
  Check('0.000123456789012345678 %.16g', Format('%.16g', [V], FS), '0.0001234567890123457');
  Check('0.000123456789012345678 %.19g', Format('%.19g', [V], FS), '0.000123456789012346');
  Check('0.000123456789012345678 %.20g', Format('%.20g', [V], FS), '0.000123456789012346');
  Check('0.000123456789012345678 %g', Format('%g', [V], FS), '0.000123456789012346');
  Check('0.000123456789012345678 %.15e', Format('%.15e', [V], FS), '1.23456789012346E-004');
  Check('0.000123456789012345678 %.16e', Format('%.16e', [V], FS), '1.234567890123457E-004');
  Check('0.000123456789012345678 %.20e', Format('%.20e', [V], FS), '1.23456789012346E-004');
  Check('0.000123456789012345678 %e', Format('%e', [V], FS), '1.23456789012346E-004');
  Check('0.000123456789012345678 %.15f', Format('%.15f', [V], FS), '0.000123456789012');
  Check('0.000123456789012345678 %.16f', Format('%.16f', [V], FS), '0.0001234567890123');
  Check('0.000123456789012345678 %.17f', Format('%.17f', [V], FS), '0.00012345678901235');
  Check('0.000123456789012345678 %.15n', Format('%.15n', [V], FS), '0.000123456789012');
  Check('0.000123456789012345678 %.17n', Format('%.17n', [V], FS), '0.00012345678901235');
  Check('0.000123456789012345678 FloatToStr', FloatToStr(V, FS), '0.000123456789012346');
  Check('0.000123456789012345678 G15', FloatToStrF(V, ffGeneral, 15, 0, FS), '0.000123456789012346');
  Check('0.000123456789012345678 G16', FloatToStrF(V, ffGeneral, 16, 0, FS), '0.0001234567890123457');
  Check('0.000123456789012345678 E16', FloatToStrF(V, ffExponent, 16, 2, FS), '1.234567890123457E-04');
end;

procedure Value21;
var
  V: Double;
begin
  V := -2.5e-7;
  Check('-2.5e-7 %.15e', Format('%.15e', [V], FS), '-2.50000000000000E-007');
  Check('-2.5e-7 %.16e', Format('%.16e', [V], FS), '-2.500000000000000E-007');
  Check('-2.5e-7 %.20e', Format('%.20e', [V], FS), '-2.50000000000000E-007');
  Check('-2.5e-7 %e', Format('%e', [V], FS), '-2.50000000000000E-007');
  Check('-2.5e-7 %.15f', Format('%.15f', [V], FS), '-0.000000250000000');
  Check('-2.5e-7 %.16f', Format('%.16f', [V], FS), '-0.0000002500000000');
  Check('-2.5e-7 %.17f', Format('%.17f', [V], FS), '-0.00000025000000000');
  Check('-2.5e-7 %.18f', Format('%.18f', [V], FS), '-0.00000025000000000');
  Check('-2.5e-7 %.15n', Format('%.15n', [V], FS), '-0.000000250000000');
  Check('-2.5e-7 %.17n', Format('%.17n', [V], FS), '-0.00000025000000000');
  Check('-2.5e-7 FloatToStr', FloatToStr(V, FS), '-2.5E-7');
  Check('-2.5e-7 G15', FloatToStrF(V, ffGeneral, 15, 0, FS), '-2.5E-7');
  Check('-2.5e-7 G16', FloatToStrF(V, ffGeneral, 16, 0, FS), '-2.5E-7');
  Check('-2.5e-7 E16', FloatToStrF(V, ffExponent, 16, 2, FS), '-2.500000000000000E-07');
end;

procedure Value22;
var
  V: Double;
begin
  V := 6.02214076e23;
  Check('6.02214076e23 %.15e', Format('%.15e', [V], FS), '6.02214076000000E+023');
  Check('6.02214076e23 %.16e', Format('%.16e', [V], FS), '6.022140760000000E+023');
  Check('6.02214076e23 %.20e', Format('%.20e', [V], FS), '6.02214076000000E+023');
  Check('6.02214076e23 %e', Format('%e', [V], FS), '6.02214076000000E+023');
  Check('6.02214076e23 FloatToStr', FloatToStr(V, FS), '6.02214076E23');
  Check('6.02214076e23 G15', FloatToStrF(V, ffGeneral, 15, 0, FS), '6.02214076E23');
  Check('6.02214076e23 G16', FloatToStrF(V, ffGeneral, 16, 0, FS), '6.02214076E23');
  Check('6.02214076e23 E16', FloatToStrF(V, ffExponent, 16, 2, FS), '6.022140760000000E+23');
end;

procedure Value23;
var
  V: Double;
begin
  V := 1.5e300;
  Check('1.5e300 %.15g', Format('%.15g', [V], FS), '1.5E300');
  Check('1.5e300 %.16g', Format('%.16g', [V], FS), '1.5E300');
  Check('1.5e300 %.19g', Format('%.19g', [V], FS), '1.5E300');
  Check('1.5e300 %.20g', Format('%.20g', [V], FS), '1.5E300');
  Check('1.5e300 %g', Format('%g', [V], FS), '1.5E300');
  Check('1.5e300 %.15e', Format('%.15e', [V], FS), '1.50000000000000E+300');
  Check('1.5e300 %.16e', Format('%.16e', [V], FS), '1.500000000000000E+300');
  Check('1.5e300 %.20e', Format('%.20e', [V], FS), '1.50000000000000E+300');
  Check('1.5e300 %e', Format('%e', [V], FS), '1.50000000000000E+300');
  Check('1.5e300 FloatToStr', FloatToStr(V, FS), '1.5E300');
  Check('1.5e300 G15', FloatToStrF(V, ffGeneral, 15, 0, FS), '1.5E300');
  Check('1.5e300 G16', FloatToStrF(V, ffGeneral, 16, 0, FS), '1.5E300');
  Check('1.5e300 E16', FloatToStrF(V, ffExponent, 16, 2, FS), '1.500000000000000E+300');
end;

procedure Exact;
var
  V: Double;
begin
  V := 0.1;
  Check('exact 0.1 %.17g', Format('%.17g', [V], FS), '0.10000000000000001');
  Check('exact 0.1 %.16g', Format('%.16g', [V], FS), '0.1');
  Check('exact 0.1 G17', FloatToStrF(V, ffGeneral, 17, 0, FS), '0.10000000000000001');
  V := 2 / 3;
  Check('exact 2/3 %.17g', Format('%.17g', [V], FS), '0.66666666666666663');
  Check('exact 2/3 %.17f', Format('%.17f', [V], FS), '0.66666666666666663');
  V := 3.141592653589793;
  Check('exact pi %.17g', Format('%.17g', [V], FS), '3.1415926535897931');
  V := 1e23;
  Check('exact 1e23 %.17e', Format('%.17e', [V], FS), '9.9999999999999992E+022');
  V := 1.7976931348623157e308;
  Check('exact max %.17e', Format('%.17e', [V], FS), '1.7976931348623157E+308');
  V := 5e-324;
  Check('exact min %.17e', Format('%.17e', [V], FS), '4.9406564584124654E-324');
  V := -2.5e-7;
  Check('exact -2.5e-7 %.17e', Format('%.17e', [V], FS), '-2.4999999999999999E-007');
end;

begin
  FS := {$ifdef FPC}DefaultFormatSettings{$else}FormatSettings{$endif};
  FS.DecimalSeparator := '.';
  FS.ThousandSeparator := ',';
  Value0;
  Value1;
  Value2;
  Value3;
  Value4;
  Value5;
  Value6;
  Value7;
  Value8;
  Value9;
  Value10;
  Value11;
  Value12;
  Value13;
  Value14;
  Value15;
  Value16;
  Value17;
  Value18;
  Value19;
  Value20;
  Value21;
  Value22;
  Value23;
  { width and argument precision reach the same conversion }
  Check('width', Format('%25.17g|%-25.17g|', [1/3, 1/3], FS), '      0.33333333333333331|0.33333333333333331      |');
  Check('star', Format('%.*g %.*g', [17, 1/3, 30, 1/3], FS), '0.33333333333333331 0.333333333333333');
  { correctly rounded where Delphi's last digits are off }
  Exact;
  if Fails <> 0 then
    Halt(1);
  WriteLn('FORMAT_FLOAT_PRECISION_OK');
end.
