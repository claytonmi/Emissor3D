unit uDlgBase;

{ Janela modal padrão: cabeçalho, corpo e rodapé com ações.
  Esc cancela, Ctrl+S salva. }

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes, Vcl.Controls,
  Vcl.Forms, Vcl.ExtCtrls, Vcl.StdCtrls, Vcl.Graphics, uTema, uComponentes;

type
  TDlgBase = class(TForm)
  private
    FTitulo: TLabel;
    FSubtitulo: TLabel;
    FIcone: TIconeCirculo;
    procedure BtSalvarClick(Sender: TObject);
    procedure BtCancelarClick(Sender: TObject);
  protected
    FCabecalho: TPanel;
    FCorpo: TPanel;
    FRodape: TPanel;
    FRodapeEsq: TPanel;
    FRodapeDir: TPanel;
    FBtSalvar: TBotao;
    FBtCancelar: TBotao;
    procedure DefinirTamanho(W, H: Integer);
    procedure DefinirTitulo(const ATitulo, ASubtitulo: string; const AIcone: string = '');
    function AddBotaoRodape(const ACaption, AIcone: string; AEstilo: TEstiloBotao;
      AOnClick: TNotifyEvent; AEsquerda: Boolean): TBotao;
    procedure ReorganizarRodape;
    function Validar: Boolean; virtual;
    procedure Salvar; virtual;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    function Exigir(Cond: Boolean; const Msg: string; Foco: TWinControl = nil): Boolean;
  public
    constructor Create(AOwner: TComponent); override;
  end;

implementation

uses
  uUtil;

constructor TDlgBase.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  BorderStyle := bsDialog;
  BorderIcons := [biSystemMenu];
  Position := poMainFormCenter;
  Color := clWhite;
  Font.Name := FONTE;
  Font.Size := 10;
  KeyPreview := True;
  Caption := 'Emissor3D';

  FCabecalho := NovoPainel(Self, alTop, clWhite, 84);
  FIcone := TIconeCirculo.Create(FCabecalho);
  FIcone.Parent := FCabecalho;
  FIcone.SetBounds(S(28), S(20), S(44), S(44));
  FIcone.Visible := False;
  FTitulo := NovoRotulo(FCabecalho, 28, 18, '', 15, COR_TEXTO, True);
  FSubtitulo := NovoRotulo(FCabecalho, 29, 50, '', 10, COR_TEXTO_SUAVE);
  NovoPainel(FCabecalho, alBottom, COR_BORDA, 1).Height := 1;

  FRodape := NovoPainel(Self, alBottom, COR_CABECALHO, 72);
  NovoPainel(FRodape, alTop, COR_BORDA, 1).Height := 1;
  FRodape.Padding.SetBounds(S(28), 0, S(28), 0);
  FRodapeDir := NovoPainel(FRodape, alRight, COR_CABECALHO, 10);
  FRodapeEsq := NovoPainel(FRodape, alLeft, COR_CABECALHO, 10);

  FCorpo := NovoPainel(Self, alClient, clWhite);

  FBtSalvar := AddBotaoRodape('Salvar', ICO_CHECK, ebPrimario, BtSalvarClick, False);
  FBtCancelar := AddBotaoRodape('Cancelar', '', ebSecundario, BtCancelarClick, False);
end;

procedure TDlgBase.DefinirTamanho(W, H: Integer);
begin
  ClientWidth := S(W);
  ClientHeight := S(H);
end;

procedure TDlgBase.DefinirTitulo(const ATitulo, ASubtitulo, AIcone: string);
begin
  Caption := ATitulo;
  FTitulo.Caption := ATitulo;
  FSubtitulo.Caption := ASubtitulo;
  if AIcone <> '' then
  begin
    FIcone.Glifo := AIcone;
    FIcone.Visible := True;
    FTitulo.Left := S(86);
    FSubtitulo.Left := S(87);
  end;
end;

function TDlgBase.AddBotaoRodape(const ACaption, AIcone: string; AEstilo: TEstiloBotao;
  AOnClick: TNotifyEvent; AEsquerda: Boolean): TBotao;
var
  P: TPanel;
begin
  if AEsquerda then
    P := FRodapeEsq
  else
    P := FRodapeDir;
  Result := NovoBotao(P, ACaption, AIcone, AEstilo, AOnClick);
  Result.Top := S(17);
  ReorganizarRodape;
end;

procedure TDlgBase.ReorganizarRodape;

  procedure Organizar(P: TPanel; NaOrdem: Boolean);
  var
    I, X: Integer;
  begin
    X := 0;
    for I := 0 to P.ControlCount - 1 do
      Inc(X, P.Controls[I].Width + S(10));
    P.Width := X;
    // À direita: primeiro criado fica mais à direita. À esquerda: na ordem.
    X := 0;
    if NaOrdem then
      for I := 0 to P.ControlCount - 1 do
      begin
        P.Controls[I].Left := X;
        Inc(X, P.Controls[I].Width + S(10));
      end
    else
      for I := P.ControlCount - 1 downto 0 do
      begin
        P.Controls[I].Left := X;
        Inc(X, P.Controls[I].Width + S(10));
      end;
  end;

begin
  Organizar(FRodapeEsq, True);
  Organizar(FRodapeDir, False);
end;

function TDlgBase.Exigir(Cond: Boolean; const Msg: string; Foco: TWinControl): Boolean;
begin
  Result := Cond;
  if not Cond then
  begin
    MsgAviso(Msg);
    if (Foco <> nil) and Foco.CanFocus then
      Foco.SetFocus;
  end;
end;

function TDlgBase.Validar: Boolean;
begin
  Result := True;
end;

procedure TDlgBase.Salvar;
begin
end;

procedure TDlgBase.BtSalvarClick(Sender: TObject);
begin
  // Força a saída do campo atual (formatação numérica)
  if ActiveControl <> nil then
    ActiveControl.Perform(CM_EXIT, 0, 0);
  if not Validar then
    Exit;
  try
    Salvar;
    ModalResult := mrOk;
  except
    on E: Exception do
      MsgErro('Não foi possível salvar.' + sLineBreak + sLineBreak + E.Message);
  end;
end;

procedure TDlgBase.BtCancelarClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TDlgBase.KeyDown(var Key: Word; Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    Key := 0;
    ModalResult := mrCancel;
  end
  else if (Key = Ord('S')) and (ssCtrl in Shift) and FBtSalvar.Visible then
  begin
    Key := 0;
    BtSalvarClick(nil);
  end
  else
    inherited;
end;

end.
