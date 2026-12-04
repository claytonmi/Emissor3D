unit uPagCadastros;

{ Páginas de lista: clientes, produtos (catálogo), materiais e impressoras. }

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls, uTema, uComponentes, uPaginaBase;

type
  TPagClientes = class(TPaginaLista)
  protected
    procedure Montar; override;
    procedure ConfigurarColunas; override;
    procedure CarregarDados(const ABusca: string); override;
    procedure Novo; override;
    procedure Editar(AId: Integer); override;
    procedure Excluir(AId: Integer); override;
    function TextoNovo: string; override;
    function DescricaoQuantidade(N: Integer): string; override;
  end;

  TPagProdutos = class(TPaginaLista)
  private
    procedure BtOrcarClick(Sender: TObject);
  protected
    procedure Montar; override;
    procedure ConfigurarColunas; override;
    procedure CarregarDados(const ABusca: string); override;
    procedure Novo; override;
    procedure Editar(AId: Integer); override;
    procedure Excluir(AId: Integer); override;
    function TextoNovo: string; override;
    function DescricaoQuantidade(N: Integer): string; override;
  end;

  TPagMateriais = class(TPaginaLista)
  protected
    procedure Montar; override;
    procedure ConfigurarColunas; override;
    procedure CarregarDados(const ABusca: string); override;
    procedure Novo; override;
    procedure Editar(AId: Integer); override;
    procedure Excluir(AId: Integer); override;
    function TextoNovo: string; override;
  end;

  TPagImpressoras = class(TPaginaLista)
  protected
    procedure Montar; override;
    procedure ConfigurarColunas; override;
    procedure CarregarDados(const ABusca: string); override;
    procedure Novo; override;
    procedure Editar(AId: Integer); override;
    procedure Excluir(AId: Integer); override;
    function TextoNovo: string; override;
  end;

implementation

uses
  FireDAC.Comp.Client, uUtil, uBanco, uCalculo, uServicos, uDlgCadastros, uDlgDocumento;

function Filtro(const ABusca: string): string;
begin
  Result := '%' + ABusca + '%';
end;

{ TPagClientes }

procedure TPagClientes.Montar;
begin
  inherited;
  DefinirTitulo('Clientes', 'Cadastro de clientes com histórico de compras');
  FBusca.TextHint := 'Pesquisar por nome, telefone, documento ou cidade...';
end;

function TPagClientes.TextoNovo: string;
begin
  Result := 'Novo cliente';
end;

function TPagClientes.DescricaoQuantidade(N: Integer): string;
begin
  Result := Format('%d cliente(s)', [N]);
end;

procedure TPagClientes.ConfigurarColunas;
begin
  FGrade.AddColuna('Nome', 'nome', tcForte, 26);
  FGrade.AddColuna('Telefone', 'telefone', tcTexto, 14);
  FGrade.AddColuna('E-mail', 'email', tcSuave, 18);
  FGrade.AddColuna('Cidade', 'cidade_uf', tcSuave, 14);
  FGrade.AddColuna('Pedidos', 'pedidos', tcInteiro, 8, taCenter);
  FGrade.AddColuna('Total comprado', 'total', tcMoedaForte, 13, taRightJustify);
end;

procedure TPagClientes.CarregarDados(const ABusca: string);
var
  Q: TFDQuery;
begin
  Q := Banco.Abrir(
    'SELECT c.id, c.nome, c.telefone, c.email, ' +
    'TRIM(COALESCE(c.cidade, '''') || CASE WHEN COALESCE(c.uf, '''') <> '''' THEN ''/'' || c.uf ELSE '''' END) AS cidade_uf, ' +
    '(SELECT COUNT(*) FROM documento d WHERE d.cliente_id = c.id AND d.tipo = ''P'' AND d.status <> ''Cancelado'') AS pedidos, ' +
    '(SELECT COALESCE(SUM(d.total), 0) FROM documento d WHERE d.cliente_id = c.id AND d.tipo = ''P'' AND d.status <> ''Cancelado'') AS total ' +
    'FROM cliente c WHERE c.nome LIKE :b OR c.telefone LIKE :b OR c.documento LIKE :b OR c.cidade LIKE :b ' +
    'ORDER BY c.nome COLLATE NOCASE', [Filtro(ABusca)]);
  try
    FGrade.CarregarDataSet(Q);
  finally
    Q.Free;
  end;
