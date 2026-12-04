unit uPagCalculadora;

{ Calculadora rápida de preço de peça 3D. O resultado pode virar produto
  do catálogo ou um orçamento com um clique. }

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls, Vcl.StdCtrls, Vcl.Graphics,
  uTema, uComponentes, uPaginaBase, uPainelCusto, uCalculo;

type
  TPagCalculadora = class(TPagina)
  private
    FCard: TCard;
    FDescricao: TEditModerno;
    FParams: TPainelParametros;
    FResumo: TPainelResumo;
    procedure Recalcular(Sender: TObject);
    procedure BtLimparClick(Sender: TObject);
    procedure BtProdutoClick(Sender: TObject);
    procedure BtOrcamentoClick(Sender: TObject);
  protected
    procedure Montar; override;
  public
    procedure Atualizar; override;
  end;

implementation

uses
  uUtil, uServicos, uDlgCadastros, uDlgDocumento;

procedure TPagCalculadora.Montar;
var
  B: TBotao;
  X: Integer;
begin
  DefinirTitulo('Calculadora de preço', 'Descubra quanto cobrar por uma peça em segundos');
  AddAcao('Limpar', ICO_ATUALIZAR, ebSecundario, BtLimparClick);

  FCard := NovoCard(FCorpo, 32, 0, 552, 600);
  NovoRotulo(FCard, 24, 20, 'Dados da peça', 12, COR_TEXTO, True);
  NovoRotulo(FCard, 24, 46, 'Informe os dados do fatiador (peso e tempo). O preço atualiza enquanto você digita.',
    9, COR_TEXTO_SUAVE);
  FDescricao := NovoEdit(FCard, 24, 76, 500, 'Descrição (opcional)');
  FDescricao.TextHint := 'Ex.: Suporte de headset articulado';

  FParams := TPainelParametros.Create(Self);
  FParams.Construir(FCard, 24, 150);
  FParams.OnMudou := Recalcular;

  B := NovoBotao(FCard, 'Criar orçamento', ICO_DOCUMENTO, ebPrimario, BtOrcamentoClick);
  B.SetBounds(S(24), S(536), B.Width, S(40));
  X := B.Left + B.Width + S(10);
  B := NovoBotao(FCard, 'Salvar como produto', ICO_PACOTE, ebSecundario, BtProdutoClick);
  B.SetBounds(X, S(536), B.Width, S(40));

  FResumo := TPainelResumo.Create(FCorpo);
  FResumo.Parent := FCorpo;
  FResumo.SetBounds(S(604), 0, S(400), S(ALTURA_RESUMO));
  FResumo.Construir;

  FParams.CarregarListas;
  FParams.AplicarPadroes;
  Recalcular(nil);
end;

procedure TPagCalculadora.Atualizar;
var
  P: TParamsCusto;
  M, I: Integer;
begin
  // Recarrega listas (materiais/impressoras podem ter mudado) mantendo os valores
  P := FParams.Params;
  M := FParams.MaterialId;
  I := FParams.ImpressoraId;
  FParams.CarregarListas;
  FParams.DefinirParams(P, M, I);
  Recalcular(nil);
end;

procedure TPagCalculadora.Recalcular(Sender: TObject);
begin
  FResumo.Exibir(CalcularCusto(FParams.Params));
end;

procedure TPagCalculadora.BtLimparClick(Sender: TObject);
begin
  FDescricao.Clear;
  FParams.CarregarListas;
  FParams.AplicarPadroes;
  Recalcular(nil);
end;

procedure TPagCalculadora.BtProdutoClick(Sender: TObject);
begin
  if TDlgProduto.ExecutarComParams(FParams.Params, FParams.MaterialId, FParams.ImpressoraId) > 0 then
    MsgInfo('Produto salvo no catálogo.');
end;

procedure TPagCalculadora.BtOrcamentoClick(Sender: TObject);
var
  It: TItemDoc;
begin
  It := Default(TItemDoc);
  It.Descricao := Trim(FDescricao.Text);
  if It.Descricao = '' then
    It.Descricao := 'Peça impressa em 3D';
  It.MaterialId := FParams.MaterialId;
  It.MaterialNome := FParams.MaterialNome;
  It.ImpressoraId := FParams.ImpressoraId;
  It.P := FParams.Params;
  TDlgDocumento.Executar(0, TIPO_ORCAMENTO, @It);
end;

end.
