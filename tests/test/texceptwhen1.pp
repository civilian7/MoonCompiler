{$mode unleashed}{$modeswitch classicprocvars}
program texceptwhen1; uses sysutils;
var Log, Tmp: string;
type EDb = class(Exception) Code: Integer; constructor Create(C: Integer); end; EUp = class(EDb) end;
constructor EDb.Create(C: Integer); begin inherited Create('db' + IntToStr(C)); Code := C; end;
function Retry(C: Integer): Boolean; begin begin WriteStr(Tmp, '?'); Log := Log + Tmp; end; Result := C > 100; end;
procedure Go(N: Integer);
begin
  try
    try
      case N of
        0: raise EDb.Create(5);
        1: raise EDb.Create(1205);
        2: raise EUp.Create(7);
        3: raise Exception.Create('plain');
        4: raise EConvertError.Create('conv');
        5: raise EAbort.Create('stop');
        6: raise EInOutError.Create('io');
      end;
      begin WriteStr(Tmp, 'none'); Log := Log + Tmp; Log := Log + '|'; end;
    except
      on EInOutError do begin WriteStr(Tmp, 'io first'); Log := Log + Tmp; Log := Log + '|'; end;
      on E: EDb when E.Code = 1205 do begin WriteStr(Tmp, 'deadlock '); Log := Log + Tmp; WriteStr(Tmp, E.Message); Log := Log + Tmp; Log := Log + '|'; end;
      on E: EDb when Retry(E.Code) do begin WriteStr(Tmp, 'retry'); Log := Log + Tmp; Log := Log + '|'; end;
      on E: EUp do begin WriteStr(Tmp, 'up '); Log := Log + Tmp; WriteStr(Tmp, E.Code); Log := Log + Tmp; Log := Log + '|'; end;
      on EConvertError do begin WriteStr(Tmp, 'conv'); Log := Log + Tmp; Log := Log + '|'; end;
      on E: Exception when E.Message = 'plain' do begin begin WriteStr(Tmp, 'plain'); Log := Log + Tmp; Log := Log + '|'; end; raise; end;
    end;
  except
    on E: Exception do begin WriteStr(Tmp, 'outer '); Log := Log + Tmp; WriteStr(Tmp, E.ClassName); Log := Log + Tmp; WriteStr(Tmp, ' '); Log := Log + Tmp; WriteStr(Tmp, E.Message); Log := Log + Tmp; Log := Log + '|'; end;
  end;
end;
function Src(N: Integer): string;
begin
  case N of 0: raise EDb.Create(1); 1: raise EDb.Create(2); 2: raise EAbort.Create('x'); end;
  Result := 'fine';
end;
function Val(N: Integer): string;
begin
  Result := try Src(N) except on E: EDb when E.Code = 1 do 'one' + E.Message; on E: EDb do 'db'; else 'other';
end;
procedure Els;
begin
  for var I := 0 to 3 do
    try
      raise EDb.Create(I);
    except
      on E: EDb when E.Code = 1 do Continue;
      on E: EDb when E.Code = 3 do Break;
      else begin WriteStr(Tmp, 'else '); Log := Log + Tmp; WriteStr(Tmp, I); Log := Log + Tmp; Log := Log + '|'; end;
    end;
end;
var E: Integer;
begin
  for var I := 0 to 7 do Go(I);
  for var I := 0 to 3 do begin WriteStr(Tmp, Val(I)); Log := Log + Tmp; Log := Log + '|'; end;
  Els;
  if Log <> '?outer EDb db5|deadlock db1205|?up 7|plain|outer Exception plain|conv|outer EAbort stop|io first|none|onedb1|db|other|fine|else 0|else 2|' then
    begin writeln(Log); Halt(1); end;
end.
