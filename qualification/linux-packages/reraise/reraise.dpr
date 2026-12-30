program reraise;
{ "raise" of a handler from inside the scope of an "autofree" variable: the variable is freed, then the exception goes on
  to the next handler, alone and with other exceptions being handled around it }
{$MODE DELPHI}
{$MODESWITCH INLINEVARS+}
{$MODESWITCH AUTOFREE+}
uses
  SysUtils;

type
  TNoted = class
    FName: string;
    constructor Create(const AName: string);
    destructor Destroy; override;
  end;

  TFirst = class(Exception)
    destructor Destroy; override;
  end;

  TSecond = class(Exception);

var
  Log: string;

constructor TNoted.Create(const AName: string);
begin
  FName := AName;
end;

destructor TNoted.Destroy;
begin
  Log := Log + ' free-' + FName;
  { an exception of its own, handled here }
  try
    raise TSecond.Create('inner');
  except
    on E: TSecond do
      Log := Log + '*';
  end;
  inherited;
end;

destructor TFirst.Destroy;
begin
  Log := Log + ' gone';
  inherited;
end;

procedure Fail(AKind: Integer);
begin
  try
    raise TFirst.Create('first');
  except
    on E: TFirst do
      case AKind of
        0: raise;
        1: begin
             var A := autofree TNoted.Create('a');
             raise;
           end;
        2: begin
             var A := autofree TNoted.Create('a');
             begin
               var B := autofree TNoted.Create('b');
               if B.FName = 'b' then
                 raise;
             end;
           end;
        3: begin
             var A := autofree TNoted.Create('a');
             raise TSecond.Create('second');
           end;
        4: begin
             begin
               var A := autofree TNoted.Create('a');
             end;
             raise;
           end;
      end;
  end;
end;

procedure FailInDefault;
begin
  try
    raise TFirst.Create('first');
  except
    var A := autofree TNoted.Create('a');
    raise;
  end;
end;

{ inside the handler of another exception, which stays }
procedure Around(AKind: Integer);
begin
  try
    raise TSecond.Create('outer');
  except
    on O: TSecond do
    begin
      try
        Fail(AKind);
      except
        on E: Exception do
          Log := Log + ' in:' + E.Message;
      end;
      Log := Log + ' ' + O.Message;
      var C := autofree TNoted.Create('c');
      raise;
    end;
  end;
end;

procedure Tell(const AName: string; AWork: Integer);
begin
  Log := '';
  try
    if AWork < 10 then
      Fail(AWork)
    else if AWork = 10 then
      FailInDefault
    else
      Around(AWork - 20);
    Log := Log + ' nothing';
  except
    on E: Exception do
      Log := Log + ' ' + E.ClassName + ':' + E.Message;
  end;
  WriteLn(AName, Log);
end;

begin
  for var I := 0 to 4 do
    Tell(IntToStr(I), I);
  Tell('default', 10);
  for var I := 0 to 4 do
    Tell('around ' + IntToStr(I), 20 + I);
  WriteLn('stack empty ', ExceptObject = nil);
end.
