unit uDlgCadastros;

{ Janelas de cadastro: cliente, material, impressora e produto. }

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Math, Vcl.Controls,
  Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.Forms, Vcl.Graphics, FireDAC.Comp.Client,
  uTema, uComponentes, uDlgBase, uPainelCusto, uCalculo, uServicos;

type
  TDlgCliente = class(TDlgBase)
  private
    FId: Integer;
    EdNome, EdDocumento, EdTelefone, EdEmail, EdCep, EdRua, EdNumero, EdBairro,
      EdCidade: TEditModerno;
    CbUf: TComboModerno;
    MmObs: TMemo;
    procedure Carregar;
  protected
    function Validar: Boolean; override;
    procedure Salvar; override;
  public
    constructor Create(AOwner: TComponent); override;
    class function Executar(AId: Integer = 0): Integer;
  end;

  TDlgMaterial = class(TDlgBase)
  private
    FId: Integer;
    EdNome, EdMarca, EdCor, EdPreco, EdEstoque: TEditModerno;
    CbTipo: TComboModerno;
    CkAtivo: TCheckBox;
    LbCustoGrama: TLabel;
    procedure Recalcular(Sender: TObject);
    procedure Carregar;
  protected
    function Validar: Boolean; override;
    procedure Salvar; override;
  public
    constructor Create(AOwner: TComponent); override;
    class function Executar(AId: Integer = 0): Integer;
  end;

  TDlgImpressora = class(TDlgBase)
  private
    FId: Integer;
    EdNome, EdModelo, EdPotencia, EdValor, EdVida, EdManut: TEditModerno;
    CkAtivo: TCheckBox;
    LbCustoHora, LbDetalhe: TLabel;
    procedure Recalcular(Sender: TObject);
    procedure Carregar;
  protected
    function Validar: Boolean; override;
    procedure Salvar; override;
  public
    constructor Create(AOwner: TComponent); override;
    class function Executar(AId: Integer = 0): Integer;
  end;

  TDlgProduto = class(TDlgBase)
  private
    FId: Integer;
    EdNome: TEditModerno;
    EdDescricao: TEditModerno;
    CkAtivo: TCheckBox;
    FParams: TPainelParametros;
    FResumo: TPainelResumo;
    procedure Recalcular(Sender: TObject);
    procedure Carregar;
  protected
    function Validar: Boolean; override;
    procedure Salvar; override;
  public
    constructor Create(AOwner: TComponent); override;
    class function Executar(AId: Integer = 0): Integer;
    class function ExecutarComParams(const P: TParamsCusto; AMaterialId, AImpressoraId: Integer): Integer;
  end;

implementation

uses
  uUtil, uBanco;

{ TDlgCliente }

constructor TDlgCliente.Create(AOwner: TComponent);
var
  UF: string;
begin
  inherited;
  DefinirTamanho(720, 612);
  DefinirTitulo('Cliente', 'Dados de contato e endereço para orçamentos e entregas', ICO_PESSOA);

  EdNome := NovoEdit(FCorpo, 28, 20, 664, 'Nome completo / Razão social *');
  EdDocumento := NovoEdit(FCorpo, 28, 94, 210, 'CPF / CNPJ');
  EdTelefone := NovoEdit(FCorpo, 255, 94, 200, 'Telefone / WhatsApp');
  EdEmail := NovoEdit(FCorpo, 472, 94, 220, 'E-mail');

  EdCep := NovoEdit(FCorpo, 28, 168, 140, 'CEP');
  EdRua := NovoEdit(FCorpo, 185, 168, 390, 'Rua / Logradouro');
  EdNumero := NovoEdit(FCorpo, 592, 168, 100, 'Número');

  EdBairro := NovoEdit(FCorpo, 28, 242, 250, 'Bairro');
  EdCidade := NovoEdit(FCorpo, 295, 242, 290, 'Cidade');
  CbUf := NovoCombo(FCorpo, 602, 242, 90, 'UF');
  CbUf.Items.Add('');
  for UF in UFS do
    CbUf.Items.Add(UF);

  MmObs := NovoMemo(FCorpo, 28, 316, 664, 110, 'Observações');
end;

class function TDlgCliente.Executar(AId: Integer): Integer;
var
  D: TDlgCliente;
begin
  Result := 0;
  D := TDlgCliente.Create(Application);
  try
    D.FId := AId;
    if AId > 0 then
      D.Carregar
    else
      D.DefinirTitulo('Novo cliente', 'Dados de contato e endereço para orçamentos e entregas', ICO_PESSOA);
    if D.ShowModal = mrOk then
      Result := D.FId;
  finally
    D.Free;
  end;
