
{
    Implementation of mathematical routines for x86_64

    This file is part of the Free Pascal run time library.
    Copyright (c) 1999-2005 by the Free Pascal development team

    See the file COPYING.FPC, included in this distribution,
    for details about the copyright.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.

 **********************************************************************}
{-------------------------------------------------------------------------
 Using functions from AMath/DAMath libraries, which are covered by the
 following license:

 (C) Copyright 2009-2013 Wolfgang Ehrhardt

 This software is provided 'as-is', without any express or implied warranty.
 In no event will the authors be held liable for any damages arising from
 the use of this software.

 Permission is granted to anyone to use this software for any purpose,
 including commercial applications, and to alter it and redistribute it
 freely, subject to the following restrictions:

 1. The origin of this software must not be misrepresented; you must not
    claim that you wrote the original software. If you use this software in
    a product, an acknowledgment in the product documentation would be
    appreciated but is not required.

 2. Altered source versions must be plainly marked as such, and must not be
    misrepresented as being the original software.

 3. This notice may not be removed or altered from any source distribution.
----------------------------------------------------------------------------}

{$push}
{$codealign constmin=16}
const
  FPC_ABSMASK_SINGLE: array[0..1] of qword=($7fffffff7fffffff,$7fffffff7fffffff); cvar; public;
  FPC_ABSMASK_DOUBLE: array[0..1] of qword=($7fffffffffffffff,$7fffffffffffffff); cvar; public;
{$pop}
  FPC_INFINITY_DOUBLE: QWord = $7ff0000000000000;     { IEEE 754 bit representation of +oo for binary64 }

{****************************************************************************
                            FPU Control word
 ****************************************************************************}

    procedure Set8087CW(cw:word);
      begin
         default8087cw:=cw;
         asm
           fnclex
           fldcw cw
         end;
      end;


    function Get8087CW:word;assembler;
      var
        tmp: word;
      asm
        fnstcw tmp
        movw   tmp,%ax
        andl   $0xffff,%eax  { clears bits 32-63 }
      end;


    procedure SetMXCSR(w : dword);
      begin
        defaultmxcsr:=w;
        asm
{$ifdef FPUX86_HAS_AVXUNIT}
          vldmxcsr w
{$else FPUX86_HAS_AVXUNIT}
          ldmxcsr w
{$endif FPUX86_HAS_AVXUNIT}
        end;
      end;


    function GetMXCSR : dword;assembler;
      var
        _w : dword;
      asm
{$ifdef FPUX86_HAS_AVXUNIT}
        vstmxcsr _w
{$else FPUX86_HAS_AVXUNIT}
        stmxcsr _w
{$endif FPUX86_HAS_AVXUNIT}
        movl    _w,%eax
      end;


      function GetNativeFPUControlWord: TNativeFPUControlWord; {$if defined(SYSTEMINLINE)}inline;{$endif}
        begin
          result.cw8087:=Get8087CW;
          result.MXCSR:=GetMXCSR
        end;


      procedure SetNativeFPUControlWord(const cw: TNativeFPUControlWord); {$if defined(SYSTEMINLINE)}inline;{$endif}
        begin
          Set8087CW(cw.cw8087);
          SetMXCSR(cw.MXCSR);
        end;


      procedure SetSSECSR(w : dword);
        begin
          SetMXCSR(w);
        end;


    function GetSSECSR: dword;
      begin
        result:=GetMXCSR;
      end;

