{
    This file is part of the MoonCompiler run time library.

    The delay-load helper of a run-time package.

    See the file COPYING.FPC, included in this distribution,
    for details about the copyright.

 **********************************************************************}
unit sysdelay;
{$mode objfpc}{$H+}

{ A function imported "delayed" jumps to FPC_DELAY_LOAD on its first call
  (psub.emit_delayed_import). A program gets the helper from its startup code
  (sysinit); a package has no startup code, so the compiler links this unit
  into every package it builds as the package's own copy: the helper is
  referenced as a raw symbol and resolves the calling image's own entries, so
  it is never imported from another package. Not for a package's "contains":
  each image has one. }

  interface

{$ifdef CPUX86_64}
{$i delayedh.inc}
{$endif}

  implementation

{$ifdef CPUX86_64}
{$i delayed.inc}
{$endif}

end.
