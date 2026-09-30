unit UPrincipal;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.ComCtrls, Vcl.ExtCtrls, Vcl.Menus,
  Vcl.StdCtrls, uCadastroEmpresa, uCadastroDeClientes, uCadastroProdutos, uCadastroConfiguracoes,
  Vcl.Buttons, UDataModule, Data.DB, Vcl.Grids, Vcl.DBGrids, System.StrUtils;

type
  TFOrcamento = class(TForm)
    PanelTitulo: TPanel;
    PanelInformacoesCliente: TPanel;
    PanelInsercaoDePeca: TPanel;
    PanelListaDePeca: TPanel;
    StatusBar1: TStatusBar;
    MainMenu1: TMainMenu;
    Menu1: TMenuItem;
    MenuCadastroEmpresa: TMenuItem;
    Inf1: TMenuItem;
    MenuCadastroConfiguracao: TMenuItem;
    CadastrodeFormulas1: TMenuItem;
    N1: TMenuItem;
    MenuCadastrodeFormulas: TMenuItem;
    MenuCadastroCliente: TMenuItem;
    Label1: TLabel;
    Relatrio1: TMenuItem;
    MenuCadastrodeproduto3D: TMenuItem;
    GroupBox2: TGroupBox;
    GroupBox1: TGroupBox;
    Label2: TLabel;
    Label3: TLabel;
    Label6: TLabel;
    EdRua: TEdit;
    ComboBoxCliente: TComboBox;
    EdContato: TEdit;
    Label4: TLabel;
    Label5: TLabel;
    ComboBoxStatus: TComboBox;
    EdDataEmissao: TEdit;
    MemoObs: TMemo;
    Label7: TLabel;
    Panel1: TPanel;
    BtNovo: TBitBtn;
    BtAlterar: TBitBtn;
    BtExcluir: TBitBtn;
    BtCancelar: TBitBtn;
    ComboBoxProduto: TComboBox;
    EdPeso: TEdit;
    EdTempo: TEdit;
    EdMargemEspecifica: TEdit;
    EdTipoFilamento: TEdit;
    EdQuantidade: TEdit;
    Label8: TLabel;
    Label9: TLabel;
    Label10: TLabel;
    Label11: TLabel;
    Label12: TLabel;
    Label13: TLabel;
    RadioGroupTipoDeProduto: TRadioGroup;
    BtNovoProduto: TBitBtn;
    BtAlterarItem: TBitBtn;
    BtExcluirItem: TBitBtn;
    BtCancelarItem: TBitBtn;
    EdDescricaoManual: TEdit;
    DBGridListaItens: TDBGrid;
    EdCodigo: TEdit;
    Label14: TLabel;
    procedure MenuCadastroEmpresaClick(Sender: TObject);
    procedure MenuCadastroClienteClick(Sender: TObject);
    procedure MenuCadastrodeproduto3DClick(Sender: TObject);
    procedure MenuCadastroConfiguracaoClick(Sender: TObject);
    procedure AlternarModoProduto;
    procedure RadioGroupTipoDeProdutoClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure BtNovoClick(Sender: TObject);
    procedure CarregarDadosCliente(AClienteId: Integer);
    procedure PesquisarCliente(const ANome: string);
    procedure ComboBoxClienteCloseUp(Sender: TObject);
    procedure ComboBoxClienteKeyUp(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure BtNovoProdutoClick(Sender: TObject);
    procedure ComboBoxProdutoCloseUp(Sender: TObject);
    procedure PesquisarProduto(const ADescricao: string);
    procedure ComboBoxProdutoChange(Sender: TObject);
    procedure CarregarDadosProduto(AProdutoId: Integer);
    procedure CalcularEInserirItem;
    procedure BtAlterarItemClick(Sender: TObject);
    procedure AtualizarItem;
    procedure LimparCamposItem;
  private
    FPedidoId: Integer;
    FModoNovo: Boolean;
    FItemPedidoId: Integer;
    FModoEditarItem: Boolean;
    { Private declarations }
  public
    { Public declarations }
  end;

var
  FOrcamento: TFOrcamento;

implementation

{$R *.dfm}

procedure TFOrcamento.AlternarModoProduto;
begin
  if RadioGroupTipoDeProduto.ItemIndex = 0 then
  begin
    // 🔹 Produto Cadastrado
    ComboBoxProduto.Visible := True;
    EdDescricaoManual.Visible := False;

    ComboBoxProduto.Enabled := True;

    EdPeso.Enabled := false;
    EdTempo.Enabled := false;
    EdMargemEspecifica.Enabled := false;
    EdTipoFilamento.Enabled := false;
    EdQuantidade.Enabled := false;

    // Bloqueia descrição manual
    EdDescricaoManual.Clear;

    // Se quiser, pode bloquear margem manual
    EdMargemEspecifica.Enabled := False;
  end
  else
  begin
    // 🔹 Item Manual
    ComboBoxProduto.Visible := False;
    EdDescricaoManual.Visible := True;

    EdPeso.Enabled := true;
    EdTempo.Enabled := true;
    EdMargemEspecifica.Enabled := true;
    EdTipoFilamento.Enabled := true;
    EdQuantidade.Enabled := true;

    EdDescricaoManual.Enabled := True;
    EdDescricaoManual.SetFocus;

    // Permitir margem manual
    EdMargemEspecifica.Enabled := True;

    ComboBoxProduto.ItemIndex := -1;
  end;
end;

procedure TFOrcamento.PesquisarCliente(const ANome: string);
var
  TextoAtual: string;
  PosCursor: Integer;
begin
  TextoAtual := ComboBoxCliente.Text;
  PosCursor := ComboBoxCliente.SelStart;

  ComboBoxCliente.Items.BeginUpdate;
  try
    ComboBoxCliente.Items.Clear;

    with DataModulePrincipal.FDQueryCliente do
    begin
      Close;
      SQL.Text :=
        'SELECT id, nome_cliente ' +
        'FROM cliente ' +
        'WHERE nome_cliente LIKE :nome ' +
        'ORDER BY id';

      ParamByName('nome').AsString := '%' + ANome + '%';
      Open;

      while not Eof do
      begin
        ComboBoxCliente.Items.AddObject(
          FieldByName('nome_cliente').AsString,
          TObject(FieldByName('id').AsInteger)
        );
        Next;
      end;
    end;
  finally
    ComboBoxCliente.Items.EndUpdate;
  end;

  // 🔹 Restaurar texto digitado
  ComboBoxCliente.Text := TextoAtual;

  // 🔹 Restaurar posição do cursor
  ComboBoxCliente.SelStart := PosCursor;

  ComboBoxCliente.DroppedDown := True;
end;



procedure TFOrcamento.BtAlterarItemClick(Sender: TObject);
var
  ProdutoId: Variant;
begin
  if DataModulePrincipal.FDQueryItemPedido.IsEmpty then
  begin
    ShowMessage('Selecione um item para alterar.');
    Exit;
  end;
  BtAlterarItem.Enabled:= false;
  FModoEditarItem := True;

  FItemPedidoId :=
    DataModulePrincipal.FDQueryItemPedido.FieldByName('id').AsInteger;

  ProdutoId :=
    DataModulePrincipal.FDQueryItemPedido.FieldByName('produto_id').Value;

  { ===================== }
  { VERIFICA TIPO DO ITEM }
  { ===================== }

  if not VarIsNull(ProdutoId) then
  begin
    // 🔹 Produto Cadastrado
    RadioGroupTipoDeProduto.ItemIndex := 0;
    AlternarModoProduto;

    ComboBoxProduto.ItemIndex :=
      ComboBoxProduto.Items.IndexOfObject(
        TObject(DataModulePrincipal.FDQueryItemPedido.FieldByName('produto_id').AsInteger)
      );
  end
  else
  begin
    // 🔹 Item Manual
    RadioGroupTipoDeProduto.ItemIndex := 1;
    AlternarModoProduto;

    EdDescricaoManual.Text :=
      DataModulePrincipal.FDQueryItemPedido.FieldByName('descricao').AsString;
  end;

  { ===================== }
  { PREENCHE CAMPOS }
  { ===================== }

  EdQuantidade.Text :=
    DataModulePrincipal.FDQueryItemPedido.FieldByName('quantidade').AsString;

  EdPeso.Text :=
    DataModulePrincipal.FDQueryItemPedido.FieldByName('peso_gramas').AsString;

  EdTempo.Text :=
    DataModulePrincipal.FDQueryItemPedido.FieldByName('tempo_horas').AsString;

  EdMargemEspecifica.Text :=
    DataModulePrincipal.FDQueryItemPedido.FieldByName('margem_especifica').AsString;

  EdTipoFilamento.Text :=
    DataModulePrincipal.FDQueryItemPedido.FieldByName('tipo_filamento').AsString;

  BtNovoProduto.Caption := 'F1 - Atualizar';
end;

procedure TFOrcamento.BtNovoClick(Sender: TObject);
begin
  if not FModoNovo then
  begin
    // 🔹 Preparar novo pedido
    FModoNovo := True;

    ComboBoxCliente.Enabled := True;
    ComboBoxStatus.ItemIndex := 0; // ABERTO
    EdDataEmissao.Text := DateToStr(Date);
    EdCodigo.Clear;
    MemoObs.Clear;
    EdRua.Clear;
    EdContato.Clear;

    BtNovo.Caption := 'Gravar';

    {   STATUS BOTÕES  }
    BtAlterar.Enabled := false;
    BtExcluir.Enabled := false;
    BtCancelar.Enabled := True;
    Exit;
  end;

  if ComboBoxCliente.ItemIndex = -1 then
  begin
    ShowMessage('Selecione um cliente.');
    Exit;
  end;

  // 🔹 Gravar Pedido
  with DataModulePrincipal do
  begin
    FDQueryPedido.Close;
    FDQueryPedido.SQL.Text :=
      'INSERT INTO pedido (cliente_id, data, status, observacao) ' +
      'VALUES (:cliente, :data, :status, :obs)';

    FDQueryPedido.ParamByName('cliente').AsInteger :=
      Integer(ComboBoxCliente.Items.Objects[ComboBoxCliente.ItemIndex]);

    FDQueryPedido.ParamByName('data').AsDate := Date;

    FDQueryPedido.ParamByName('status').AsString :=
      ComboBoxStatus.Text;

    FDQueryPedido.ParamByName('obs').AsString :=
      MemoObs.Text;

    FDQueryPedido.ExecSQL;

    // 🔹 Recupera ID gerado
    FPedidoId :=
      StrToInt(FDConnectionPrincipal.ExecSQLScalar(
        'SELECT last_insert_rowid()'
      ));

    EdCodigo.Text := IntToStr(FPedidoId);
  end;

  FModoNovo := False;
  BtNovo.Caption := 'Novo';

  {   STATUS BOTÕES  }
  BtAlterar.Enabled := false;
  BtExcluir.Enabled := True;
  BtCancelar.Enabled := False;

  ComboBoxCliente.Enabled:= false;
  EdRua.Enabled := false;
  EdContato.Enabled := false;
  MemoObs.Enabled := false;
  ComboBoxStatus.Enabled := false;

  BtNovoProduto.Enabled := true;

  ShowMessage('Pedido criado com sucesso!');
end;

procedure TFOrcamento.BtNovoProdutoClick(Sender: TObject);
begin
if BtNovoProduto.Caption = 'F1 - Gravar' then
  begin
    if FModoEditarItem then
      AtualizarItem
    else
      CalcularEInserirItem;

    BtNovoProduto.Caption := 'F1 - Novo Item';
    FModoEditarItem := False;
    BtAlterarItem.Enabled := True;
    RadioGroupTipoDeProduto.Enabled := False;
    DBGridListaItens.Enabled := True;
  end
  else
  begin
    // Preparar novo item
    BtNovoProduto.Caption := 'F1 - Gravar';
    RadioGroupTipoDeProduto.Enabled := True;
    LimparCamposItem;
  end;
end;

procedure TFOrcamento.LimparCamposItem;
begin
  EdPeso.Clear;
  EdTempo.Clear;
  EdMargemEspecifica.Clear;
  EdTipoFilamento.Clear;
  EdQuantidade.Text := '1';
  EdDescricaoManual.Clear;
  ComboBoxProduto.ItemIndex := -1;
  RadioGroupTipoDeProduto.ItemIndex := 0;
  AlternarModoProduto;
end;

procedure TFOrcamento.AtualizarItem;
var
  Peso, Tempo, Quantidade, MargemItem, MargemGeral: Double;
  CustoGrama, MargemErro,
  CustoAcabamento, CustoEmbalagem, CustoFixo,
  CustoHoraMaquina: Double;
  CustoMaterial, CustoMaterialComErro,
  CustoEnergia, CustoBase,
  LucroAplicado, PrecoUnitario: Double;
begin
  // Recalcula exatamente igual ao INSERT
  Peso := StrToFloatDef(EdPeso.Text, 0);
  Tempo := StrToFloatDef(EdTempo.Text, 0);
  Quantidade := StrToFloatDef(EdQuantidade.Text, 1);
  MargemItem := StrToFloatDef(EdMargemEspecifica.Text, 0);

  with DataModulePrincipal.FDQueryConfiguracao do
  begin
    Close;
    SQL.Text := 'SELECT * FROM configuracao LIMIT 1';
    Open;

    CustoGrama := FieldByName('custo_grama_filamento').AsFloat;
    MargemErro := FieldByName('margem_erro').AsFloat;
    CustoAcabamento := FieldByName('custo_acabamento').AsFloat;
    CustoEmbalagem := FieldByName('custo_embalagem').AsFloat;
    CustoFixo := FieldByName('custo_fixo').AsFloat;
    CustoHoraMaquina := FieldByName('custo_hora_maquina').AsFloat;
    MargemGeral := FieldByName('porcentagem_lucro').AsFloat;
  end;

  CustoMaterial := Peso * CustoGrama;
  CustoMaterialComErro := CustoMaterial * (1 + (MargemErro / 100));
  CustoEnergia := Tempo * CustoHoraMaquina;

  CustoBase :=
    CustoMaterialComErro +
    CustoEnergia +
    CustoAcabamento +
    CustoEmbalagem +
    CustoFixo;

  if MargemItem > 0 then
    LucroAplicado := CustoBase * (MargemItem / 100)
  else
    LucroAplicado := CustoBase * (MargemGeral / 100);

  PrecoUnitario := CustoBase + LucroAplicado;

  with DataModulePrincipal.FDQueryItemPedido do
  begin
    Close;
    SQL.Text :=
      'UPDATE itempedido SET ' +
      'produto_id = :produto, ' +
      'descricao = :desc, ' +
      'peso_gramas = :peso, ' +
      'tempo_horas = :tempo, ' +
      'custo_material = :mat, ' +
      'custo_energia = :energia, ' +
      'custo_acabamento = :acab, ' +
      'custo_total = :custo, ' +
      'preco_venda = :preco, ' +
      'quantidade = :qtd ' +
      'WHERE id = :id';

    if RadioGroupTipoDeProduto.ItemIndex = 0 then
    begin
      ParamByName('produto').AsInteger :=
        Integer(ComboBoxProduto.Items.Objects[ComboBoxProduto.ItemIndex]);
      ParamByName('desc').AsString := ComboBoxProduto.Text;
    end
    else
    begin
      ParamByName('produto').Clear;
      ParamByName('desc').AsString := EdDescricaoManual.Text;
    end;

    ParamByName('peso').AsFloat := Peso;
    ParamByName('tempo').AsFloat := Tempo;
    ParamByName('mat').AsFloat := CustoMaterialComErro;
    ParamByName('energia').AsFloat := CustoEnergia;
    ParamByName('acab').AsFloat := CustoAcabamento;
    ParamByName('custo').AsFloat := CustoBase;
    ParamByName('preco').AsFloat := PrecoUnitario;
    ParamByName('qtd').AsFloat := Quantidade;
    ParamByName('id').AsInteger := FItemPedidoId;

    ExecSQL;
  end;

  DataModulePrincipal.FDQueryItemPedido.Refresh;

  ShowMessage('Item atualizado com sucesso!');
end;



procedure TFOrcamento.CalcularEInserirItem;
var
  Peso, Tempo, Quantidade, MargemItem, MargemGeral: Double;
  CustoGrama, MargemErro,
  CustoAcabamento, CustoEmbalagem, CustoFixo,
  CustoHoraMaquina: Double;

  CustoMaterial,
  CustoMaterialComErro,
  CustoEnergia,
  CustoMaquina,
  CustoBase,
  LucroAplicado,
  PrecoUnitario,
  TotalItem: Double;

begin
  with DataModulePrincipal.FDQueryConfiguracao do
  begin
    Close;
    SQL.Text := 'SELECT * FROM configuracao LIMIT 1';
    Open;
  end;

  if DataModulePrincipal.FDQueryConfiguracao.IsEmpty then
  begin
    ShowMessage('Configure o sistema antes de inserir itens.');
    Exit;
  end;

  { ==== Dados do formulário ==== }

  Peso := StrToFloatDef(EdPeso.Text, 0);
  Tempo := StrToFloatDef(EdTempo.Text, 0);
  Quantidade := StrToFloatDef(EdQuantidade.Text, 1);
  MargemItem := StrToFloatDef(EdMargemEspecifica.Text, 0);

  { ==== Dados da Configuração ==== }

  with DataModulePrincipal.FDQueryConfiguracao do
  begin
    CustoGrama := FieldByName('custo_grama_filamento').AsFloat;
    MargemErro := FieldByName('margem_erro').AsFloat;
    CustoAcabamento := FieldByName('custo_acabamento').AsFloat;
    CustoEmbalagem := FieldByName('custo_embalagem').AsFloat;
    CustoFixo := FieldByName('custo_fixo').AsFloat;
    CustoHoraMaquina := FieldByName('custo_hora_maquina').AsFloat;
    MargemGeral := FieldByName('porcentagem_lucro').AsFloat;
  end;

  { ==== CÁLCULOS ==== }

  CustoMaterial := Peso * CustoGrama;

  CustoMaterialComErro :=
    CustoMaterial * (1 + (MargemErro / 100));

  CustoEnergia :=
    Tempo * CustoHoraMaquina;

  CustoMaquina :=
    Tempo * CustoHoraMaquina;

  CustoBase :=
    CustoMaterialComErro +
    CustoEnergia +
    CustoMaquina +
    CustoAcabamento +
    CustoEmbalagem +
    CustoFixo;

  if MargemItem > 0 then
    LucroAplicado := CustoBase * (MargemItem / 100)
  else
    LucroAplicado := CustoBase * (MargemGeral / 100);

  PrecoUnitario := CustoBase + LucroAplicado;

  TotalItem := PrecoUnitario * Quantidade;

  { ==== INSERT NO BANCO ==== }

  with DataModulePrincipal.FDQueryItemPedido do
  begin
    Close;
    SQL.Text :=
      'INSERT INTO itempedido ' +
      '(pedido_id, produto_id, descricao, peso_gramas, tempo_horas, ' +
      'custo_material, custo_energia, custo_acabamento, ' +
      'custo_total, preco_venda, quantidade) ' +
      'VALUES (:pedido, :produto, :desc, :peso, :tempo, :mat, :energia, :acab, :custo, :preco, :qtd)';

    ParamByName('pedido').AsInteger := FPedidoId;

    if RadioGroupTipoDeProduto.ItemIndex = 0 then
    begin
      ParamByName('produto').AsInteger :=
        Integer(ComboBoxProduto.Items.Objects[ComboBoxProduto.ItemIndex]);
    end
    else
    begin
      ParamByName('produto').DataType := ftInteger;
      ParamByName('produto').Clear;
    end;

    ParamByName('desc').AsString :=
    IfThen(RadioGroupTipoDeProduto.ItemIndex = 0,
           ComboBoxProduto.Text,
           EdDescricaoManual.Text);

    ParamByName('peso').AsFloat := Peso;
    ParamByName('tempo').AsFloat := Tempo;
    ParamByName('mat').AsFloat := CustoMaterialComErro;
    ParamByName('energia').AsFloat := CustoEnergia;
    ParamByName('acab').AsFloat := CustoAcabamento;
    ParamByName('custo').AsFloat := CustoBase;
    ParamByName('preco').AsFloat := PrecoUnitario;
    ParamByName('qtd').AsFloat := Quantidade;

    ExecSQL;
  end;


  { ==== ATUALIZA GRID ==== }

  DataModulePrincipal.FDQueryItemPedido.Close;
  DataModulePrincipal.FDQueryItemPedido.SQL.Text :=
    'SELECT * FROM itempedido WHERE pedido_id = :id';

  DataModulePrincipal.FDQueryItemPedido.ParamByName('id').AsInteger := FPedidoId;
  DataModulePrincipal.FDQueryItemPedido.Open;

  ShowMessage('Item inserido com sucesso!');
end;


procedure TFOrcamento.ComboBoxClienteCloseUp(Sender: TObject);
var
  ClienteId: Integer;
begin
  if ComboBoxCliente.ItemIndex = -1 then Exit;

  ClienteId :=
    Integer(ComboBoxCliente.Items.Objects[ComboBoxCliente.ItemIndex]);

  CarregarDadosCliente(ClienteId);

  EdRua.Enabled := true;
  EdContato.Enabled := true;
  MemoObs.Enabled := true;
  ComboBoxStatus.Enabled := true;
end;

procedure TFOrcamento.ComboBoxClienteKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Key in [VK_BACK, VK_DELETE] then
    PesquisarCliente(ComboBoxCliente.Text)
  else if (Key >= 32) and (Key <= 126) then
    PesquisarCliente(ComboBoxCliente.Text);
end;

procedure TFOrcamento.ComboBoxProdutoChange(Sender: TObject);
var
  TextoAtual: string;
  PosCursor: Integer;
begin
  if not ComboBoxProduto.DroppedDown then Exit;

  TextoAtual := ComboBoxProduto.Text;
  PosCursor := ComboBoxProduto.SelStart;

  PesquisarProduto(TextoAtual);

  ComboBoxProduto.Text := TextoAtual;
  ComboBoxProduto.SelStart := PosCursor;
end;

procedure TFOrcamento.ComboBoxProdutoCloseUp(Sender: TObject);
var
  ProdutoId: Integer;
begin
  if ComboBoxProduto.ItemIndex = -1 then Exit;

  ProdutoId :=
    Integer(ComboBoxProduto.Items.Objects[ComboBoxProduto.ItemIndex]);

    CarregarDadosProduto(ProdutoId);
    EdPeso.Enabled := true;
    EdTempo.Enabled := true;
    EdMargemEspecifica.Enabled := false;
    EdTipoFilamento.Enabled := true;
    EdQuantidade.Enabled := true;
end;

procedure TFOrcamento.CarregarDadosProduto(AProdutoId: Integer);
begin
  with DataModulePrincipal.FDQueryProduto do
  begin
    Close;
    SQL.Text :=
      'SELECT peso_gramas, tempo_horas, margem_lucro, tipo_filamento ' +
      'FROM produto ' +
      'WHERE id = :id';

    ParamByName('id').AsInteger := AProdutoId;
    Open;

    if not IsEmpty then
    begin
      EdPeso.Text := FieldByName('peso_gramas').AsString;
      EdTempo.Text := FieldByName('tempo_horas').AsString;
      EdMargemEspecifica.Text := FieldByName('margem_lucro').AsString;
      EdTipoFilamento.Text := FieldByName('tipo_filamento').AsString;
    end;
  end;
end;


procedure TFOrcamento.PesquisarProduto(const ADescricao: string);
begin
  ComboBoxProduto.Items.Clear;

  with DataModulePrincipal.FDQueryProduto do
  begin
    Close;
    SQL.Text :=
      'SELECT id, descricao ' +
      'FROM produto ' +
      'WHERE ativo = 1 AND descricao LIKE :desc ' +
      'ORDER BY id';

    ParamByName('desc').AsString := '%' + ADescricao + '%';
    Open;

    while not Eof do
    begin
      ComboBoxProduto.Items.AddObject(
        FieldByName('descricao').AsString,
        TObject(FieldByName('id').AsInteger)
      );
      Next;
    end;
  end;
end;


procedure TFOrcamento.CarregarDadosCliente(AClienteId: Integer);
begin
  with DataModulePrincipal.FDQueryPesquisaCliente do
  begin
    Close;
    SQL.Text :=
      'SELECT c.telefone, e.rua ' +
      'FROM cliente c ' +
      'JOIN endereco e ON c.endereco_id = e.id ' +
      'WHERE c.id = :id';

    ParamByName('id').AsInteger := AClienteId;
    Open;

    if not IsEmpty then
    begin
      EdContato.Text := FieldByName('telefone').AsString;
      EdRua.Text := FieldByName('rua').AsString;
    end;
  end;
end;

procedure TFOrcamento.FormShow(Sender: TObject);
begin
  FPedidoId := 0;
  FModoNovo := False;

  ComboBoxCliente.Enabled := False;

  BtNovo.Caption := 'Novo';
end;

procedure TFOrcamento.MenuCadastroClienteClick(Sender: TObject);
var
  Frm: TuCadastroCliente;
begin
  Frm := TuCadastroCliente.Create(nil);
  try
    Frm.ShowModal;
  finally
    Frm.Free;
  end;
end;

procedure TFOrcamento.MenuCadastroConfiguracaoClick(Sender: TObject);
var
  Frm: TuCadastroDeConfiguracao;
begin
  Frm := TuCadastroDeConfiguracao.Create(nil);
  try
    Frm.ShowModal;
  finally
    Frm.Free;
  end;
end;

procedure TFOrcamento.MenuCadastrodeproduto3DClick(Sender: TObject);
var
  Frm: TuCadastroProduto;
begin
  Frm := TuCadastroProduto.Create(nil);
  try
    Frm.ShowModal;
  finally
    Frm.Free;
  end;
end;

procedure TFOrcamento.MenuCadastroEmpresaClick(Sender: TObject);
var
  Frm: TFCadastroEmpresa;
begin
  Frm := TFCadastroEmpresa.Create(nil);
  try
    Frm.ShowModal;
  finally
    Frm.Free;
  end;
end;

procedure TFOrcamento.RadioGroupTipoDeProdutoClick(Sender: TObject);
begin
  AlternarModoProduto;
end;


end.