end;

procedure TPagClientes.Novo;
var
  Id: Integer;
begin
  Id := TDlgCliente.Executar(0);
  if Id > 0 then
  begin
    Atualizar;
    FGrade.SelecionarId(Id);
  end;
end;

procedure TPagClientes.Editar(AId: Integer);
begin
  if TDlgCliente.Executar(AId) > 0 then
    Atualizar;
end;

procedure TPagClientes.Excluir(AId: Integer);
var
  N: Integer;
begin
  N := VInt(Banco.Escalar('SELECT COUNT(*) FROM documento WHERE cliente_id = :id', [AId]));
  if N > 0 then
  begin
    MsgAviso(Format('Este cliente possui %d orçamento(s)/pedido(s) e não pode ser excluído.', [N]));
    Exit;
  end;
  if Confirmar('Excluir o cliente selecionado?') then
  begin
    Banco.Exec('DELETE FROM cliente WHERE id = :id', [AId]);
    Atualizar;
  end;
end;

{ TPagProdutos }

procedure TPagProdutos.Montar;
begin
  inherited;
  DefinirTitulo('Produtos', 'Catálogo de peças com preço sugerido sempre atualizado');
  FBusca.TextHint := 'Pesquisar produto...';
  AddAcaoBarra('Orçar', ICO_DOCUMENTO, ebSuave, BtOrcarClick);
end;

function TPagProdutos.TextoNovo: string;
begin
  Result := 'Novo produto';
end;

function TPagProdutos.DescricaoQuantidade(N: Integer): string;
begin
  Result := Format('%d produto(s)  ·  preços recalculados com os custos atuais de material, máquina e configuração', [N]);
end;

procedure TPagProdutos.ConfigurarColunas;
begin
  FGrade.AddColuna('Produto', 'nome', tcForte, 26);
  FGrade.AddColuna('Material', 'material', tcSuave, 16);
  FGrade.AddColuna('Peso', 'peso', tcTexto, 9, taRightJustify);
  FGrade.AddColuna('Tempo', 'tempo', tcTexto, 9, taRightJustify);
  FGrade.AddColuna('Custo', 'custo', tcMoeda, 11, taRightJustify);
  FGrade.AddColuna('Preço sugerido', 'preco', tcMoedaForte, 13, taRightJustify);
  FGrade.AddColuna('Situação', 'situacao', tcStatus, 10);
end;

procedure TPagProdutos.CarregarDados(const ABusca: string);
var
  Q: TFDQuery;
  Prod: TProdutoInfo;
  R: TResultadoCusto;
begin
  Q := Banco.Abrir('SELECT p.*, m.nome AS material FROM produto p ' +
    'LEFT JOIN material m ON m.id = p.material_id ' +
    'WHERE p.nome LIKE :b OR p.descricao LIKE :b ORDER BY p.ativo DESC, p.nome COLLATE NOCASE',
    [Filtro(ABusca)]);
  try
    FGrade.Limpar;
    while not Q.Eof do
    begin
      Prod := Default(TProdutoInfo);
      Prod.Id := Q.FieldByName('id').AsInteger;
      Prod.MaterialId := VInt(Q.FieldByName('material_id').Value);
      Prod.ImpressoraId := VInt(Q.FieldByName('impressora_id').Value);
      Prod.PesoG := VNum(Q.FieldByName('peso_g').Value);
      Prod.TempoH := VNum(Q.FieldByName('tempo_h').Value);
      Prod.MaoObraMin := VNum(Q.FieldByName('mao_obra_min').Value);
      Prod.Extras := VNum(Q.FieldByName('extras').Value);
      Prod.TemMargem := not Q.FieldByName('margem').IsNull;
      Prod.Margem := VNum(Q.FieldByName('margem').Value);
      R := PrecoSugeridoProduto(Prod);
      FGrade.AddLinha(Prod.Id, [Q.FieldByName('nome').AsString, Q.FieldByName('material').AsString,
        FmtPeso(Prod.PesoG), FmtHoras(Prod.TempoH), R.CustoUnit, R.PrecoUnit,
        IfThenStr(VInt(Q.FieldByName('ativo').Value) = 1, 'Ativo', 'Inativo')]);
      Q.Next;
    end;
    FGrade.Finalizar;
  finally
    Q.Free;
  end;
end;

procedure TPagProdutos.Novo;
var
  Id: Integer;