end;

procedure TDlgCliente.Carregar;
var
  Q: TFDQuery;
begin
  Q := Banco.Abrir('SELECT * FROM cliente WHERE id = :id', [FId]);
  try
    EdNome.Text := Q.FieldByName('nome').AsString;
    EdDocumento.Text := Q.FieldByName('documento').AsString;
    EdTelefone.Text := Q.FieldByName('telefone').AsString;
    EdEmail.Text := Q.FieldByName('email').AsString;
    EdCep.Text := Q.FieldByName('cep').AsString;
    EdRua.Text := Q.FieldByName('rua').AsString;
    EdNumero.Text := Q.FieldByName('numero').AsString;
    EdBairro.Text := Q.FieldByName('bairro').AsString;
    EdCidade.Text := Q.FieldByName('cidade').AsString;
    CbUf.SelecionarTexto(Q.FieldByName('uf').AsString);
    MmObs.Text := Q.FieldByName('observacao').AsString;
  finally
    Q.Free;
  end;
  DefinirTitulo('Editar cliente', EdNome.Text, ICO_PESSOA);
end;

function TDlgCliente.Validar: Boolean;
var
  Doc: string;
begin
  Doc := SomenteDigitos(EdDocumento.Text);
  Result := Exigir(Trim(EdNome.Text) <> '', 'Informe o nome do cliente.', EdNome) and
    Exigir((Doc = '') or (Length(Doc) = 11) or (Length(Doc) = 14),
      'CPF deve ter 11 dígitos e CNPJ 14 dígitos.', EdDocumento) and
    Exigir((Trim(EdEmail.Text) = '') or (Pos('@', EdEmail.Text) > 1),
      'Informe um e-mail válido.', EdEmail);
end;

procedure TDlgCliente.Salvar;
var
  Params: TArray<Variant>;
begin
  Params := ArrV([Trim(EdNome.Text), FormatarDocumento(EdDocumento.Text), FormatarTelefone(EdTelefone.Text),
    Trim(EdEmail.Text), Trim(EdCep.Text), Trim(EdRua.Text), Trim(EdNumero.Text), Trim(EdBairro.Text),
    Trim(EdCidade.Text), CbUf.Text, MmObs.Text]);
  if FId = 0 then
  begin
    Banco.Exec('INSERT INTO cliente (nome, documento, telefone, email, cep, rua, numero, bairro, ' +
      'cidade, uf, observacao) VALUES (:a, :b, :c, :d, :e, :f, :g, :h, :i, :j, :k)', Params);
    FId := Banco.UltimoId;
  end
  else
    Banco.Exec('UPDATE cliente SET nome = :a, documento = :b, telefone = :c, email = :d, cep = :e, ' +
      'rua = :f, numero = :g, bairro = :h, cidade = :i, uf = :j, observacao = :k WHERE id = :id',
      Params + ArrV([FId]));
end;

{ TDlgMaterial }

constructor TDlgMaterial.Create(AOwner: TComponent);
var
  T: string;
  Info: TCard;
begin
  inherited;
  DefinirTamanho(620, 470);
  DefinirTitulo('Novo material', 'Filamento ou resina usado na produção', ICO_PALETA);

  EdNome := NovoEdit(FCorpo, 28, 20, 564, 'Nome *  (ex.: PLA Preto Fosco)');
  CbTipo := NovoCombo(FCorpo, 28, 94, 170, 'Tipo');
  for T in TIPOS_MATERIAL do
    CbTipo.Items.Add(T);
  EdMarca := NovoEdit(FCorpo, 215, 94, 180, 'Marca');
  EdCor := NovoEdit(FCorpo, 412, 94, 180, 'Cor');

  EdPreco := NovoEdit(FCorpo, 28, 168, 180, 'Preço pago por kg *', True, '', 'R$');
  EdPreco.Casas := 2;
  EdPreco.OnChange := Recalcular;
  EdEstoque := NovoEdit(FCorpo, 225, 168, 170, 'Estoque atual', True, 'g');
  EdEstoque.Casas := 0;
  CkAtivo := NovaCheck(FCorpo, 412, 200, 180, 'Material ativo');
  CkAtivo.Checked := True;

  Info := NovoCard(FCorpo, 28, 246, 564, 52);
  Info.CorFundo := COR_PRIMARIA_SUAVE;
  Info.CorBorda := clNone;
  LbCustoGrama := NovoRotulo(Info, 18, 15, '', 10, COR_PRIMARIA, True);
  Recalcular(nil);
