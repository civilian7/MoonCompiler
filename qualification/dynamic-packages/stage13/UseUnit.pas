unit UseUnit;

{$mode delphi}

{ The same specializations in the interface of a unit of a package above ImplPkg (Vcl.ImgList's
  TList<TNotifyEvent> field over System.Holiday): a program reuses these. }

interface

uses
  Classes,
  GenBox,
  ImplUnit;

type
  THolder = class
  public
    Changes: TBox<TNotifyEvent>;
    Procs: TArray<TGetStrProc>;
    Filter: TFilter<TComponent>;
    Seen: Integer;
    constructor Create;
    destructor Destroy; override;
    procedure Changed(ASender: TObject);
  end;

implementation

constructor THolder.Create;
begin
  inherited Create;
  Changes := TBox<TNotifyEvent>.Create;
  SetLength(Procs, 1);
end;

destructor THolder.Destroy;
begin
  Changes.Free;
  inherited Destroy;
end;

procedure THolder.Changed(ASender: TObject);
begin
  Inc(Seen);
end;

end.
