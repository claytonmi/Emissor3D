unit uDlgPix;

{ Cobrança via Pix: QR Code com valor + código "copia e cola" para
  mostrar ao cliente na tela ou colar no WhatsApp.
  Com a baixa automática (Mercado Pago), a janela confere o pagamento a cada
  poucos segundos e avisa quando ele chega. }

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Math, Vcl.Controls,
  Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.Forms, Vcl.Graphics, Vcl.Clipbrd,
  uTema, uComponentes, uDlgBase, uServicos, uRecebimento, uQRCode, uCobranca;

type
  TDlgPix = class(TDlgBase)
  private
    FDoc: TDocumento;
    FRec: TRecebimento;
    FMatriz: TQRMatriz;
    FPix: TPixGerado;
    FValorSugerido: Double;
    FPago: Boolean;
    FQR: TPaintBox;
    EdValor: TEditModerno;
    MmCodigo: TMemo;
    LbDescricao, LbChave, LbAviso, LbStatus: TLabel;
    PnStatus: TCard;
    BtSaldo, BtEntrada: TBotao;
    FTimerGerar, FTimerConferir: TTimer;
    procedure Montar;
    procedure Gerar;
    procedure MostrarSituacao;
    procedure ValorChange(Sender: TObject);
    procedure QRPaint(Sender: TObject);
    procedure BtSaldoClick(Sender: TObject);
    procedure BtEntradaClick(Sender: TObject);
    procedure TimerGerarTimer(Sender: TObject);
    procedure TimerConferirTimer(Sender: TObject);
  protected
    procedure Salvar; override;
  public
    constructor Create(AOwner: TComponent); override;
    { AValor < 0: usa o valor sugerido (entrada ou saldo do documento).
      Retorna True se um pagamento foi confirmado enquanto a janela estava aberta. }
    class function Executar(const ADoc: TDocumento; AValor: Double = -1): Boolean;
  end;

implementation

uses
  uUtil, uCalculo;

var
  // Janela aberta no momento; a resposta da consulta só mexe nela se ainda for esta
  DlgAberto: TDlgPix;

constructor TDlgPix.Create(AOwner: TComponent);
begin
  inherited;
  DefinirTamanho(760, 560);
end;

class function TDlgPix.Executar(const ADoc: TDocumento; AValor: Double): Boolean;
var
  D: TDlgPix;
  Desc: string;
begin
  Result := False;
  D := TDlgPix.Create(Application);
  try
    D.FDoc := ADoc;
    D.FRec := CarregarRecebimento;
    if not D.FRec.PixDisponivel then
    begin
      MsgAviso('Cadastre e ative sua chave Pix (ou conecte o Mercado Pago) em ' +
        'Configurações › Recebimentos para gerar o QR Code de cobrança.');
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
    D.FTimerGerar.Enabled := False;
    D.Gerar;
    DlgAberto := D;
    D.ShowModal;
    Result := D.FPago;
  finally
    DlgAberto := nil;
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

  LbChave := NovoRotulo(FCorpo, 352, 270, '', 9, COR_TEXTO_SUAVE);
  LbChave.AutoSize := False;
  LbChave.SetBounds(S(352), S(270), S(380), S(18));
  LbChave.EllipsisPosition := epEndEllipsis;
  LbAviso := NovoRotulo(FCorpo, 352, 290, 'Confira o valor e o recebedor no app do banco antes de confirmar.', 9,
    COR_TEXTO_FRACO);

  // Situação da cobrança (baixa automática ou manual)
  PnStatus := NovoCard(FCorpo, 28, 330, 704, 52);
  PnStatus.CorBorda := PnStatus.CorFundo;
  LbStatus := NovoRotulo(PnStatus, 16, 0, '', 9, COR_TEXTO, True);
  LbStatus.AutoSize := False;
  LbStatus.WordWrap := True;
  LbStatus.Layout := tlCenter;
  LbStatus.SetBounds(S(16), 0, S(672), S(52));

  FTimerGerar := TTimer.Create(Self);
  FTimerGerar.Enabled := False;
  FTimerGerar.Interval := 900;
  FTimerGerar.OnTimer := TimerGerarTimer;
  FTimerConferir := TTimer.Create(Self);
  FTimerConferir.Enabled := False;
  FTimerConferir.Interval := 5000;
  FTimerConferir.OnTimer := TimerConferirTimer;