end;

class function TDlgMaterial.Executar(AId: Integer): Integer;
var
  D: TDlgMaterial;
begin
  Result := 0;
  D := TDlgMaterial.Create(Application);
  try
    D.FId := AId;
    if AId > 0 then
      D.Carregar
    else
      D.CbTipo.ItemIndex := 0;
    if D.ShowModal = mrOk then
      Result := D.FId;
  finally
    D.Free;
  end;
end;

procedure TDlgMaterial.Carregar;
var
  Q: TFDQuery;
begin
  Q := Banco.Abrir('SELECT * FROM material WHERE id = :id', [FId]);
  try
    EdNome.Text := Q.FieldByName('nome').AsString;
    CbTipo.SelecionarTexto(Q.FieldByName('tipo').AsString);
    EdMarca.Text := Q.FieldByName('marca').AsString;
    EdCor.Text := Q.FieldByName('cor').AsString;
    EdPreco.Valor := VNum(Q.FieldByName('preco_kg').Value);
    EdEstoque.Valor := VNum(Q.FieldByName('estoque_g').Value);
    CkAtivo.Checked := VInt(Q.FieldByName('ativo').Value) = 1;
  finally
    Q.Free;
  end;
  DefinirTitulo('Editar material', EdNome.Text, ICO_PALETA);
end;

procedure TDlgMaterial.Recalcular(Sender: TObject);
begin
  LbCustoGrama.Caption := Format('Custo por grama: %s   ·   Peça de 100 g: %s',
    [FormatFloat('"R$ "0.0000', EdPreco.Valor / 1000), FmtMoeda(EdPreco.Valor / 10)]);
end;

function TDlgMaterial.Validar: Boolean;
begin
  Result := Exigir(Trim(EdNome.Text) <> '', 'Informe o nome do material.', EdNome) and
    Exigir(EdPreco.Valor > 0, 'Informe o preço pago por kg.', EdPreco);
end;

procedure TDlgMaterial.Salvar;
var
  P: TArray<Variant>;
begin
  P := ArrV([Trim(EdNome.Text), CbTipo.Text, Trim(EdMarca.Text), Trim(EdCor.Text), EdPreco.Valor,
    EdEstoque.Valor, Ord(CkAtivo.Checked)]);
  if FId = 0 then
  begin
    Banco.Exec('INSERT INTO material (nome, tipo, marca, cor, preco_kg, estoque_g, ativo) ' +
      'VALUES (:a, :b, :c, :d, :e, :f, :g)', P);
    FId := Banco.UltimoId;
  end
  else
    Banco.Exec('UPDATE material SET nome = :a, tipo = :b, marca = :c, cor = :d, preco_kg = :e, ' +
      'estoque_g = :f, ativo = :g WHERE id = :id', P + ArrV([FId]));
end;

{ TDlgImpressora }

constructor TDlgImpressora.Create(AOwner: TComponent);
var
  Info: TCard;
begin
  inherited;
  DefinirTamanho(620, 520);
  DefinirTitulo('Nova impressora', 'Usada para calcular energia, depreciação e manutenção', ICO_IMPRESSORA);

  EdNome := NovoEdit(FCorpo, 28, 20, 360, 'Nome / apelido *');
  EdModelo := NovoEdit(FCorpo, 405, 20, 187, 'Modelo');

  EdPotencia := NovoEdit(FCorpo, 28, 94, 170, 'Potência média', True, 'W');
  EdPotencia.Casas := 0;
  EdValor := NovoEdit(FCorpo, 215, 94, 180, 'Valor pago', True, '', 'R$');
  EdValor.Casas := 2;
  EdVida := NovoEdit(FCorpo, 412, 94, 180, 'Vida útil estimada', True, 'h');
  EdVida.Casas := 0;

  EdManut := NovoEdit(FCorpo, 28, 168, 170, 'Manutenção por hora', True, '/h', 'R$');
  EdManut.Casas := 2;
  EdManut.Hint := 'Bicos, correias, PEI, lubrificação... divididos pelas horas de uso.';
  EdManut.ShowHint := True;
  CkAtivo := NovaCheck(FCorpo, 215, 200, 180, 'Impressora ativa');
  CkAtivo.Checked := True;

  EdPotencia.OnChange := Recalcular;
  EdValor.OnChange := Recalcular;
  EdVida.OnChange := Recalcular;
  EdManut.OnChange := Recalcular;

  Info := NovoCard(FCorpo, 28, 246, 564, 86);
  Info.CorFundo := COR_PRIMARIA_SUAVE;
  Info.CorBorda := clNone;
  LbCustoHora := NovoRotulo(Info, 18, 14, '', 12, COR_PRIMARIA, True);
  LbDetalhe := NovoRotulo(Info, 18, 46, '', 9, COR_TEXTO_SUAVE);
  Recalcular(nil);