begin
  Id := TDlgProduto.Executar(0);
  if Id > 0 then
  begin
    Atualizar;
    FGrade.SelecionarId(Id);
  end;
end;

procedure TPagProdutos.Editar(AId: Integer);
begin
  if TDlgProduto.Executar(AId) > 0 then
    Atualizar;
end;

procedure TPagProdutos.Excluir(AId: Integer);
begin
  if Confirmar('Excluir o produto selecionado?' + sLineBreak +
    'Orçamentos e pedidos já emitidos não serão alterados.') then
  begin
    Banco.Exec('DELETE FROM produto WHERE id = :id', [AId]);
    Atualizar;
  end;
end;

procedure TPagProdutos.BtOrcarClick(Sender: TObject);
var
  Prod: TProdutoInfo;
  It: TItemDoc;
  Imp: TImpressoraInfo;
begin
  if not ObterProduto(FGrade.IdSelecionado, Prod) then
  begin
    MsgInfo('Selecione um produto.');
    Exit;
  end;
  It := Default(TItemDoc);
  It.ProdutoId := Prod.Id;
  It.Descricao := Prod.Nome;
  It.MaterialId := Prod.MaterialId;
  It.ImpressoraId := Prod.ImpressoraId;
  It.P := ParamsPadrao;
  It.P.PesoG := Prod.PesoG;
  It.P.TempoH := Prod.TempoH;
  It.P.MaoObraMin := Prod.MaoObraMin;
  It.P.Extras := Prod.Extras;
  if Prod.TemMargem then
    It.P.MargemPct := Prod.Margem;
  if Prod.MaterialId > 0 then
  begin
    It.P.PrecoKg := VNum(Banco.Escalar('SELECT preco_kg FROM material WHERE id = :id', [Prod.MaterialId]));
    It.MaterialNome := VStr(Banco.Escalar('SELECT nome FROM material WHERE id = :id', [Prod.MaterialId]));
  end;
  for Imp in ListarImpressoras(False) do
    if Imp.Id = Prod.ImpressoraId then
      AplicarImpressora(It.P, Imp);
  TDlgDocumento.Executar(0, TIPO_ORCAMENTO, @It);
end;

{ TPagMateriais }

procedure TPagMateriais.Montar;
begin
  inherited;
  DefinirTitulo('Materiais', 'Filamentos e resinas com preço por kg e estoque');
  FBusca.TextHint := 'Pesquisar por nome, tipo, marca ou cor...';
end;

function TPagMateriais.TextoNovo: string;
begin
  Result := 'Novo material';
end;

procedure TPagMateriais.ConfigurarColunas;
begin
  FGrade.AddColuna('Material', 'nome', tcForte, 24);
  FGrade.AddColuna('Tipo', 'tipo', tcTexto, 9);
  FGrade.AddColuna('Marca', 'marca', tcSuave, 13);
  FGrade.AddColuna('Cor', 'cor', tcSuave, 11);
  FGrade.AddColuna('Preço/kg', 'preco_kg', tcMoedaForte, 11, taRightJustify);
  FGrade.AddColuna('Custo/g', 'custo_g', tcTexto, 10, taRightJustify);
  FGrade.AddColuna('Estoque', 'estoque', tcTexto, 10, taRightJustify);
  FGrade.AddColuna('Situação', 'situacao', tcStatus, 10);
end;

procedure TPagMateriais.CarregarDados(const ABusca: string);
var
  Q: TFDQuery;
begin
  Q := Banco.Abrir('SELECT * FROM material WHERE nome LIKE :b OR tipo LIKE :b OR marca LIKE :b OR cor LIKE :b ' +
    'ORDER BY ativo DESC, nome COLLATE NOCASE', [Filtro(ABusca)]);
  try
    FGrade.Limpar;
    while not Q.Eof do
    begin
      FGrade.AddLinha(Q.FieldByName('id').AsInteger, [Q.FieldByName('nome').AsString,
        Q.FieldByName('tipo').AsString, Q.FieldByName('marca').AsString, Q.FieldByName('cor').AsString,
        VNum(Q.FieldByName('preco_kg').Value),
        FormatFloat('"R$ "0.000', VNum(Q.FieldByName('preco_kg').Value) / 1000),
        FmtPeso(VNum(Q.FieldByName('estoque_g').Value)),
        IfThenStr(VInt(Q.FieldByName('ativo').Value) = 1, 'Ativo', 'Inativo')]);
      Q.Next;
    end;
    FGrade.Finalizar;
  finally
    Q.Free;
  end;
