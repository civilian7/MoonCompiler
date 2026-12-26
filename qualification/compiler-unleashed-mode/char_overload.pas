program char_overload;

{ Which overload takes one character: a Hangul syllable (a WideChar, since it
  has no AnsiChar), an ASCII character, a string constant, a Char variable. The
  expected lines are those of Delphi 13 Win64. }
{$ifdef FPC}{$mode unleashed}{$endif}
{$APPTYPE CONSOLE}
{$WARN IMPLICIT_STRING_CAST OFF}
{$WARN IMPLICIT_STRING_CAST_LOSS OFF}

uses
  {$ifdef FPC}SysUtils, Variants{$else}System.SysUtils, System.Variants{$endif};

const
  Hangul = '한';
  Escaped = #$D55C;
  Joined = #$D55C + '';

type
  TTaker = class
    constructor Create(const S: string); overload;
    constructor Create(P: PWideChar); overload;
    constructor Create(P: PAnsiChar); overload;
  end;

procedure Say(const Kind, S: string);
var
  C: Char;
begin
  Write(Kind, '=');
  for C in S do
    Write(IntToHex(Ord(C), 4));
  Write(' ');
end;

constructor TTaker.Create(const S: string); begin Say('string', S); end;
constructor TTaker.Create(P: PWideChar); begin Say('pwide', P); end;
constructor TTaker.Create(P: PAnsiChar); begin Say('pansi', ''); end;

{ DrawText }
procedure Draw(DC: Integer; const S: string; Count: Integer); overload; begin Say('string', S); end;
procedure Draw(DC: Integer; S: PWideChar; Count: Integer); overload; begin Say('pwide', S); end;

{ the Windows headers: no string }
procedure Api(S: PWideChar; Flags: Integer = 0); overload; begin Say('pwide', S); end;
procedure Api(S: PAnsiChar; Flags: Integer = 0); overload; begin Say('pansi', ''); end;

procedure Bytes(S: PWideChar); overload; begin Say('pwide', S); end;
procedure Bytes(const S: AnsiString); overload; begin Say('ansi', ''); end;

procedure Narrow(const S: string); overload; begin Say('string', S); end;
procedure Narrow(C: AnsiChar); overload; begin Say('ansichar', string(C)); end;

procedure Short(const S: ShortString); overload; begin Say('short', string(S)); end;
procedure Short(C: AnsiChar); overload; begin Say('ansichar', string(C)); end;

procedure Any(const V: Variant); overload; begin Say('variant', V); end;
procedure Any(const S: AnsiString); overload; begin Say('ansi', ''); end;

procedure AnyChar(const V: Variant); overload; begin Say('variant', V); end;
procedure AnyChar(C: AnsiChar); overload; begin Say('ansichar', string(C)); end;

procedure Both(C: Char); overload; begin Say('char', C); end;
procedure Both(const S: string); overload; begin Say('string', S); end;
procedure Both(C: AnsiChar); overload; begin Say('ansichar', string(C)); end;

procedure Wide(const S: WideString); overload; begin Say('widestring', S); end;
procedure Wide(S: PWideChar); overload; begin Say('pwide', S); end;
procedure Wide(const S: AnsiString); overload; begin Say('ansi', ''); end;

procedure List(const S: AnsiString); overload; begin Say('ansi', ''); end;
procedure List(const A: array of Char); overload; begin Say('open', A[0]); end;

procedure Single(S: PWideChar); begin Say('pwide', S); end;

var
  C: Char;
begin
  C := #$D55C;
  Draw(0, '한', 1); Draw(0, Hangul, 1); Draw(0, Escaped, 1); Draw(0, Joined, 1); Draw(0, '😀', 2); Draw(0, 'o', 1); Draw(0, 'ob', 2); Draw(0, C, 1); Writeln;
  TTaker.Create('한').Free; TTaker.Create('한글').Free; TTaker.Create('o').Free; Writeln;
  Api('한'); Api(Hangul, 1); Api(Joined); Api('😀'); Api('o'); Api('ob'); Writeln;
  Bytes('한'); Bytes(Joined); Bytes('한글'); Bytes('o'); Writeln;
  Narrow('한'); Narrow(Hangul); Narrow(Escaped); Narrow('o'); Narrow(C); Writeln;
  Short('o'); Writeln;
  Any('한'); Any('한글'); Any('o'); Any(C); Writeln;
  AnyChar('한'); AnyChar('o'); AnyChar(C); Writeln;
  Both('한'); Both(Joined); Both('o'); Both(C); Writeln;
  Wide('한'); Wide('한글'); Wide('o'); Writeln;
  List('한'); List(C); Writeln;
  Single('한'); Single(Joined); Single('o'); Writeln;
end.
