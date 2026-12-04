unit uDlgItem;

{ Edição de um item de orçamento/pedido: produto do catálogo ou peça
  personalizada, com cálculo em tempo real e opção de preço manual. }

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Math, Vcl.Controls,
  Vcl.StdCtrls, Vcl.Forms, Vcl.Graphics, uTema, uComponentes, uDlgBase,
  uPainelCusto, uCalculo, uServicos;

type
  TDlgItem = class(TDlgBase)
  private
    FItem: TItemDoc;
    FProdutos: TArray<TProdutoInfo>;
    FCarregando: Boolean;
    CbProduto: TComboModerno;
    EdDescricao: TEditModerno;
    FParams: TPainelParametros;
    CkManual: TCheckBox;
    EdPrecoManual: TEditModerno;
    FResumo: TPainelResumo;
    procedure ProdutoChange(Sender: TObject);
    procedure ManualClick(Sender: TObject);
    procedure Recalcular(Sender: TObject);
    function Resultado: TResultadoCusto;
    procedure CarregarItem;
  protected
    function Validar: Boolean; override;
    procedure Salvar; override;
  public
    constructor Create(AOwner: TComponent); override;
    class function Executar(var AItem: TItemDoc; ANovo: Boolean): Boolean;
  end;

implementation

uses
  uUtil, uBanco;

constructor TDlgItem.Create(AOwner: TComponent);
var
  P: TProdutoInfo;
begin
  inherited;
  DefinirTamanho(960, 690);
  DefinirTitulo('Item', 'Escolha um produto do catálogo ou descreva uma peça personalizada', ICO_PACOTE);

  CbProduto := NovoCombo(FCorpo, 28, 16, 230, 'Produto do catálogo');
  CbProduto.AdicionarId('— Peça personalizada —', 0);
  FProdutos := ListarProdutos;
  for P in FProdutos do
    CbProduto.AdicionarId(P.Nome, P.Id);
  CbProduto.ItemIndex := 0;
  CbProduto.OnChange := ProdutoChange;

  EdDescricao := NovoEdit(FCorpo, 273, 16, 255, 'Descrição do item *');

  FParams := TPainelParametros.Create(Self);
  FParams.Construir(FCorpo, 28, 92);
  FParams.OnMudou := Recalcular;
  FParams.CarregarListas;

  CkManual := NovaCheck(FCorpo, 28, 482, 250, 'Definir preço unitário manualmente');
  CkManual.OnClick := ManualClick;
  EdPrecoManual := NovoEdit(FCorpo, 300, 474, 200, '', True, '', 'R$');
  EdPrecoManual.Casas := 2;
  EdPrecoManual.OnChange := Recalcular;

  FResumo := TPainelResumo.Create(Self);
  FResumo.Parent := FCorpo;
  FResumo.SetBounds(S(560), S(16), S(372), S(ALTURA_RESUMO - 30));
  FResumo.Construir;
end;

class function TDlgItem.Executar(var AItem: TItemDoc; ANovo: Boolean): Boolean;
var
  D: TDlgItem;
begin
  D := TDlgItem.Create(Application);
  try
    D.FItem := AItem;
    if ANovo then
    begin
      D.DefinirTitulo('Adicionar item', 'Escolha um produto do catálogo ou descreva uma peça personalizada', ICO_ADICIONAR);
      D.FParams.AplicarPadroes;
      D.EdPrecoManual.Valor := 0;
    end
    else
    begin
      D.DefinirTitulo('Editar item', AItem.Descricao, ICO_EDITAR);
      D.CarregarItem;
    end;
    D.ManualClick(nil);
    D.Recalcular(nil);
    Result := D.ShowModal = mrOk;
    if Result then
      AItem := D.FItem;
  finally
    D.Free;
  end;
end;

