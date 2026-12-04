unit uPrincipal;

{ Janela principal: menu lateral + área de páginas. }

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes, System.Types,
  System.Generics.Collections, Vcl.Controls, Vcl.Forms, Vcl.ExtCtrls, Vcl.StdCtrls,
  Vcl.Graphics, Vcl.Grids, uTema, uComponentes, uPaginaBase, uAtualizacao, uAvisoAtualizacao,
  uCobranca, uAvisoPagamento;

type
  TFrmPrincipal = class(TForm)
  private
    FSidebar: TPanel;
    FConteudo: TPanel;
    FLogo: TPaintBox;
    FRodapeEmpresa: TLabel;
    FMenus: TDictionary<string, TItemMenu>;
    FPaginas: TDictionary<string, TPagina>;
    FAtual: string;
    FProximoTopo: Integer;
    FAviso: TAvisoAtualizacao;
    FTimerAtualizacao: TTimer;
    FAvisoPagamento: TAvisoPagamento;
    FTimerCobrancas: TTimer;
    procedure TimerAtualizacaoTimer(Sender: TObject);
    procedure TimerCobrancasTimer(Sender: TObject);
    procedure MostrarPagamentos(const Recebidos: TPagamentosRecebidos);
    procedure AbrirDocumentoPago(ADocId: Integer);
    procedure PosicionarAvisos;
    procedure MontarMenu;
    procedure AddSecao(const Titulo: string);
    procedure AddItem(const Chave, Titulo, Icone: string);
    procedure ItemClick(Sender: TObject);
    procedure LogoPaint(Sender: TObject);
    function CriarPagina(const Chave: string): TPagina;
    procedure AtualizarContadores;
    procedure AppException(Sender: TObject; E: Exception);
    procedure FormMouseWheel(Sender: TObject; Shift: TShiftState; WheelDelta: Integer;
      MousePos: TPoint; var Handled: Boolean);
    procedure FormShortCut(var Msg: TWMKey; var Handled: Boolean);
    procedure FormActivate(Sender: TObject);
    procedure AplicarIcone;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure AbrirPagina(const AChave: string);
    procedure MostrarAvisoAtualizacao(const AInfo: TInfoVersao);
  end;

var
  FrmPrincipal: TFrmPrincipal;

implementation

uses
  System.Math, uUtil, uBanco, uServicos, uPagDashboard, uPagCalculadora, uPagDocumentos,
  uPagCadastros, uPagConfiguracoes, uDlgDocumento;

constructor TFrmPrincipal.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  Caption := 'Emissor3D — Orçamentos e pedidos de impressão 3D';
  Color := COR_FUNDO;
  Font.Name := FONTE;
  Font.Size := 10;
  Position := poScreenCenter;
  Width := S(1360);
  Height := S(860);
  Constraints.MinWidth := S(1180);
  Constraints.MinHeight := S(720);
  WindowState := wsMaximized;
  KeyPreview := True;
  DoubleBuffered := True;
  OnMouseWheel := FormMouseWheel;
  OnShortCut := FormShortCut;
  OnActivate := FormActivate;
  Application.OnException := AppException;

  FMenus := TDictionary<string, TItemMenu>.Create;
  FPaginas := TDictionary<string, TPagina>.Create;

  FSidebar := NovoPainel(Self, alLeft, COR_SIDEBAR, 250);
  FConteudo := NovoPainel(Self, alClient, COR_FUNDO);

  MontarMenu;
  AbrirPagina('dashboard');
  AplicarIcone;

  // Procura atualização alguns segundos depois de abrir, sem atrasar a abertura
  FTimerAtualizacao := TTimer.Create(Self);
  FTimerAtualizacao.Interval := 4000;
  FTimerAtualizacao.OnTimer := TimerAtualizacaoTimer;
  FTimerAtualizacao.Enabled := True;

  // Baixa automática do Pix: confere as cobranças pendentes logo após abrir e a cada minuto
  FTimerCobrancas := TTimer.Create(Self);
  FTimerCobrancas.Interval := 6000;
  FTimerCobrancas.OnTimer := TimerCobrancasTimer;
  FTimerCobrancas.Enabled := True;
end;

{ Ícone do app (barra de tarefas / Alt+Tab) desenhado a partir do logotipo:
  cubo sobre um quadrado arredondado na cor da barra lateral. }
function CriarIconeLogo(Tam: Integer): HICON;
var
  Cor, Mascara: TBitmap;
  Info: TIconInfo;
  Raio, M: Integer;
