program msg_inherited_private;

{ "inherited;" in a message handler calls the ancestor's handler of the same
  message even when that one is private to another unit (Delphi). It is found
  by the message number, not by name, so its visibility does not matter. }
{$mode unleashed}

uses
  Messages, msg_handler_base;

type
  TChild = class(TBase)
  protected
    procedure CMPing(var AMessage: TMessage); message CM_PING;
  end;

procedure TChild.CMPing(var AMessage: TMessage);
begin
  inherited;
  AMessage.Result := AMessage.Result * 10;
end;

begin
  var Message := Default(TMessage);
  Message.Msg := CM_PING;
  var Child := TChild.Create;
  Child.Dispatch(Message);
  WriteLn(Message.Result);
  Child.Free;
end.