procedure TDlgItem.CarregarItem;
begin
  FCarregando := True;
  try
    CbProduto.SelecionarId(FItem.ProdutoId);
    if CbProduto.ItemIndex < 0 then
      CbProduto.ItemIndex := 0;
    EdDescricao.Text := FItem.Descricao;
    FParams.DefinirParams(FItem.P, FItem.MaterialId, FItem.ImpressoraId);
    CkManual.Checked := FItem.PrecoManual;
    EdPrecoManual.Valor := FItem.PrecoUnitManual;
  finally
    FCarregando := False;
  end;
end;

procedure TDlgItem.ProdutoChange(Sender: TObject);
var
  Prod: TProdutoInfo;
  P: TParamsCusto;
  Imp: TImpressoraInfo;
  Qtd: Double;
begin
  if FCarregando or (CbProduto.IdSelecionado = 0) then
    Exit;
  if not ObterProduto(CbProduto.IdSelecionado, Prod) then
    Exit;
  Qtd := Max(FParams.EdQtd.Valor, 1);
  P := ParamsPadrao;
  P.Quantidade := Qtd;
  P.PesoG := Prod.PesoG;
  P.TempoH := Prod.TempoH;
  P.MaoObraMin := Prod.MaoObraMin;
  P.Extras := Prod.Extras;
  if Prod.TemMargem then
    P.MargemPct := Prod.Margem;
  if Prod.MaterialId > 0 then
    P.PrecoKg := VNum(Banco.Escalar('SELECT preco_kg FROM material WHERE id = :id', [Prod.MaterialId]));
  for Imp in ListarImpressoras(False) do
    if Imp.Id = Prod.ImpressoraId then
      AplicarImpressora(P, Imp);
  FParams.DefinirParams(P, Prod.MaterialId, Prod.ImpressoraId);
  EdDescricao.Text := Prod.Nome;
  Recalcular(nil);
end;

procedure TDlgItem.ManualClick(Sender: TObject);
begin
  EdPrecoManual.Caixa.Visible := CkManual.Checked;
  if CkManual.Checked and (EdPrecoManual.Valor <= 0) then
    EdPrecoManual.Valor := CalcularCusto(FParams.Params).PrecoUnit;
  if CkManual.Checked and Visible and EdPrecoManual.CanFocus then
    EdPrecoManual.SetFocus;
  Recalcular(nil);
end;

function TDlgItem.Resultado: TResultadoCusto;
var
  P: TParamsCusto;
begin
  P := FParams.Params;
  Result := CalcularCusto(P);
  if CkManual.Checked then
    Result := AplicarPrecoManual(Result, EdPrecoManual.Valor, P.ImpostosPct);
end;

procedure TDlgItem.Recalcular(Sender: TObject);
begin
  if FResumo <> nil then
    FResumo.Exibir(Resultado);
end;

function TDlgItem.Validar: Boolean;
var
  P: TParamsCusto;
begin
  P := FParams.Params;
  Result := Exigir(Trim(EdDescricao.Text) <> '', 'Informe a descrição do item.', EdDescricao) and
    Exigir((P.PesoG > 0) or (P.TempoH > 0) or (P.Extras > 0) or (P.MaoObraMin > 0) or CkManual.Checked,
      'Informe peso, tempo ou um preço manual para o item.', FParams.EdPeso) and
    Exigir(not CkManual.Checked or (EdPrecoManual.Valor > 0), 'Informe o preço unitário.', EdPrecoManual);
end;

procedure TDlgItem.Salvar;
begin
  FItem.ProdutoId := CbProduto.IdSelecionado;
  FItem.Descricao := Trim(EdDescricao.Text);
  FItem.MaterialId := FParams.MaterialId;
  FItem.MaterialNome := FParams.MaterialNome;
  FItem.ImpressoraId := FParams.ImpressoraId;
  FItem.P := FParams.Params;
  FItem.PrecoManual := CkManual.Checked;
  FItem.PrecoUnitManual := EdPrecoManual.Valor;
end;

end.
