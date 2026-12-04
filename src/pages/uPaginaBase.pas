unit uPaginaBase;

{ Base das páginas exibidas na área de conteúdo da janela principal.
  TPaginaLista implementa o padrão "cabeçalho + busca + grade + ações". }

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, Vcl.Controls, Vcl.ExtCtrls,
  Vcl.StdCtrls, Vcl.Graphics, Vcl.Forms, uTema, uComponentes;

type
  TPagina = class(TPanel)
  private
    FTitulo: TLabel;
    FSubtitulo: TLabel;
    FAcoes: TPanel;
  protected
    FCabecalho: TPanel;
    FCorpo: TPanel;
    function AddAcao(const ACaption, AIcone: string; AEstilo: TEstiloBotao;
      AOnClick: TNotifyEvent): TBotao;
    procedure DefinirTitulo(const ATitulo, ASubtitulo: string);
    procedure Montar; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    procedure AfterConstruction; override;
    procedure Atualizar; virtual;
  end;

  TPaginaClass = class of TPagina;

  TPaginaLista = class(TPagina)
  private
    FTimerBusca: TTimer;
    procedure BuscaChange(Sender: TObject);
    procedure TimerBuscaTimer(Sender: TObject);
    procedure GradeDblClick(Sender: TObject);
    procedure GradeKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure BtNovoClick(Sender: TObject);
    procedure BtEditarClick(Sender: TObject);
    procedure BtExcluirClick(Sender: TObject);
  protected
    FCard: TCard;
    FBarra: TPanel;
    FBarraDireita: TPanel;
    FBusca: TEditModerno;
    FGrade: TGrade;
    FRodape: TLabel;
    FBtEditar: TBotao;
    FBtExcluir: TBotao;
    procedure Montar; override;
    procedure ConfigurarColunas; virtual; abstract;
    procedure CarregarDados(const ABusca: string); virtual; abstract;
    procedure Novo; virtual;
    procedure Editar(AId: Integer); virtual;
    procedure Excluir(AId: Integer); virtual;
    function AddAcaoBarra(const ACaption, AIcone: string; AEstilo: TEstiloBotao;
      AOnClick: TNotifyEvent): TBotao;
    function TextoNovo: string; virtual;
    function DescricaoQuantidade(N: Integer): string; virtual;
  public
    procedure Atualizar; override;
    property Grade: TGrade read FGrade;
  end;

implementation

uses
  uUtil;

{ TPagina }

constructor TPagina.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  BevelOuter := bvNone;
  ParentBackground := False;
  Color := COR_FUNDO;
  Caption := '';
  Align := alClient;
  if AOwner is TWinControl then
    Parent := TWinControl(AOwner);

  FCabecalho := NovoPainel(Self, alTop, COR_FUNDO, 96);
  FCabecalho.Padding.Left := S(32);
  FCabecalho.Padding.Right := S(32);

  FTitulo := NovoRotulo(FCabecalho, 32, 26, '', 18, COR_TEXTO, True);
  FSubtitulo := NovoRotulo(FCabecalho, 33, 60, '', 10, COR_TEXTO_SUAVE);

  FAcoes := NovoPainel(FCabecalho, alRight, COR_FUNDO, 10);
  FAcoes.AutoSize := False;

  FCorpo := NovoPainel(Self, alClient, COR_FUNDO);
  FCorpo.Padding.Left := S(32);
  FCorpo.Padding.Right := S(32);
  FCorpo.Padding.Bottom := S(28);
end;

procedure TPagina.AfterConstruction;
begin
  inherited;
  Montar;
end;

procedure TPagina.Montar;
begin
end;

procedure TPagina.Atualizar;
begin
end;

procedure TPagina.DefinirTitulo(const ATitulo, ASubtitulo: string);
begin
  FTitulo.Caption := ATitulo;
  FSubtitulo.Caption := ASubtitulo;
end;

function TPagina.AddAcao(const ACaption, AIcone: string; AEstilo: TEstiloBotao;
  AOnClick: TNotifyEvent): TBotao;
var
  I, X: Integer;
begin
  Result := NovoBotao(FAcoes, ACaption, AIcone, AEstilo, AOnClick);
  Result.Top := S(30);
  // Reorganiza da direita para a esquerda, na ordem de criação
  X := 0;
  for I := 0 to FAcoes.ControlCount - 1 do
    Inc(X, FAcoes.Controls[I].Width + S(10));
  FAcoes.Width := X;
  X := 0;
  for I := 0 to FAcoes.ControlCount - 1 do
  begin
    FAcoes.Controls[I].Left := X;
    Inc(X, FAcoes.Controls[I].Width + S(10));
  end;
end;

{ TPaginaLista }

procedure TPaginaLista.Montar;
var
  Topo: TPanel;