{****************************************************************************
                       EXTENDED data type routines
 ****************************************************************************}

    {$ifndef FPC_SYSTEM_HAS_ABS}
    {$define FPC_SYSTEM_HAS_ABS}
    function fpc_abs_real(d : ValReal) : ValReal;compilerproc;
{$ifndef cpullvm}
    begin
      { Function is handled internal in the compiler }
      runerror(207);
      result:=0;
{$else not cpullvm}
    assembler;
    asm
      fldt d
      fabs
{$endif not cpullvm}
    end;
    {$endif FPC_SYSTEM_HAS_ABS}
    {$ifndef FPC_SYSTEM_HAS_SQR}
    {$define FPC_SYSTEM_HAS_SQR}
    function fpc_sqr_real(d : ValReal) : ValReal;compilerproc;
{$ifndef cpullvm}
    begin
      { Function is handled internal in the compiler }
      runerror(207);
      result:=0;
{$else not cpullvm}
    begin
      fpc_sqr_real:=d*d;
{$endif not cpullvm}
    end;
    {$endif FPC_SYSTEM_HAS_SQR}
    {$ifndef FPC_SYSTEM_HAS_SQRT}
    {$define FPC_SYSTEM_HAS_SQRT}
    function fpc_sqrt_real(d : ValReal) : ValReal;compilerproc;
{$ifndef cpullvm}
    begin
      { Function is handled internal in the compiler }
      runerror(207);
      result:=0;
{$else not cpullvm}
    assembler;
    asm
      fldt d
      fsqrt
{$endif not cpullvm}
    end;
    {$endif FPC_SYSTEM_HAS_SQRT}

