unit msg_handler_base;

{ The base of msg_inherited_private: a message handler that is private to
  this unit. }
{$mode unleashed}

interface

uses
  Messages;

const
  CM_PING = $B0C0;

type
  TBase = class
  private
    procedure CMPing(var Message: TMessage); message CM_PING;
  end;

implementation

procedure TBase.CMPing(var Message: TMessage);
begin
  Message.Result := Message.Result + 1;
end;

end.
