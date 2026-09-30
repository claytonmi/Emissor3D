unit uSplash;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Vcl.ComCtrls, Vcl.ExtCtrls;

type
  TuSplashInicial = class(TForm)
    Panel1: TPanel;
    ProgressBar1: TProgressBar;
    procedure FormShow(Sender: TObject);
  private
    { Private declarations }
  public
  procedure SimularCarregamento;
    { Public declarations }
  end;

var
  uSplashInicial: TuSplashInicial;

implementation

{$R *.dfm}

procedure TuSplashInicial.FormShow(Sender: TObject);
begin
  ProgressBar1.Position := 30;
  Application.ProcessMessages;

  ProgressBar1.Position := 70;
  Application.ProcessMessages;

  ProgressBar1.Position := 100;

end;

procedure TuSplashInicial.SimularCarregamento;
begin
  ProgressBar1.Position := 0;

  while ProgressBar1.Position < 100 do
  begin
    Sleep(15);
    ProgressBar1.Position := ProgressBar1.Position + 2;
    Application.ProcessMessages;
  end;
end;

end.
