unit uDlgPix;

{ Cobrança via Pix: QR Code com valor + código "copia e cola" para
  mostrar ao cliente na tela ou colar no WhatsApp. }

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Math, Vcl.Controls,
  Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.Forms, Vcl.Graphics, Vcl.Clipbrd,
  uTema, uComponentes, uDlgBase, uServicos, uRecebimento, uQRCode;

type
  TDlgPix = class(TDlgBase)
  private
    FDoc: TDocumento;
    FRec: TRecebimento;
    FMatriz: TQRMatriz;
    FCodigo: string;
    FValorSugerido: Double;
    FQR: TPaintBox;
    EdValor: TEditModerno;
    MmCodigo: TMemo;
    LbDescricao, LbChave, LbAviso: TLabel;
    BtSaldo, BtEntrada: TBotao;
    procedure Montar;
    procedure Gerar;
    procedure ValorChange(Sender: TObject);
    procedure QRPaint(Sender: TObject);
    procedure BtSaldoClick(Sender: TObject);
    procedure BtEntradaClick(Sender: TObject);
  protected
    procedure Salvar; override;
  public
    constructor Create(AOwner: TComponent); override;
    { AValor < 0: usa o valor sugerido (entrada ou saldo do documento) }
    class procedure Executar(const ADoc: TDocumento; AValor: Double = -1);
  end;

implementation

uses
  uUtil, uCalculo;

constructor TDlgPix.Create(AOwner: TComponent);
begin
  inherited;
  DefinirTamanho(760, 500);
end;

class procedure TDlgPix.Executar(const ADoc: TDocumento; AValor: Double);
var
  D: TDlgPix;
  Desc: string;
begin
  D := TDlgPix.Create(Application);
  try
    D.FDoc := ADoc;
    D.FRec := CarregarRecebimento;
    if not D.FRec.PixConfigurado then
    begin
      MsgAviso('Cadastre e ative sua chave Pix em Configurações › Recebimentos ' +
        'para gerar o QR Code de cobrança.');
      Exit;
    end;
    D.FValorSugerido := ValorACobrar(ADoc, D.FRec, Desc);
    D.Montar;
    if AValor >= 0 then
    begin
      D.EdValor.Valor := AValor;
      D.LbDescricao.Caption := 'Valor informado';
    end
    else
    begin
      D.EdValor.Valor := D.FValorSugerido;
      D.LbDescricao.Caption := Desc;
    end;
    D.Gerar;
    D.ShowModal;
  finally
    D.Free;
  end;
end;

procedure TDlgPix.Montar;
var
  Card: TCard;
  Saldo: Double;