end;

class function TDlgImpressora.Executar(AId: Integer): Integer;
var
  D: TDlgImpressora;
begin
  Result := 0;
  D := TDlgImpressora.Create(Application);
  try
    D.FId := AId;
    if AId > 0 then
      D.Carregar;
    if D.ShowModal = mrOk then
      Result := D.FId;
  finally
    D.Free;
  end;
end;

procedure TDlgImpressora.Carregar;
var
  Q: TFDQuery;
begin
  Q := Banco.Abrir('SELECT * FROM impressora WHERE id = :id', [FId]);
  try
    EdNome.Text := Q.FieldByName('nome').AsString;
    EdModelo.Text := Q.FieldByName('modelo').AsString;
    EdPotencia.Valor := VNum(Q.FieldByName('potencia_w').Value);
    EdValor.Valor := VNum(Q.FieldByName('valor').Value);
    EdVida.Valor := VNum(Q.FieldByName('vida_util_h').Value);
    EdManut.Valor := VNum(Q.FieldByName('manutencao_h').Value);
    CkAtivo.Checked := VInt(Q.FieldByName('ativo').Value) = 1;
  finally
    Q.Free;
  end;
  DefinirTitulo('Editar impressora', EdNome.Text, ICO_IMPRESSORA);
end;

procedure TDlgImpressora.Recalcular(Sender: TObject);
var
  Kwh, Energia, Deprec: Double;
begin
  Kwh := Banco.Config.CustoKwh;
  Energia := EdPotencia.Valor / 1000 * Kwh;
  if EdVida.Valor > 0 then
    Deprec := EdValor.Valor / EdVida.Valor
  else
    Deprec := 0;
  LbCustoHora.Caption := 'Custo da máquina: ' + FmtMoeda(Energia + Deprec + EdManut.Valor) + ' por hora';
  LbDetalhe.Caption := Format('Energia %s  ·  Depreciação %s  ·  Manutenção %s   (kWh a %s)',
    [FmtMoeda(Energia), FmtMoeda(Deprec), FmtMoeda(EdManut.Valor), FmtMoeda(Kwh)]);
end;

function TDlgImpressora.Validar: Boolean;
begin
  Result := Exigir(Trim(EdNome.Text) <> '', 'Informe o nome da impressora.', EdNome) and
    Exigir(EdPotencia.Valor > 0, 'Informe a potência média (W). Ex.: 150 para FDM de mesa.', EdPotencia);
end;

procedure TDlgImpressora.Salvar;
var
  P: TArray<Variant>;
begin
  P := ArrV([Trim(EdNome.Text), Trim(EdModelo.Text), EdPotencia.Valor, EdValor.Valor, EdVida.Valor,
    EdManut.Valor, Ord(CkAtivo.Checked)]);
  if FId = 0 then
  begin
    Banco.Exec('INSERT INTO impressora (nome, modelo, potencia_w, valor, vida_util_h, manutencao_h, ativo) ' +
      'VALUES (:a, :b, :c, :d, :e, :f, :g)', P);
    FId := Banco.UltimoId;
  end
  else
    Banco.Exec('UPDATE impressora SET nome = :a, modelo = :b, potencia_w = :c, valor = :d, ' +
      'vida_util_h = :e, manutencao_h = :f, ativo = :g WHERE id = :id', P + ArrV([FId]));
end;

{ TDlgProduto }

constructor TDlgProduto.Create(AOwner: TComponent);
begin
  inherited;
  DefinirTamanho(960, 680);
  DefinirTitulo('Novo produto', 'Peça do catálogo com preço calculado automaticamente', ICO_PACOTE);

  EdNome := NovoEdit(FCorpo, 28, 18, 340, 'Nome do produto *');
  EdDescricao := NovoEdit(FCorpo, 383, 18, 145, 'Referência / obs.');
  CkAtivo := NovaCheck(FCorpo, 28, 92, 200, 'Disponível no catálogo');
  CkAtivo.Checked := True;

  FParams := TPainelParametros.Create(Self);
  FParams.Construir(FCorpo, 28, 128);
  FParams.MostrarQuantidade := False;
  FParams.OnMudou := Recalcular;
  FParams.CarregarListas;

  FResumo := TPainelResumo.Create(Self);
  FResumo.Parent := FCorpo;
  FResumo.SetBounds(S(560), S(18), S(372), S(ALTURA_RESUMO - 30));
  FResumo.Construir;