end;

procedure TDlgPix.Gerar;
begin
  FTimerGerar.Enabled := False;
  Screen.Cursor := crHourGlass;
  try
    FPix := GerarPix(FDoc, FRec, Arredondar2(EdValor.Valor));
  finally
    Screen.Cursor := crDefault;
  end;
  FMatriz := nil;
  if FPix.Codigo <> '' then
    FMatriz := GerarQRCode(FPix.Codigo);
  MmCodigo.Text := FPix.Codigo;
  FQR.Invalidate;
  if FPix.Automatico then
    LbChave.Caption := 'Recebedor: sua conta Mercado Pago' + IfThenStr(FRec.MpConta <> '', ' · ' + FRec.MpConta, '')
  else if FRec.PixConfigurado then
    LbChave.Caption := 'Chave: ' + FRec.ChavePixNormalizada + '  ·  ' + FRec.PixNome
  else
    LbChave.Caption := '';
  FTimerConferir.Enabled := FPix.Automatico and not FPago;
  MostrarSituacao;
end;

procedure TDlgPix.MostrarSituacao;

  procedure Pintar(Fundo, Texto: TColor; const Msg: string);
  begin
    PnStatus.CorFundo := Fundo;
    PnStatus.CorBorda := Fundo;
    PnStatus.Invalidate;
    LbStatus.Font.Color := Texto;
    LbStatus.Caption := Msg;
  end;

begin
  if FPago then
    Pintar(COR_SUCESSO_SUAVE, COR_SUCESSO, '✓  Pagamento recebido! O valor já foi lançado no ' +
      IfThenStr(FDoc.Tipo = TIPO_PEDIDO, 'pedido.', 'documento.'))
  else if FPix.Automatico then
    Pintar(COR_INFO_SUAVE, COR_INFO, 'Aguardando o pagamento...  Quando o cliente pagar, a baixa é feita ' +
      'sozinha (pode deixar esta janela aberta ou fechar).')
  else if FPix.Falha <> '' then
    Pintar(COR_ALERTA_SUAVE, COR_ALERTA, 'Mercado Pago indisponível: ' + FPix.Falha +
      ' Este Pix é da sua chave: confira no banco e lance o valor recebido.')
  else if FPix.Codigo = '' then
    Pintar(COR_PERIGO_SUAVE, COR_PERIGO, 'Não foi possível gerar o Pix. Confira Configurações › Recebimentos.')
  else
    Pintar(COR_NEUTRO_SUAVE, COR_TEXTO_SUAVE, 'Baixa manual: quando o dinheiro cair no seu banco, lance o valor ' +
      'recebido no pedido. Para baixa automática, conecte o Mercado Pago em Configurações › Recebimentos.');
end;

procedure TDlgPix.TimerConferirTimer(Sender: TObject);
var
  Id: Integer;
  Eu: TDlgPix;
begin
  Id := FPix.CobrancaId;
  if Id = 0 then
    Exit;
  FTimerConferir.Enabled := False;
  Eu := Self;
  ConferirCobrancas(
    procedure(const Recebidos: TPagamentosRecebidos)
    begin
      // A janela pode ter sido fechada enquanto a consulta estava em andamento
      if (DlgAberto <> Eu) or (Eu.FPix.CobrancaId <> Id) then
        Exit;
      if SituacaoCobranca(Id) = 'pago' then
      begin
        FPago := True;
        MostrarSituacao;
      end
      else
        FTimerConferir.Enabled := FPix.Automatico and (SituacaoCobranca(Id) = 'pendente');
    end, Id);
end;

procedure TDlgPix.ValorChange(Sender: TObject);
begin
  if EdValor.Focused then
    LbDescricao.Caption := 'Valor informado';
  // No Mercado Pago cada valor vira uma cobrança: espera parar de digitar
  if FRec.PixAutomatico and (FDoc.Id > 0) then
  begin
    FTimerConferir.Enabled := False;
    FTimerGerar.Enabled := False;
    FTimerGerar.Enabled := True;
  end
  else
    Gerar;
end;

procedure TDlgPix.TimerGerarTimer(Sender: TObject);
begin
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
  if FPix.Codigo = '' then
    Exit;
  Clipboard.AsText := FPix.Codigo;
  MsgInfo('Código Pix copiado. Cole no WhatsApp ou envie ao cliente (Ctrl+V).');
end;

end.
