unit uSplash;

{ Tela de abertura exibida enquanto o banco é preparado. }

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, Vcl.Controls, Vcl.Forms,
  Vcl.Graphics, uTema;

type
  TFrmSplash = class(TForm)
  private
    FStatus: string;
    FProgresso: Integer;
    procedure Pintar(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    procedure Status(const ATexto: string; AProgresso: Integer);
  end;

implementation

uses
  uBanco;

constructor TFrmSplash.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  BorderStyle := bsNone;
  Position := poScreenCenter;
  ClientWidth := S(560);
  ClientHeight := S(320);
  Color := COR_SIDEBAR;
  DoubleBuffered := True;
  FormStyle := fsStayOnTop;
  OnPaint := Pintar;
  FStatus := 'Iniciando...';
end;

procedure TFrmSplash.Status(const ATexto: string; AProgresso: Integer);
begin
  FStatus := ATexto;
  FProgresso := AProgresso;
  Invalidate;
  Update;
end;

procedure TFrmSplash.Pintar(Sender: TObject);
var
  R: TRect;
  W: Integer;
begin
  Canvas.Brush.Color := COR_SIDEBAR;
  Canvas.FillRect(ClientRect);
  DesenharLogo(Canvas, S(48), S(64), S(64));
  AjustarFonte(Canvas.Font, 28, clWhite, True);
  DesenharTexto(Canvas, Rect(S(132), S(58), ClientWidth, S(104)), 'Emissor3D');
  AjustarFonte(Canvas.Font, 11, COR_SIDEBAR_TEXTO);
  DesenharTexto(Canvas, Rect(S(134), S(102), ClientWidth, S(128)),
    'Orçamentos, pedidos e precificação de impressão 3D');

  AjustarFonte(Canvas.Font, 9, COR_SIDEBAR_TITULO);
  DesenharTexto(Canvas, Rect(S(48), S(232), ClientWidth - S(48), S(254)), FStatus);
  DesenharTexto(Canvas, Rect(S(48), S(232), ClientWidth - S(48), S(254)), 'v' + VERSAO_SISTEMA,
    DT_RIGHT or DT_VCENTER or DT_SINGLELINE);

  R := Rect(S(48), S(264), ClientWidth - S(48), S(270));
  DesenharRetArredondado(Canvas, R, S(3), COR_SIDEBAR_HOVER, clNone);
  W := R.Width * FProgresso div 100;
  if W > S(6) then
    DesenharRetArredondado(Canvas, Rect(R.Left, R.Top, R.Left + W, R.Bottom), S(3), COR_PRIMARIA, clNone);
end;

end.