begin
  Cor := TBitmap.Create;
  Mascara := TBitmap.Create;
  try
    Raio := Max(4, Tam div 4);
    Cor.PixelFormat := pf24bit;
    Cor.SetSize(Tam, Tam);
    Cor.Canvas.Brush.Color := clBlack;
    Cor.Canvas.FillRect(Rect(0, 0, Tam, Tam));
    Cor.Canvas.Brush.Color := COR_SIDEBAR;
    Cor.Canvas.Pen.Color := COR_SIDEBAR;
    Cor.Canvas.RoundRect(0, 0, Tam, Tam, Raio, Raio);
    M := Tam div 7;
    DesenharLogo(Cor.Canvas, M, M, Tam - 2 * M);

    // Máscara: branco = transparente (cantos), preto = opaco
    Mascara.Monochrome := True;
    Mascara.SetSize(Tam, Tam);
    Mascara.Canvas.Brush.Color := clWhite;
    Mascara.Canvas.FillRect(Rect(0, 0, Tam, Tam));
    Mascara.Canvas.Brush.Color := clBlack;
    Mascara.Canvas.Pen.Color := clBlack;
    Mascara.Canvas.RoundRect(0, 0, Tam, Tam, Raio, Raio);

    Info.fIcon := True;
    Info.xHotspot := 0;
    Info.yHotspot := 0;
    Info.hbmMask := Mascara.Handle;
    Info.hbmColor := Cor.Handle;
    Result := CreateIconIndirect(Info);
  finally
    Cor.Free;
    Mascara.Free;
  end;
end;

procedure TFrmPrincipal.AplicarIcone;
begin
  Icon.Handle := CriarIconeLogo(GetSystemMetrics(SM_CXICON));
  Application.Icon.Handle := CriarIconeLogo(GetSystemMetrics(SM_CXICON));
  SendMessage(Handle, WM_SETICON, ICON_BIG, LPARAM(Icon.Handle));
  SendMessage(Handle, WM_SETICON, ICON_SMALL, LPARAM(CriarIconeLogo(GetSystemMetrics(SM_CXSMICON))));
end;

procedure TFrmPrincipal.CreateParams(var Params: TCreateParams);
begin
  inherited;
  // A janela é criada dentro do construtor, antes de a VCL registrá-la como
  // MainForm; sem isto ela fica "dona" da janela oculta da aplicação e não
  // aparece na barra de tarefas.
  Params.ExStyle := Params.ExStyle or WS_EX_APPWINDOW;
  Params.WndParent := 0;
end;

destructor TFrmPrincipal.Destroy;
begin
  FMenus.Free;
  FPaginas.Free;
  inherited;
end;

procedure TFrmPrincipal.MontarMenu;
var
  Rod: TPanel;
  L: TLabel;
begin
  FLogo := TPaintBox.Create(FSidebar);
  FLogo.Parent := FSidebar;
  FLogo.SetBounds(0, 0, S(250), S(92));
  FLogo.OnPaint := LogoPaint;
  FProximoTopo := S(96);

  AddSecao('PRINCIPAL');
  AddItem('dashboard', 'Painel', ICO_HOME);
  AddItem('calculadora', 'Calculadora', ICO_CALCULADORA);
  AddSecao('VENDAS');
  AddItem('orcamentos', 'Orçamentos', ICO_DOCUMENTO);
  AddItem('pedidos', 'Pedidos', ICO_CARRINHO);
  AddItem('clientes', 'Clientes', ICO_PESSOAS);
  AddSecao('PRODUÇÃO');
  AddItem('produtos', 'Produtos', ICO_PACOTE);
  AddItem('materiais', 'Materiais', ICO_PALETA);
  AddItem('impressoras', 'Impressoras', ICO_IMPRESSORA);
  AddSecao('SISTEMA');
  AddItem('configuracoes', 'Configurações', ICO_CONFIG);

  Rod := NovoPainel(FSidebar, alBottom, COR_SIDEBAR, 96);
  NovoPainel(Rod, alTop, COR_SIDEBAR_HOVER, 1).Height := 1;
  FRodapeEmpresa := NovoRotulo(Rod, 24, 18, '', 10, clWhite, True);
  L := NovoRotulo(Rod, 24, 42, 'F2 orçamento · F3 pedido · F4 calcular', 8, COR_SIDEBAR_TITULO);
  L.Transparent := True;
  NovoRotulo(Rod, 24, 62, 'Versão ' + VERSAO_SISTEMA, 8, COR_SIDEBAR_TITULO);
end;

procedure TFrmPrincipal.AddSecao(const Titulo: string);
var
  L: TLabel;
