program align_on_delphi;

{ $ALIGN ON and $A+ are Delphi's $A8 in unleashed code: a record mirroring a C header (WSABUF: a
  4-byte length, then a pointer) has its pointer at offset 8 and is 16 bytes. They were FPC's 4
  (pointer at 4, 12 bytes): Winsock took the length as part of the pointer and failed with WSAEFAULT. }
{$mode unleashed}

type
{$ALIGN ON}
  TOn = record
    Len: Cardinal;
    Buf: Pointer;
  end;
{$A+}
  TPlus = record
    Len: Cardinal;
    Buf: Pointer;
  end;
{$ALIGN OFF}
  TOff = record
    Len: Cardinal;
    Buf: Pointer;
  end;

var
  On: TOn;
  Plus: TPlus;

begin
  WriteLn(SizeOf(TOn), ' ', PtrUInt(@On.Buf) - PtrUInt(@On), ' ', SizeOf(TPlus), ' ',
    PtrUInt(@Plus.Buf) - PtrUInt(@Plus), ' ', SizeOf(TOff));
end.