{$ifdef FPC_HAS_TYPE_EXTENDED}

    {$ifndef FPC_SYSTEM_HAS_ARCTAN}
    {$define FPC_SYSTEM_HAS_ARCTAN}
    function fpc_arctan_real(d : ValReal) : ValReal;compilerproc;
{$ifndef cpullvm}
    begin
      { Function is handled internal in the compiler }
      runerror(207);
      result:=0;
{$else not cpullvm}
    assembler;
    asm
      fldt d
      fld1
      fpatan
{$endif not cpullvm}
    end;
    {$endif FPC_SYSTEM_HAS_ARCTAN}
    {$ifndef FPC_SYSTEM_HAS_LN}
    {$define FPC_SYSTEM_HAS_LN}
    function fpc_ln_real(d : ValReal) : ValReal;compilerproc;
{$ifndef cpullvm}
    begin
      { Function is handled internal in the compiler }
      runerror(207);
      result:=0;
{$else not cpullvm}
    assembler;
    asm
      fldln2
      fldt d
      fyl2x
{$endif not cpullvm}
    end;
    {$endif FPC_SYSTEM_HAS_LN}
    {$ifndef FPC_SYSTEM_HAS_SIN}
    {$define FPC_SYSTEM_HAS_SIN}
    function fpc_sin_real(d : ValReal) : ValReal;compilerproc;
{$ifndef cpullvm}
    begin
      { Function is handled internal in the compiler }
      runerror(207);
      result:=0;
{$else not cpullvm}
    assembler;
    asm
      fldt d
      fsin
{$endif not cpullvm}
    end;
    {$endif FPC_SYSTEM_HAS_SIN}
    {$ifndef FPC_SYSTEM_HAS_COS}
    {$define FPC_SYSTEM_HAS_COS}
    function fpc_cos_real(d : ValReal) : ValReal;compilerproc;
{$ifndef cpullvm}
    begin
      { Function is handled internal in the compiler }
      runerror(207);
      result:=0;
{$else not cpullvm}
    assembler;
    asm
      fldt d
      fcos
{$endif not cpullvm}
    end;
    {$endif FPC_SYSTEM_HAS_COS}

    {$ifndef FPC_SYSTEM_HAS_EXP}
    {$define FPC_SYSTEM_HAS_EXP}
    { exp function adapted from AMath library (C) Copyright 2009-2013 Wolfgang Ehrhardt
      * translated into AT&T syntax
      + PIC support
      * return +Inf/0 for +Inf/-Inf input, instead of NaN }
    function fpc_exp_real(d : ValReal) : ValReal;assembler;compilerproc;
      const
        ln2hi: double=6.9314718036912382E-001;
        ln2lo: double=1.9082149292705877E-010;
        large: single=24576.0;
        two:   single=2.0;
        half:  single=0.5;
      asm
            fldt        d
            fldl2e
            fmul        %st(1),%st        { z = d * log2(e) }
            frndint
          { Calculate frac(z) using modular arithmetic to avoid precision loss }
            fldl        ln2hi(%rip)
            fmul        %st(1),%st
            fsubrp      %st,%st(2)
            fldl        ln2lo(%rip)
            fmul        %st(1),%st
            fsubrp      %st,%st(2)
            fxch        %st(1)            { (d-int(z)*ln2_hi)-int(z)*ln2_lo }
            fldl2e
            fmulp       %st,%st(1)        { frac(z) }

          { Above calculation can yield |frac(z)|>1, particularly when rounding mode
            is not "round to nearest". f2xm1 is undefined in that case, so it's
            necessary to check }
            fld         %st
            fabs
            fld1
            fcomip      %st(1),%st(0)
            fstp        %st
            jp          .L3               { NaN }
            jae         .L1               { |frac(z)| <= 1, good }

            fld         %st(1)
            fabs
            flds        large(%rip)
            fcomip      %st(1),%st(0)
            fstp        %st
            jb          .L3               { int(z) >= 24576 }
   .L0:
            { Calculate 2**frac(z)-1 as N*(N+2), where N=2**(frac(z)/2)-1 }
            fmuls       half(%rip)
            f2xm1
            fld         %st
            fadds       two(%rip)
            fmulp       %st,%st(1)
            jmp         .L2
   .L3:
            fstp        %st               { pop frac(z) and load 0 }
            fldz
   .L1:
            f2xm1
   .L2:
            fld1
            faddp       %st,%st(1)
            fscale
            fstp        %st(1)
      end;
    {$endif FPC_SYSTEM_HAS_EXP}


    {$ifndef FPC_SYSTEM_HAS_FRAC}
    {$define FPC_SYSTEM_HAS_FRAC}
    function fpc_frac_real(d : ValReal) : ValReal;assembler;compilerproc;
      var
        oldcw,newcw: word;
      asm
            fnstcw oldcw
            fldt d
            movw oldcw,%cx
            orw $0x0c00,%cx
            movw %cx,newcw
            fldcw newcw
            fld %st
            frndint
            fsubrp %st,%st(1)
            fwait
            fldcw oldcw
      end;
    {$endif FPC_SYSTEM_HAS_FRAC}


    {$ifndef FPC_SYSTEM_HAS_INT}
    {$define FPC_SYSTEM_HAS_INT}
    function fpc_int_real(d : ValReal) : ValReal;assembler;compilerproc;
      var
        oldcw,newcw: word;
      asm
            fnstcw oldcw
            movw oldcw,%cx
            orw $0x0c00,%cx
            movw %cx,newcw
            fldcw newcw
            fldt d
            frndint
            fwait
            fldcw oldcw
      end;
    {$endif FPC_SYSTEM_HAS_INT}


    {$ifndef FPC_SYSTEM_HAS_TRUNC}
    {$define FPC_SYSTEM_HAS_TRUNC}
    function fpc_trunc_real(d : ValReal) : int64;assembler;compilerproc;
      var
        oldcw,
        newcw : word;
        res   : int64;
      asm
        fnstcw oldcw
        movw oldcw,%cx
        orw $0x0c00,%cx
        movw %cx,newcw
        fldcw newcw
        fldt d
        fistpq res
        fwait
        movq res,%rax
        fldcw oldcw
      end;
    {$endif FPC_SYSTEM_HAS_TRUNC}


    {$ifndef FPC_SYSTEM_HAS_ROUND}
    {$define FPC_SYSTEM_HAS_ROUND}
    function fpc_round_real(d : ValReal) : int64;assembler;compilerproc;
      var
        res   : int64;
      asm
        fldt d
        fistpq res
        fwait
        movq res,%rax
      end;
    {$endif FPC_SYSTEM_HAS_ROUND}