begin
  inherited;
  FCard := TCard.Create(FCorpo);
  FCard.Parent := FCorpo;
  FCard.Align := alClient;
  FCard.Padding.SetBounds(S(1), S(1), S(1), S(10));

  FBarra := TPanel.Create(FCard);
  FBarra.Parent := FCard;
  FBarra.Align := alTop;
  FBarra.Height := S(72);
  FBarra.BevelOuter := bvNone;
  FBarra.ParentBackground := False;
  FBarra.Color := clWhite;
  FBarra.Caption := '';
  FBarra.Padding.SetBounds(S(18), 0, S(18), 0);

  FBusca := NovoEdit(FBarra, 18, 16, 340, '', False, '', '');
  FBusca.TextHint := 'Pesquisar...';
  FBusca.OnChange := BuscaChange;

  FBarraDireita := NovoPainel(FBarra, alRight, clWhite, 10);

  Topo := NovoPainel(FCard, alTop, COR_BORDA, 1);
  Topo.Height := 1;
  Topo.Top := FBarra.Top + FBarra.Height;

  FRodape := TLabel.Create(FCard);
  FRodape.Parent := FCard;
  FRodape.Align := alBottom;
  FRodape.AlignWithMargins := True;
  FRodape.Margins.SetBounds(S(18), S(8), S(18), 0);
  AjustarFonte(FRodape.Font, 9, COR_TEXTO_SUAVE);
  FRodape.Transparent := True;

  FGrade := TGrade.Create(FCard);
  FGrade.Parent := FCard;
  FGrade.Align := alClient;
  FGrade.AlignWithMargins := True;
  FGrade.Margins.SetBounds(S(1), 0, S(1), 0);
  FGrade.OnDblClick := GradeDblClick;
  FGrade.OnKeyDown := GradeKeyDown;

  FBtExcluir := AddAcaoBarra('Excluir', ICO_EXCLUIR, ebPerigo, BtExcluirClick);
  FBtEditar := AddAcaoBarra('Editar', ICO_EDITAR, ebSecundario, BtEditarClick);

  AddAcao(TextoNovo, ICO_ADICIONAR, ebPrimario, BtNovoClick);

  ConfigurarColunas;

  FTimerBusca := TTimer.Create(Self);
  FTimerBusca.Enabled := False;
  FTimerBusca.Interval := 250;
  FTimerBusca.OnTimer := TimerBuscaTimer;
end;

function TPaginaLista.AddAcaoBarra(const ACaption, AIcone: string; AEstilo: TEstiloBotao;
  AOnClick: TNotifyEvent): TBotao;
var
  I, X: Integer;
begin
  Result := NovoBotao(FBarraDireita, ACaption, AIcone, AEstilo, AOnClick);
  Result.Top := S(17);
  // Os botões são adicionados da direita para a esquerda
  X := 0;
  for I := 0 to FBarraDireita.ControlCount - 1 do
    Inc(X, FBarraDireita.Controls[I].Width + S(8));
  FBarraDireita.Width := X;
  X := 0;
  for I := FBarraDireita.ControlCount - 1 downto 0 do
  begin
    FBarraDireita.Controls[I].Left := X;
    Inc(X, FBarraDireita.Controls[I].Width + S(8));
  end;
end;

function TPaginaLista.TextoNovo: string;
begin
  Result := 'Novo';
end;

function TPaginaLista.DescricaoQuantidade(N: Integer): string;
begin
  if N = 1 then
    Result := '1 registro'
  else
    Result := Format('%d registros', [N]);
end;

procedure TPaginaLista.Atualizar;
var
  Id: Integer;
begin
  Id := FGrade.IdSelecionado;
  Screen.Cursor := crHourGlass;
  try
    CarregarDados(Trim(FBusca.Text));
  finally
    Screen.Cursor := crDefault;
  end;
  if Id > 0 then
    FGrade.SelecionarId(Id);
  FRodape.Caption := DescricaoQuantidade(FGrade.Quantidade);
end;

procedure TPaginaLista.BuscaChange(Sender: TObject);
begin
  FTimerBusca.Enabled := False;
  FTimerBusca.Enabled := True;
end;

procedure TPaginaLista.TimerBuscaTimer(Sender: TObject);
begin
  FTimerBusca.Enabled := False;
  Atualizar;
end;

procedure TPaginaLista.GradeDblClick(Sender: TObject);
begin
  if FGrade.IdSelecionado > 0 then
    Editar(FGrade.IdSelecionado);
end;

procedure TPaginaLista.GradeKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_RETURN) and (FGrade.IdSelecionado > 0) then
    Editar(FGrade.IdSelecionado)
  else if (Key = VK_DELETE) and (FGrade.IdSelecionado > 0) then
    Excluir(FGrade.IdSelecionado);
end;

procedure TPaginaLista.BtNovoClick(Sender: TObject);
begin
  Novo;
end;

procedure TPaginaLista.BtEditarClick(Sender: TObject);
begin
  if FGrade.IdSelecionado = 0 then
    MsgInfo('Selecione um registro na lista.')
  else
    Editar(FGrade.IdSelecionado);
end;

procedure TPaginaLista.BtExcluirClick(Sender: TObject);
begin
  if FGrade.IdSelecionado = 0 then
    MsgInfo('Selecione um registro na lista.')
  else
    Excluir(FGrade.IdSelecionado);
end;

procedure TPaginaLista.Novo;
begin
end;

procedure TPaginaLista.Editar(AId: Integer);
begin
end;

procedure TPaginaLista.Excluir(AId: Integer);
begin
end;

end.
