program nested_in_anonymous;
{$mode unleashed}
{ Routines nested in an anonymous function read and write what the function
  captures: through its capturer, not through the frame of the routine around
  it, which is gone when the function runs. }
type
  TShow = reference to procedure(AStart: Integer);
  TGet = reference to function: Integer;
  TStep = reference to function(AStep: Integer): Integer;

  TBox = class
    Width: Integer;
    function Make(AParam: Integer): TGet;
    function Deep(AParam: Integer): TGet;
  end;

{ overwrites the stack the routine that made a function had }
procedure Dirty;
var
  Junk: array[0..255] of Int64;
begin
  for var I := 0 to High(Junk) do
    Junk[I] := 7777;
  if Junk[3] = 1 then
    Writeln('never');
end;

function Direct: TShow;
begin
  var Count := 5;
  var Names: TArray<string> := ['a', 'b'];
  Result := procedure(AStart: Integer)

      function Inner(APlace: Integer): Integer;
      begin
        Result := APlace + Count;
      end;

    begin
      Writeln(Count, ' ', Inner(AStart), ' ', Length(Names));
    end;
end;

{ only the nested routine uses them; it writes one }
function OnlyNested(AParam: Integer): TShow;
var
  Total: Integer;
  Title: string;
begin
  Total := 100;
  Title := 't' + 'x';
  Result := procedure(AStart: Integer)
    var
      Own: Integer;

      procedure Add(AValue: Integer);

        procedure Deeper;
        begin
          Inc(Total, AValue + AParam);
          Inc(Own);
        end;

      begin
        Deeper;
        if AValue > 1 then
          Add(AValue - 1);
      end;

      function Name: string;
      begin
        Result := Title + '!';
      end;

    begin
      Own := 0;
      Add(AStart);
      Writeln(Total, ' ', Own, ' ', Name);
    end;
end;

{ Self and a field, from a nested routine }
function TBox.Make(AParam: Integer): TGet;
begin
  Result := function: Integer

      function Area: Integer;
      begin
        Result := Width * AParam + Self.Width;
      end;

    begin
      Result := Area;
    end;
end;

{ an anonymous function in a nested routine in an anonymous function }
function TBox.Deep(AParam: Integer): TGet;
begin
  var Base := 1000;
  Result := function: Integer
    var
      Local: Integer;

      function Middle(AStep: Integer): TGet;
      begin
        Result := function: Integer

            function Last: Integer;
            begin
              Result := Base + Local + AStep + AParam + Width;
            end;

          begin
            Inc(Local);
            Result := Last;
          end;
      end;

    begin
      Local := 10;
      var Get := Middle(100);
      Dirty;
      Result := Get();
      Result := Get() + Result * 10000;
    end;
end;

{ a named nested routine as a method reference, with a routine of its own }
function Named: TStep;
var
  Count: Integer;

  function Outer(AStep: Integer): Integer;

    function Inner: Integer;
    begin
      if AStep > 10 then
        Outer(AStep - 10);
      Inc(Count, AStep);
      Result := Count * 2;
    end;

  begin
    Result := Inner;
    Inc(Result, Count);
  end;

begin
  Count := 20;
  Result := @Outer;
end;

{ ... and with an anonymous function in it }
function NamedMaker: TStep;
var
  Base: Integer;

  function Outer(AStep: Integer): Integer;
  begin
    var Extra := AStep * 2;
    var Get: TGet := function: Integer
      begin
        Inc(Extra);
        Result := Base + Extra;
      end;
    Dirty;
    Result := Get();
    Inc(Result, Extra);
  end;

begin
  Base := 500;
  Result := @Outer;
end;

begin
  var Show := Direct;
  Dirty;
  Show(10);
  Show := OnlyNested(1000);
  Dirty;
  Show(2);
  Show(1);
  var Box := TBox.Create;
  Box.Width := 7;
  var Get := Box.Make(3);
  Dirty;
  Writeln(Get());
  Get := Box.Deep(2);
  Dirty;
  Writeln(Get());
  Box.Free;
  var Step := Named;
  Dirty;
  Writeln(Step(1));
  Writeln(Step(1));
  Writeln(Step(11));
  Step := NamedMaker;
  Dirty;
  Writeln(Step(3));
  { at the program's level }
  var Level := 3;
  Show := procedure(AStart: Integer)

      procedure Raise_;
      begin
        Inc(Level, AStart);
      end;

    begin
      Raise_;
    end;
  Show(4);
  Writeln(Level);
end.