end;

class function TDlgProduto.Executar(AId: Integer): Integer;
var
  D: TDlgProduto;
begin
  Result := 0;
  D := TDlgProduto.Create(Application);
  try
    D.FId := AId;
    if AId > 0 then
      D.Carregar
    else
      D.FParams.AplicarPadroes;
    D.Recalcular(nil);
    if D.ShowModal = mrOk then
      Result := D.FId;
  finally
    D.Free;
  end;
end;

class function TDlgProduto.ExecutarComParams(const P: TParamsCusto; AMaterialId, AImpressoraId: Integer): Integer;
var
  D: TDlgProduto;
begin
  Result := 0;
  D := TDlgProduto.Create(Application);
  try
    D.FParams.DefinirParams(P, AMaterialId, AImpressoraId);
    D.Recalcular(nil);
    if D.ShowModal = mrOk then
      Result := D.FId;
  finally
    D.Free;
  end;
end;

procedure TDlgProduto.Carregar;
var
  Prod: TProdutoInfo;
  P: TParamsCusto;
  I: TImpressoraInfo;
begin
  if not ObterProduto(FId, Prod) then
    Exit;
  EdNome.Text := Prod.Nome;
  EdDescricao.Text := Prod.Descricao;
  CkAtivo.Checked := VInt(Banco.Escalar('SELECT ativo FROM produto WHERE id = :id', [FId])) = 1;
  P := ParamsPadrao;
  P.PesoG := Prod.PesoG;
  P.TempoH := Prod.TempoH;
  P.MaoObraMin := Prod.MaoObraMin;
  P.Extras := Prod.Extras;
  if Prod.TemMargem then
    P.MargemPct := Prod.Margem;
  if Prod.MaterialId > 0 then
    P.PrecoKg := VNum(Banco.Escalar('SELECT preco_kg FROM material WHERE id = :id', [Prod.MaterialId]));
  for I in ListarImpressoras(False) do
    if I.Id = Prod.ImpressoraId then
      AplicarImpressora(P, I);
  FParams.DefinirParams(P, Prod.MaterialId, Prod.ImpressoraId);
  DefinirTitulo('Editar produto', Prod.Nome, ICO_PACOTE);
end;

procedure TDlgProduto.Recalcular(Sender: TObject);
begin
  FResumo.Exibir(CalcularCusto(FParams.Params));
end;

function TDlgProduto.Validar: Boolean;
begin
  Result := Exigir(Trim(EdNome.Text) <> '', 'Informe o nome do produto.', EdNome) and
    Exigir((FParams.Params.PesoG > 0) or (FParams.Params.TempoH > 0),
      'Informe ao menos o peso ou o tempo de impressão.', FParams.EdPeso);
end;

procedure TDlgProduto.Salvar;
var
  P: TParamsCusto;
  V: TArray<Variant>;
begin
  P := FParams.Params;
  V := ArrV([Trim(EdNome.Text), Trim(EdDescricao.Text), FParams.MaterialId, FParams.ImpressoraId,
    P.PesoG, P.TempoH, P.MaoObraMin, P.Extras, P.MargemPct, Ord(CkAtivo.Checked)]);
  if FId = 0 then
  begin
    Banco.Exec('INSERT INTO produto (nome, descricao, material_id, impressora_id, peso_g, tempo_h, ' +
      'mao_obra_min, extras, margem, ativo) VALUES (:a, :b, NULLIF(:c, 0), NULLIF(:d, 0), :e, :f, :g, ' +
      ':h, :i, :j)', V);
    FId := Banco.UltimoId;
  end
  else
    Banco.Exec('UPDATE produto SET nome = :a, descricao = :b, material_id = NULLIF(:c, 0), ' +
      'impressora_id = NULLIF(:d, 0), peso_g = :e, tempo_h = :f, mao_obra_min = :g, extras = :h, ' +
      'margem = :i, ativo = :j WHERE id = :id', V + ArrV([FId]));
end;

end.