end;

procedure TPagMateriais.Novo;
var
  Id: Integer;
begin
  Id := TDlgMaterial.Executar(0);
  if Id > 0 then
  begin
    Atualizar;
    FGrade.SelecionarId(Id);
  end;
end;

procedure TPagMateriais.Editar(AId: Integer);
begin
  if TDlgMaterial.Executar(AId) > 0 then
    Atualizar;
end;

procedure TPagMateriais.Excluir(AId: Integer);
begin
  if Confirmar('Excluir o material selecionado?' + sLineBreak +
    'Produtos que o utilizam ficarão sem material definido.') then
  begin
    Banco.Exec('UPDATE produto SET material_id = NULL WHERE material_id = :id', [AId]);
    Banco.Exec('DELETE FROM material WHERE id = :id', [AId]);
    Atualizar;
  end;
end;

{ TPagImpressoras }

procedure TPagImpressoras.Montar;
begin
  inherited;
  DefinirTitulo('Impressoras', 'Máquinas usadas no cálculo de energia, depreciação e manutenção');
  FBusca.TextHint := 'Pesquisar impressora...';
end;

function TPagImpressoras.TextoNovo: string;
begin
  Result := 'Nova impressora';
end;

procedure TPagImpressoras.ConfigurarColunas;
begin
  FGrade.AddColuna('Impressora', 'nome', tcForte, 22);
  FGrade.AddColuna('Modelo', 'modelo', tcSuave, 15);
  FGrade.AddColuna('Potência', 'potencia', tcTexto, 10, taRightJustify);
  FGrade.AddColuna('Valor', 'valor', tcMoeda, 12, taRightJustify);
  FGrade.AddColuna('Vida útil', 'vida', tcTexto, 10, taRightJustify);
  FGrade.AddColuna('Custo/hora', 'custo_h', tcMoedaForte, 12, taRightJustify);
  FGrade.AddColuna('Situação', 'situacao', tcStatus, 10);
end;

procedure TPagImpressoras.CarregarDados(const ABusca: string);
var
  Q: TFDQuery;
  Kwh: Double;
begin
  Kwh := Banco.Config.CustoKwh;
  Q := Banco.Abrir('SELECT * FROM impressora WHERE nome LIKE :b OR modelo LIKE :b ' +
    'ORDER BY ativo DESC, nome COLLATE NOCASE', [Filtro(ABusca)]);
  try
    FGrade.Limpar;
    while not Q.Eof do
    begin
      FGrade.AddLinha(Q.FieldByName('id').AsInteger, [Q.FieldByName('nome').AsString,
        Q.FieldByName('modelo').AsString,
        FmtNum(VNum(Q.FieldByName('potencia_w').Value), 0) + ' W',
        VNum(Q.FieldByName('valor').Value),
        FmtNum(VNum(Q.FieldByName('vida_util_h').Value), 0) + ' h',
        CustoHoraImpressora(VNum(Q.FieldByName('potencia_w').Value), Kwh, VNum(Q.FieldByName('valor').Value),
          VNum(Q.FieldByName('vida_util_h').Value), VNum(Q.FieldByName('manutencao_h').Value)),
        IfThenStr(VInt(Q.FieldByName('ativo').Value) = 1, 'Ativo', 'Inativo')]);
      Q.Next;
    end;
    FGrade.Finalizar;
  finally
    Q.Free;
  end;
end;

procedure TPagImpressoras.Novo;
var
  Id: Integer;
begin
  Id := TDlgImpressora.Executar(0);
  if Id > 0 then
  begin
    Atualizar;
    FGrade.SelecionarId(Id);
  end;
end;

procedure TPagImpressoras.Editar(AId: Integer);
begin
  if TDlgImpressora.Executar(AId) > 0 then
    Atualizar;
end;

procedure TPagImpressoras.Excluir(AId: Integer);
begin
  if Confirmar('Excluir a impressora selecionada?') then
  begin
    Banco.Exec('UPDATE produto SET impressora_id = NULL WHERE impressora_id = :id', [AId]);
    Banco.Exec('DELETE FROM impressora WHERE id = :id', [AId]);
    Atualizar;
  end;
end;

end.