{$else FPC_HAS_TYPE_EXTENDED}

    {$ifndef FPC_SYSTEM_HAS_INT}
    {$define FPC_SYSTEM_HAS_INT}
    function fpc_int_real(d : ValReal) : ValReal;compilerproc; assembler; nostackframe;
      asm
        pextrw    $3, %xmm0, %eax { eax = d[48:63] }
        and       $0x7ff0,%ax
        cmp       $0x4330,%ax
        jge       .L0
        cvttsd2si %xmm0,  %rax
        cvtsi2sd  %rax,   %xmm0
    .L0:
      end;
    {$endif FPC_SYSTEM_HAS_INT}

    {$ifndef FPC_SYSTEM_HAS_TRUNC}
    {$define FPC_SYSTEM_HAS_TRUNC}
    function fpc_trunc_real(d : ValReal) : int64;compilerproc; assembler; nostackframe;
      asm
        cvttsd2si   %xmm0,%rax;
      end;
    {$endif FPC_SYSTEM_HAS_TRUNC}

    {$ifndef FPC_SYSTEM_HAS_ROUND}
    {$define FPC_SYSTEM_HAS_ROUND}
    function fpc_round_real(d : ValReal) : int64;compilerproc; assembler; nostackframe;
      asm
        cvtsd2si   %xmm0,%rax;
      end;
    {$endif FPC_SYSTEM_HAS_ROUND}

    {$ifndef FPC_SYSTEM_HAS_FRAC}
    {$define FPC_SYSTEM_HAS_FRAC}
    function fpc_frac_real(d: ValReal) : ValReal;compilerproc; assembler; nostackframe;
      asm
        { Windows defines %xmm4 and %xmm5 as first non-parameter volatile registers;
          on SYSV systems all are considered as such, so use %xmm4 }
        pextrw    $3, %xmm0, %eax { eax = d[48:63] }
        movapd    %xmm0,  %xmm4
        and       $0x7ff0,%ax
        cmp       $0x4330,%ax
        jge       .L0
        cvttsd2si %xmm0,  %rax
        cvtsi2sd  %rax,   %xmm4
  .L0:
        subsd     %xmm4,  %xmm0
      end;
    {$endif FPC_SYSTEM_HAS_FRAC}

    {$ifndef FPC_SYSTEM_HAS_EXP}
    {$define FPC_SYSTEM_HAS_EXP}

