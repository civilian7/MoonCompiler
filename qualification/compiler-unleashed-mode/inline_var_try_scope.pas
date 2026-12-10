program inline_var_try_scope;

{ An inline variable is scoped to the statement list it is declared in: a try body, a finally or
  except part and a case else part are lists of their own (Delphi), so a sibling may reuse the name.
  A managed one is finalized when its list ends. }
{$mode unleashed}

procedure Run(AKind: Integer);
begin
  try
    var Name := 'try';
    Write(Name, ' ');
  finally
    var Name := 'finally';
    Write(Name, ' ');
  end;

  try
    var Name := 'second';
    Write(Name, ' ');
    raise TObject.Create;
  except
    var Name := 'except';
    Write(Name, ' ');
  end;

  case AKind of
    1:
      Write('one ');
  else
    var Name := 'else';
    Write(Name);
  end;

  WriteLn;
end;

begin
  Run(2);
end.
