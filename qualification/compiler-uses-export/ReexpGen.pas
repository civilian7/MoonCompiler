unit ReexpGen;

{ generics whose bodies use a name both ReexpBundle and the re-exported ReexpA
  declare: a specialization, here and in a user of this unit, takes the one of
  ReexpBundle, as the unit itself does }
{$mode unleashed}

interface

uses
  ReexpBundle;

type
  TGen<T> = class
    class function Name: string; static;
  end;

function Here: string;

implementation

class function TGen<T>.Name: string;
begin
  Result := Who;
end;

function Here: string;
begin
  Result := Who + ' ' + TGen<Byte>.Name;
end;

end.