{$push}
{$codealign constmin=16}
  const
    { For J = 0..127: Value is the double next to 2^(J/128), Tail what it lacks:
      2^(J/128) = Value*(1+Tail). As bits, so that they do not depend on how a
      compiler reads decimals; qualification/rtl-exp/run_gate.py computes them
      again. }
    FPC_EXP_TABLE: array[0..127] of packed record Tail, Value: int64; end = (
      (Tail:$0000000000000000;Value:$3ff0000000000000),(Tail:$3c9b3b4f1a88bf6e;Value:$3ff0163da9fb3335),
      (Tail:$bc7160139cd8dc5d;Value:$3ff02c9a3e778061),(Tail:$bc905e7a108766d1;Value:$3ff04315e86e7f85),
      (Tail:$3c8cd2523567f613;Value:$3ff059b0d3158574),(Tail:$bc8bce8023f98efa;Value:$3ff0706b29ddf6de),
      (Tail:$3c60f74e61e6c861;Value:$3ff0874518759bc8),(Tail:$3c90a3e45b33d399;Value:$3ff09e3ecac6f383),
      (Tail:$3c979aa65d837b6d;Value:$3ff0b5586cf9890f),(Tail:$3c8eb51a92fdeffc;Value:$3ff0cc922b7247f7),
      (Tail:$3c3ebe3d702f9cd1;Value:$3ff0e3ec32d3d1a2),(Tail:$bc6a033489906e0b;Value:$3ff0fb66affed31b),
      (Tail:$bc9556522a2fbd0e;Value:$3ff11301d0125b51),(Tail:$bc5080ef8c4eea55;Value:$3ff12abdc06c31cc),
      (Tail:$bc91c923b9d5f416;Value:$3ff1429aaea92de0),(Tail:$3c80d3e3e95c55af;Value:$3ff15a98c8a58e51),
      (Tail:$bc801b15eaa59348;Value:$3ff172b83c7d517b),(Tail:$bc8f1ff055de323d;Value:$3ff18af9388c8dea),
      (Tail:$3c8b898c3f1353bf;Value:$3ff1a35beb6fcb75),(Tail:$bc96d99c7611eb26;Value:$3ff1bbe084045cd4),
      (Tail:$3c9aecf73e3a2f60;Value:$3ff1d4873168b9aa),(Tail:$bc8fe782cb86389d;Value:$3ff1ed5022fcd91d),
      (Tail:$3c8a6f4144a6c38d;Value:$3ff2063b88628cd6),(Tail:$3c807a05b0e4047d;Value:$3ff21f49917ddc96),
      (Tail:$3c968efde3a8a894;Value:$3ff2387a6e756238),(Tail:$3c875e18f274487d;Value:$3ff251ce4fb2a63f),
      (Tail:$3c80472b981fe7f2;Value:$3ff26b4565e27cdd),(Tail:$bc96b87b3f71085e;Value:$3ff284dfe1f56381),
      (Tail:$3c82f7e16d09ab31;Value:$3ff29e9df51fdee1),(Tail:$bc3d219b1a6fbffa;Value:$3ff2b87fd0dad990),
      (Tail:$3c8b3782720c0ab4;Value:$3ff2d285a6e4030b),(Tail:$3c6e149289cecb8f;Value:$3ff2ecafa93e2f56),
      (Tail:$3c834d754db0abb6;Value:$3ff306fe0a31b715),(Tail:$3c864201e2ac744c;Value:$3ff32170fc4cd831),
      (Tail:$3c8fdd395dd3f84a;Value:$3ff33c08b26416ff),(Tail:$bc86a3803b8e5b04;Value:$3ff356c55f929ff1),
      (Tail:$bc924aedcc4b5068;Value:$3ff371a7373aa9cb),(Tail:$bc9907f81b512d8e;Value:$3ff38cae6d05d866),
      (Tail:$bc71d1e83e9436d2;Value:$3ff3a7db34e59ff7),(Tail:$bc991919b3ce1b15;Value:$3ff3c32dc313a8e5),
      (Tail:$3c859f48a72a4c6d;Value:$3ff3dea64c123422),(Tail:$bc9312607a28698a;Value:$3ff3fa4504ac801c),
      (Tail:$bc58a78f4817895b;Value:$3ff4160a21f72e2a),(Tail:$bc7c2c9b67499a1b;Value:$3ff431f5d950a897),
      (Tail:$3c4363ed60c2ac11;Value:$3ff44e086061892d),(Tail:$3c9666093b0664ef;Value:$3ff46a41ed1d0057),
      (Tail:$3c6ecce1daa10379;Value:$3ff486a2b5c13cd0),(Tail:$3c93ff8e3f0f1230;Value:$3ff4a32af0d7d3de),
      (Tail:$3c7690cebb7aafb0;Value:$3ff4bfdad5362a27),(Tail:$3c931dbdeb54e077;Value:$3ff4dcb299fddd0d),
      (Tail:$bc8f94340071a38e;Value:$3ff4f9b2769d2ca7),(Tail:$bc87deccdc93a349;Value:$3ff516daa2cf6642),
      (Tail:$bc78dec6bd0f385f;Value:$3ff5342b569d4f82),(Tail:$bc861246ec7b5cf6;Value:$3ff551a4ca5d920f),
      (Tail:$3c93350518fdd78e;Value:$3ff56f4736b527da),(Tail:$3c7b98b72f8a9b05;Value:$3ff58d12d497c7fd),
      (Tail:$3c9063e1e21c5409;Value:$3ff5ab07dd485429),(Tail:$3c34c7855019c6ea;Value:$3ff5c9268a5946b7),
      (Tail:$3c9432e62b64c035;Value:$3ff5e76f15ad2148),(Tail:$bc8ce44a6199769f;Value:$3ff605e1b976dc09),
      (Tail:$bc8c33c53bef4da8;Value:$3ff6247eb03a5585),(Tail:$bc845378892be9ae;Value:$3ff6434634ccc320),
      (Tail:$bc93cedd78565858;Value:$3ff6623882552225),(Tail:$3c5710aa807e1964;Value:$3ff68155d44ca973),
      (Tail:$bc93b3efbf5e2228;Value:$3ff6a09e667f3bcd),(Tail:$bc6a12ad8734b982;Value:$3ff6c012750bdabf),
      (Tail:$bc6367efb86da9ee;Value:$3ff6dfb23c651a2f),(Tail:$bc80dc3d54e08851;Value:$3ff6ff7df9519484),
      (Tail:$bc781f647e5a3ecf;Value:$3ff71f75e8ec5f74),(Tail:$bc86ee4ac08b7db0;Value:$3ff73f9a48a58174),
      (Tail:$bc8619321e55e68a;Value:$3ff75feb564267c9),(Tail:$3c909ccb5e09d4d3;Value:$3ff780694fde5d3f),
      (Tail:$bc7b32dcb94da51d;Value:$3ff7a11473eb0187),(Tail:$3c94ecfd5467c06b;Value:$3ff7c1ed0130c132),
      (Tail:$3c65ebe1abd66c55;Value:$3ff7e2f336cf4e62),(Tail:$bc88a1c52fb3cf42;Value:$3ff80427543e1a12),
      (Tail:$bc9369b6f13b3734;Value:$3ff82589994cce13),(Tail:$bc805e843a19ff1e;Value:$3ff8471a4623c7ad),
      (Tail:$bc94d450d872576e;Value:$3ff868d99b4492ed),(Tail:$3c90ad675b0e8a00;Value:$3ff88ac7d98a6699),
      (Tail:$3c8db72fc1f0eab4;Value:$3ff8ace5422aa0db),(Tail:$bc65b6609cc5e7ff;Value:$3ff8cf3216b5448c),
      (Tail:$3c7bf68359f35f44;Value:$3ff8f1ae99157736),(Tail:$bc93091fa71e3d83;Value:$3ff9145b0b91ffc6),
      (Tail:$bc5da9b88b6c1e29;Value:$3ff93737b0cdc5e5),(Tail:$bc6c23f97c90b959;Value:$3ff95a44cbc8520f),
      (Tail:$bc92434322f4f9aa;Value:$3ff97d829fde4e50),(Tail:$bc85ca6cd7668e4b;Value:$3ff9a0f170ca07ba),
      (Tail:$3c71affc2b91ce27;Value:$3ff9c49182a3f090),(Tail:$3c6dd235e10a73bb;Value:$3ff9e86319e32323),
      (Tail:$bc87c50422622263;Value:$3ffa0c667b5de565),(Tail:$3c8b1c86e3e231d5;Value:$3ffa309bec4a2d33),
      (Tail:$bc91bbd1d3bcbb15;Value:$3ffa5503b23e255d),(Tail:$3c90cc319cee31d2;Value:$3ffa799e1330b358),
      (Tail:$3c8469846e735ab3;Value:$3ffa9e6b5579fdbf),(Tail:$bc82dfcd978e9db4;Value:$3ffac36bbfd3f37a),
      (Tail:$3c8c1a7792cb3387;Value:$3ffae89f995ad3ad),(Tail:$bc907b8f4ad1d9fa;Value:$3ffb0e07298db666),
      (Tail:$bc55c3d956dcaeba;Value:$3ffb33a2b84f15fb),(Tail:$bc90a40e3da6f640;Value:$3ffb59728de5593a),
      (Tail:$bc68d6f438ad9334;Value:$3ffb7f76f2fb5e47),(Tail:$bc91eee26b588a35;Value:$3ffba5b030a1064a),
      (Tail:$3c74ffd70a5fddcd;Value:$3ffbcc1e904bc1d2),(Tail:$bc91bdfbfa9298ac;Value:$3ffbf2c25bd71e09),
      (Tail:$3c736eae30af0cb3;Value:$3ffc199bdd85529c),(Tail:$3c8ee3325c9ffd94;Value:$3ffc40ab5fffd07a),
      (Tail:$3c84e08fd10959ac;Value:$3ffc67f12e57d14b),(Tail:$3c63cdaf384e1a67;Value:$3ffc8f6d9406e7b5),
      (Tail:$3c676b2c6c921968;Value:$3ffcb720dcef9069),(Tail:$bc808a1883ccb5d2;Value:$3ffcdf0b555dc3fa),
      (Tail:$bc8fad5d3ffffa6f;Value:$3ffd072d4a07897c),(Tail:$bc900dae3875a949;Value:$3ffd2f87080d89f2),
      (Tail:$3c74a385a63d07a7;Value:$3ffd5818dcfba487),(Tail:$bc82919e2040220f;Value:$3ffd80e316c98398),
      (Tail:$3c8e5a50d5c192ac;Value:$3ffda9e603db3285),(Tail:$3c843a59ac016b4b;Value:$3ffdd321f301b460),
      (Tail:$bc82d52107b43e1f;Value:$3ffdfc97337b9b5f),(Tail:$bc892ab93b470dc9;Value:$3ffe264614f5a129),
      (Tail:$3c74b604603a88d3;Value:$3ffe502ee78b3ff6),(Tail:$3c83c5ec519d7271;Value:$3ffe7a51fbc74c83),
      (Tail:$bc8ff7128fd391f0;Value:$3ffea4afa2a490da),(Tail:$bc8dae98e223747d;Value:$3ffecf482d8e67f1),
      (Tail:$3c8ec3bc41aa2008;Value:$3ffefa1bee615a27),(Tail:$3c842b94c3a9eb32;Value:$3fff252b376bba97),
      (Tail:$3c8a64a931d185ee;Value:$3fff50765b6e4540),(Tail:$bc8e37bae43be3ed;Value:$3fff7bfdad9cbe14),
      (Tail:$3c77893b4d91cd9d;Value:$3fffa7c1819e90d8),(Tail:$3c5305c14160cc89;Value:$3fffd3c22b8f71f1)
    );
{$pop}
    FPC_EXP_INVSTEP: int64 = $40671547652b82fe;  { 128/ln(2) }
    { ln(2)/128 in two parts; the first has 35 bits: its product with an integer
      below 2^18 is exact }
    FPC_EXP_STEP_HI: int64 = $3f762e42fefc0000;
    FPC_EXP_STEP_LO: int64 = $bd3c610ca86c3899;
    FPC_EXP_C2: Double = 0.5;                    { 1/2!, 1/3!, 1/4!, 1/5! }
    FPC_EXP_C3: int64 = $3fc5555555555555;
    FPC_EXP_C4: int64 = $3fa5555555555555;
    FPC_EXP_C5: int64 = $3f81111111111111;
    FPC_EXP_ONE: Double = 1.0;
    FPC_EXP_MAX: int64 = $40862e42fefa39ef;      { 709.782712893384: the last one with a finite result }
    FPC_EXP_MIN: int64 = $c0874910d52d3052;      { -745.1332191019412: the first one below half the smallest double }
    FPC_EXP_2P64: int64 = $43f0000000000000;     { 2^64, 2^-64 }
    FPC_EXP_2M64: int64 = $3bf0000000000000;

    function fpc_exp_real(d : ValReal) : ValReal; compilerproc; assembler; nostackframe;
      { e^d in three factors, d = (128*M + J)*ln(2)/128 + R with |R| <= ln(2)/256:

          e^d = 2^M * 2^(J/128) * e^R

        2^M goes into the exponent, 2^(J/128) comes from the table with the part
        that a double does not hold, and e^R-1 is its Taylor polynomial up to R^5
        (the next term is below 2^-60). Everything but the last addition is small
        next to the result, so the error is little more than its rounding: 0.51
        ulp, below 0.8 ulp where the result is subnormal.

        Uses only registers that are volatile in the Windows and SysV ABIs. }
      asm
        movq      %xmm0, %rax
        shrq      $32, %rax
        andl      $0x7fffffff, %eax
        subl      $0x3c900000, %eax
        xorl      %r8d, %r8d
        cmpl      $0x03f60000, %eax
        jae       .LSpecial             { not 2^-54 <= |d| < 704 }
    .LReduce:
        movsd     FPC_EXP_INVSTEP(%rip), %xmm1
        mulsd     %xmm0, %xmm1
        cvtsd2si  %xmm1, %eax           { 128*M + J }
        xorps     %xmm1, %xmm1
        cvtsi2sd  %eax, %xmm1
        movsd     FPC_EXP_STEP_HI(%rip), %xmm2
        mulsd     %xmm1, %xmm2
        subsd     %xmm2, %xmm0          { exact }
        mulsd     FPC_EXP_STEP_LO(%rip), %xmm1
        subsd     %xmm1, %xmm0          { R }

        movl      %eax, %ecx
        andl      $127, %ecx            { J }
        sarl      $7, %eax              { M }
        shlq      $4, %rcx
        shlq      $52, %rax
        leaq      FPC_EXP_TABLE(%rip), %rdx
        addq      8(%rdx,%rcx), %rax
        addq      %r8, %rax             { bits of 2^M * Value }

        movapd    %xmm0, %xmm1
        mulsd     %xmm1, %xmm1          { R^2 }
        movsd     FPC_EXP_C3(%rip), %xmm2
        mulsd     %xmm0, %xmm2
        addsd     FPC_EXP_C2(%rip), %xmm2
        movsd     FPC_EXP_C5(%rip), %xmm3
        mulsd     %xmm0, %xmm3
        addsd     FPC_EXP_C4(%rip), %xmm3
        mulsd     %xmm1, %xmm3
        addsd     %xmm3, %xmm2          { C2 + C3*R + C4*R^2 + C5*R^3 }
        mulsd     %xmm1, %xmm2
        addsd     (%rdx,%rcx), %xmm0
        addsd     %xmm2, %xmm0          { (1+Tail)*e^R - 1 }
        movq      %rax, %xmm1
        mulsd     %xmm1, %xmm0
        addsd     %xmm1, %xmm0
        testq     %r8, %r8
        jnz       .LScale
        ret

        .balign   16
    .LSpecial:
        jl        .LTiny
        ucomisd   %xmm0, %xmm0
        jp        .LDone                { NaN }
        comisd    FPC_EXP_MAX(%rip), %xmm0
        ja        .LOverflow
        comisd    FPC_EXP_MIN(%rip), %xmm0
        jbe       .LUnderflow
        { the result can be subnormal, or 2^M too large for a double: calculate
          it with another exponent }
        movq      $0x0400000000000000, %r8 { 64 shl 52 }
        movq      %xmm0, %rax
        testq     %rax, %rax
        js        .LReduce
        negq      %r8
        jmp       .LReduce
    .LScale:
        js        .LScaleUp
        mulsd     FPC_EXP_2M64(%rip), %xmm0
        ret
    .LScaleUp:
        mulsd     FPC_EXP_2P64(%rip), %xmm0
        ret
    .LTiny:
        addsd     FPC_EXP_ONE(%rip), %xmm0
        ret
    .LOverflow:
        movsd     FPC_INFINITY_DOUBLE(%rip), %xmm0
        ret
    .LUnderflow:
        xorpd     %xmm0, %xmm0
    .LDone:
      end;
    {$endif FPC_SYSTEM_HAS_EXP}

{$endif FPC_HAS_TYPE_EXTENDED}