begin
  Inc(FProximoTopo, S(14));
  L := TLabel.Create(FSidebar);
  L.Parent := FSidebar;
  L.Transparent := True;
  AjustarFonte(L.Font, 8, COR_SIDEBAR_TITULO, True);
  L.Caption := Titulo;
  L.Left := S(26);
  L.Top := FProximoTopo;
  Inc(FProximoTopo, S(24));
end;

procedure TFrmPrincipal.AddItem(const Chave, Titulo, Icone: string);
var
  M: TItemMenu;
begin
  M := TItemMenu.Create(FSidebar);
  M.Parent := FSidebar;
  M.Caption := Titulo;
  M.Icone := Icone;
  M.Hint := Chave;
  M.SetBounds(0, FProximoTopo, S(250), S(42));
  M.OnClick := ItemClick;
  FMenus.Add(Chave, M);
  Inc(FProximoTopo, S(42));
end;

procedure TFrmPrincipal.LogoPaint(Sender: TObject);
var
  C: TCanvas;
begin
  C := FLogo.Canvas;
  C.Brush.Color := COR_SIDEBAR;
  C.FillRect(FLogo.ClientRect);
  DesenharLogo(C, S(24), S(26), S(38));
  AjustarFonte(C.Font, 15, clWhite, True);
  DesenharTexto(C, Rect(S(74), S(22), FLogo.Width, S(48)), 'Emissor3D');
  AjustarFonte(C.Font, 8, COR_SIDEBAR_TEXTO);
  DesenharTexto(C, Rect(S(75), S(48), FLogo.Width, S(68)), 'Gestão de impressão 3D');
end;

procedure TFrmPrincipal.ItemClick(Sender: TObject);
begin
  AbrirPagina(TItemMenu(Sender).Hint);
end;

function TFrmPrincipal.CriarPagina(const Chave: string): TPagina;
begin
  if Chave = 'dashboard' then
  begin
    Result := TPagDashboard.Create(FConteudo);
    TPagDashboard(Result).OnAbrirPagina := AbrirPagina;
  end
  else if Chave = 'calculadora' then
    Result := TPagCalculadora.Create(FConteudo)
  else if Chave = 'orcamentos' then
    Result := TPagOrcamentos.Create(FConteudo)
  else if Chave = 'pedidos' then
    Result := TPagPedidos.Create(FConteudo)
  else if Chave = 'clientes' then
    Result := TPagClientes.Create(FConteudo)
  else if Chave = 'produtos' then
    Result := TPagProdutos.Create(FConteudo)
  else if Chave = 'materiais' then
    Result := TPagMateriais.Create(FConteudo)
  else if Chave = 'impressoras' then
    Result := TPagImpressoras.Create(FConteudo)
  else
    Result := TPagConfiguracoes.Create(FConteudo);
end;

procedure TFrmPrincipal.AbrirPagina(const AChave: string);
var
  P: TPagina;
  M: TItemMenu;
  Chave: string;
begin
  Chave := AChave;
  if not FMenus.ContainsKey(Chave) then
    Chave := 'dashboard';
  Screen.Cursor := crHourGlass;
  FConteudo.DisableAlign;
  try
    if not FPaginas.TryGetValue(Chave, P) then
    begin
      P := CriarPagina(Chave);
      FPaginas.Add(Chave, P);
    end;
    for M in FMenus.Values do
      M.Ativo := M.Hint = Chave;
    for P in FPaginas.Values do
      P.Visible := False;
    P := FPaginas[Chave];
    P.Visible := True;
    FAtual := Chave;
  finally
    FConteudo.EnableAlign;
    Screen.Cursor := crDefault;
  end;
  P.Atualizar;
  AtualizarContadores;
  PosicionarAvisos;
end;

procedure TFrmPrincipal.PosicionarAvisos;
begin
  if (FAviso <> nil) and FAviso.Visible then
    FAviso.BringToFront;
  if (FAvisoPagamento <> nil) and FAvisoPagamento.Visible then
    FAvisoPagamento.Reposicionar(FAviso);
end;

procedure TFrmPrincipal.TimerCobrancasTimer(Sender: TObject);
begin
  FTimerCobrancas.Interval := 60000;
  // Com uma janela aberta (ex.: editando o pedido) espera: a baixa não pode
  // atropelar o valor recebido que está na tela
  if not Enabled then
    Exit;
  ConferirCobrancas(MostrarPagamentos);
end;

procedure TFrmPrincipal.MostrarPagamentos(const Recebidos: TPagamentosRecebidos);
var
  P: TPagina;