begin
  if FDoc.Numero > 0 then
    DefinirTitulo('Cobrar com Pix', FDoc.Codigo + '  ·  mostre o QR Code ou envie o código copia e cola', ICO_QRCODE)
  else
    DefinirTitulo('Cobrar com Pix', 'Mostre o QR Code ou envie o código copia e cola', ICO_QRCODE);
  FBtSalvar.Caption := 'Copiar código';
  FBtSalvar.Icone := ICO_COPIAR;
  FBtSalvar.AjustarLargura;
  FBtCancelar.Caption := 'Fechar';
  FBtCancelar.AjustarLargura;
  ReorganizarRodape;

  // QR Code
  Card := NovoCard(FCorpo, 28, 14, 300, 300);
  FQR := TPaintBox.Create(Card);
  FQR.Parent := Card;
  FQR.SetBounds(S(10), S(10), S(280), S(280));
  FQR.OnPaint := QRPaint;

  // Valor e código
  EdValor := NovoEdit(FCorpo, 352, 14, 180, 'Valor a cobrar', True, '', 'R$');
  EdValor.Casas := 2;
  EdValor.OnChange := ValorChange;
  LbDescricao := NovoRotulo(FCorpo, 352, 86, '', 9, COR_TEXTO_SUAVE);
  // Quebra a linha sob o campo para não passar por baixo dos botões
  LbDescricao.AutoSize := False;
  LbDescricao.WordWrap := True;
  LbDescricao.SetBounds(S(352), S(86), S(185), S(36));

  Saldo := Arredondar2(Max(FDoc.Total - FDoc.ValorPago, 0));
  if Saldo > 0 then
  begin
    BtSaldo := NovoBotao(FCorpo, 'Saldo ' + FmtMoeda(Saldo), '', ebSuave, BtSaldoClick);
    BtSaldo.SetBounds(S(548), S(38), BtSaldo.Width, S(38));
    if Abs(FValorSugerido - Saldo) > 0.005 then
    begin
      BtEntrada := NovoBotao(FCorpo, 'Entrada ' + FmtMoeda(FValorSugerido), '', ebSuave, BtEntradaClick);
      BtEntrada.SetBounds(S(548), S(84), BtEntrada.Width, S(38));
    end;
  end;

  MmCodigo := NovoMemo(FCorpo, 352, 130, 380, 112, 'Pix copia e cola');
  MmCodigo.ReadOnly := True;
  MmCodigo.Font.Name := 'Consolas';
  MmCodigo.Font.Size := 9;

  LbChave := NovoRotulo(FCorpo, 352, 276, '', 9, COR_TEXTO_SUAVE);
  LbChave.Caption := 'Chave: ' + FRec.ChavePixNormalizada + '  ·  ' + FRec.PixNome;
  LbAviso := NovoRotulo(FCorpo, 352, 298, 'Confira o valor e o recebedor no app do banco antes de confirmar.', 9,
    COR_TEXTO_FRACO);
end;

procedure TDlgPix.Gerar;
begin
  FCodigo := PixDoDocumento(FDoc, FRec, Arredondar2(EdValor.Valor));
  FMatriz := GerarQRCode(FCodigo);
  MmCodigo.Text := FCodigo;
  FQR.Invalidate;
end;

procedure TDlgPix.ValorChange(Sender: TObject);
begin
  if EdValor.Focused then
    LbDescricao.Caption := 'Valor informado';
  Gerar;
end;

procedure TDlgPix.BtSaldoClick(Sender: TObject);
begin
  EdValor.Valor := Arredondar2(Max(FDoc.Total - FDoc.ValorPago, 0));
  LbDescricao.Caption := 'Saldo a pagar';
end;

procedure TDlgPix.BtEntradaClick(Sender: TObject);
var
  Desc: string;
begin
  EdValor.Valor := ValorACobrar(FDoc, FRec, Desc);
  LbDescricao.Caption := Desc;
end;

procedure TDlgPix.QRPaint(Sender: TObject);
var
  C: TCanvas;
  N, Tam, Lado, X0, Y0, X, Y: Integer;
begin
  C := FQR.Canvas;
  C.Brush.Color := clWhite;
  C.FillRect(FQR.ClientRect);
  N := Length(FMatriz);
  if N = 0 then
    Exit;
  // Módulos inteiros (sem borrar) com zona de silêncio de 2 módulos
  Tam := Min(FQR.Width, FQR.Height) div (N + 4);
  Lado := Tam * N;
  X0 := (FQR.Width - Lado) div 2;
  Y0 := (FQR.Height - Lado) div 2;
  C.Brush.Color := clBlack;
  for Y := 0 to N - 1 do
    for X := 0 to N - 1 do
      if FMatriz[Y][X] then
        C.FillRect(Rect(X0 + X * Tam, Y0 + Y * Tam, X0 + (X + 1) * Tam, Y0 + (Y + 1) * Tam));
end;

procedure TDlgPix.Salvar;
begin
  Clipboard.AsText := FCodigo;
  MsgInfo('Código Pix copiado. Cole no WhatsApp ou envie ao cliente (Ctrl+V).');
end;

end.