begin
  if Length(Recebidos) = 0 then
    Exit;
  if FAvisoPagamento = nil then
  begin
    FAvisoPagamento := TAvisoPagamento.Create(FConteudo);
    FAvisoPagamento.Parent := FConteudo;
    FAvisoPagamento.AoAbrir := AbrirDocumentoPago;
  end;
  FAvisoPagamento.Adicionar(Recebidos);
  FAvisoPagamento.Reposicionar(FAviso);
  MessageBeep(MB_ICONASTERISK);
  if Enabled and FPaginas.TryGetValue(FAtual, P) then
    P.Atualizar;
  AtualizarContadores;
end;

procedure TFrmPrincipal.AbrirDocumentoPago(ADocId: Integer);
var
  Tipo: string;
begin
  Tipo := VStr(Banco.Escalar('SELECT tipo FROM documento WHERE id = :id', [ADocId]));
  if Tipo = '' then
    Exit;
  TDlgDocumento.Executar(ADocId, Tipo);
  AbrirPagina(FAtual);
end;

procedure TFrmPrincipal.TimerAtualizacaoTimer(Sender: TObject);
begin
  FTimerAtualizacao.Enabled := False;
  VerificarAtualizacao(
    procedure(Resultado: TResultadoVerificacao; const Info: TInfoVersao; const Erro: string)
    begin
      // Sem internet ou já atualizado: não incomoda o usuário
      if Resultado = rvDisponivel then
        MostrarAvisoAtualizacao(Info);
    end);
end;

procedure TFrmPrincipal.MostrarAvisoAtualizacao(const AInfo: TInfoVersao);
begin
  if FAviso <> nil then
  begin
    // Já está baixando ou pronto: só mostra de novo
    FAviso.Visible := True;
    FAviso.Reposicionar;
    Exit;
  end;
  FAviso := TAvisoAtualizacao.Mostrar(FConteudo, AInfo);
  PosicionarAvisos;
end;

procedure TFrmPrincipal.AtualizarContadores;
var
  M: TItemMenu;
begin
  if FMenus.TryGetValue('pedidos', M) then
    M.Contador := VInt(Banco.Escalar('SELECT COUNT(*) FROM documento WHERE tipo = ''P'' ' +
      'AND status IN (''Aguardando'', ''Em produção'', ''Pós-processamento'', ''Pronto'')'));
  if FMenus.TryGetValue('orcamentos', M) then
    M.Contador := VInt(Banco.Escalar('SELECT COUNT(*) FROM documento WHERE tipo = ''O'' ' +
      'AND status IN (''Rascunho'', ''Enviado'', ''Aprovado'')'));
  FRodapeEmpresa.Caption := VStr(Banco.Escalar('SELECT nome_fantasia FROM empresa WHERE id = 1'));
end;

procedure TFrmPrincipal.FormActivate(Sender: TObject);
begin
  if FPaginas.ContainsKey(FAtual) then
    AtualizarContadores;
end;

procedure TFrmPrincipal.FormMouseWheel(Sender: TObject; Shift: TShiftState; WheelDelta: Integer;
  MousePos: TPoint; var Handled: Boolean);
var
  C: TWinControl;
begin
  // Rola o elemento sob o cursor (grade ou área rolável), mesmo sem foco
  C := FindVCLWindow(MousePos);
  while C <> nil do
  begin
    if C is TGrade then
    begin
      TGrade(C).Rolar(WheelDelta);
      Handled := True;
      Exit;
    end;
    if C is TScrollBox then
    begin
      with TScrollBox(C).VertScrollBar do
        Position := Position - WheelDelta div 2;
      Handled := True;
      Exit;
    end;
    if C is TCustomComboBox then
      Exit;
    C := C.Parent;
  end;
end;

procedure TFrmPrincipal.FormShortCut(var Msg: TWMKey; var Handled: Boolean);
begin
  if not Active then
    Exit;
  case Msg.CharCode of
    VK_F2:
      begin
        Handled := True;
        if TDlgDocumento.Executar(0, TIPO_ORCAMENTO) then
          AbrirPagina('orcamentos');
      end;
    VK_F3:
      begin
        Handled := True;
        if TDlgDocumento.Executar(0, TIPO_PEDIDO) then
          AbrirPagina('pedidos');
      end;
    VK_F4:
      begin
        Handled := True;
        AbrirPagina('calculadora');
      end;
    VK_F5:
      begin
        Handled := True;
        AbrirPagina(FAtual);
      end;
  end;
end;

procedure TFrmPrincipal.AppException(Sender: TObject; E: Exception);
begin
  MsgErro('Ocorreu um erro inesperado:' + sLineBreak + sLineBreak + E.Message);
end;

end.
