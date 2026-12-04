unit uPagDocumentos;

{ Listas de orçamentos e pedidos com filtro por status e ações rápidas
  (PDF, WhatsApp, duplicar, converter em pedido). }

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls, uTema, uComponentes, uPaginaBase;

type
  TPagDocumentos = class(TPaginaLista)
  private
    FCbStatus: TComboModerno;
    procedure StatusChange(Sender: TObject);
    procedure BtPdfClick(Sender: TObject);
    procedure BtWhatsClick(Sender: TObject);
    procedure BtDuplicarClick(Sender: TObject);
    procedure BtPixClick(Sender: TObject);
  protected
    FTipo: string;
    procedure Montar; override;
    procedure ConfigurarColunas; override;
    procedure CarregarDados(const ABusca: string); override;
    procedure Novo; override;
    procedure Editar(AId: Integer); override;
    procedure Excluir(AId: Integer); override;
    function DescricaoQuantidade(N: Integer): string; override;
  end;

  TPagOrcamentos = class(TPagDocumentos)
  private
    procedure BtConverterClick(Sender: TObject);
  protected
    procedure Montar; override;
    function TextoNovo: string; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Atualizar; override;
  end;

  TPagPedidos = class(TPagDocumentos)
  protected
    procedure Montar; override;
    function TextoNovo: string; override;
  public
    constructor Create(AOwner: TComponent); override;
  end;

implementation

uses
  FireDAC.Comp.Client, uUtil, uBanco, uServicos, uDlgDocumento, uDlgPix, uDocumentoHTML;

{ TPagDocumentos }

procedure TPagDocumentos.Montar;
var
  S: string;
begin
  inherited;
  FBusca.TextHint := 'Cliente ou número...';
  FBusca.Caixa.Width := uTema.S(250);
  FCbStatus := NovoCombo(FBarra, 280, 14, 180, '');
  FCbStatus.Top := uTema.S(18);
  FCbStatus.Items.Add('Todos os status');
  if FTipo = TIPO_PEDIDO then
  begin
    FCbStatus.Items.Add('Em andamento');
    for S in STATUS_PEDIDO do
      FCbStatus.Items.Add(S);
  end
  else
  begin
    FCbStatus.Items.Add('Em aberto');
    for S in STATUS_ORCAMENTO do
      FCbStatus.Items.Add(S);
  end;
  FCbStatus.ItemIndex := 0;
  FCbStatus.OnChange := StatusChange;

  // Ações compactas (somente ícone) para caber em telas menores
  FBtEditar.Caption := '';
  FBtEditar.AjustarLargura;
  FBtEditar.Hint := 'Abrir / editar';
  FBtEditar.ShowHint := True;
  FBtExcluir.Caption := '';
  FBtExcluir.AjustarLargura;
  FBtExcluir.Hint := 'Excluir';
  FBtExcluir.ShowHint := True;
  with AddAcaoBarra('', ICO_COPIAR, ebSecundario, BtDuplicarClick) do
  begin
    Hint := 'Duplicar';
    ShowHint := True;
  end;
  AddAcaoBarra('Pix', ICO_QRCODE, ebSecundario, BtPixClick);
  AddAcaoBarra('WhatsApp', ICO_CHAT, ebSecundario, BtWhatsClick);
  AddAcaoBarra('PDF', ICO_IMPRESSORA, ebSecundario, BtPdfClick);
end;

procedure TPagDocumentos.ConfigurarColunas;
begin
  FGrade.AddColuna('Número', 'codigo', tcForte, 10);
  FGrade.AddColuna('Emissão', 'data_emissao', tcData, 10);
  FGrade.AddColuna('Cliente', 'cliente', tcTexto, 24);
  if FTipo = TIPO_PEDIDO then
  begin
    FGrade.AddColuna('Entrega', 'prazo', tcData, 10);
    FGrade.AddColuna('Status', 'status', tcStatus, 15);
    FGrade.AddColuna('Pagamento', 'pagamento', tcStatus, 11);
  end
  else
  begin
    FGrade.AddColuna('Validade', 'prazo', tcData, 10);
    FGrade.AddColuna('Status', 'status', tcStatus, 13);
    FGrade.AddColuna('Itens', 'itens', tcInteiro, 7, taCenter);
  end;
  FGrade.AddColuna('Total', 'total', tcMoedaForte, 12, taRightJustify);
end;

procedure TPagDocumentos.CarregarDados(const ABusca: string);
var
  Q: TFDQuery;
  SQL, Filtro, Prazo, Pag: string;
  Num: Integer;
  Total, Pago: Double;
begin
  Filtro := '';
  if FCbStatus.ItemIndex = 1 then
  begin
    if FTipo = TIPO_PEDIDO then
      Filtro := ' AND d.status NOT IN (''Entregue'', ''Cancelado'')'
    else
      Filtro := ' AND d.status IN (''Rascunho'', ''Enviado'', ''Aprovado'')';
  end
  else if FCbStatus.ItemIndex > 1 then
    Filtro := ' AND d.status = ' + QuotedStr(FCbStatus.Text);

  if FTipo = TIPO_PEDIDO then
    Prazo := 'd.data_entrega'
  else
    Prazo := 'd.data_validade';

  Num := StrToIntDef(SomenteDigitos(ABusca), -1);
  SQL := 'SELECT d.id, d.numero, d.data_emissao, ' + Prazo + ' AS prazo, d.status, d.total, d.valor_pago, ' +
    'c.nome AS cliente, (SELECT COUNT(*) FROM documento_item i WHERE i.documento_id = d.id) AS itens ' +
    'FROM documento d JOIN cliente c ON c.id = d.cliente_id ' +
    'WHERE d.tipo = :t AND (c.nome LIKE :b OR d.numero = :n)' + Filtro +
    ' ORDER BY d.numero DESC';
  Q := Banco.Abrir(SQL, [FTipo, '%' + ABusca + '%', Num]);
  try
    FGrade.Limpar;
    while not Q.Eof do
    begin
      Total := VNum(Q.FieldByName('total').Value);
      Pago := VNum(Q.FieldByName('valor_pago').Value);
      if Pago >= Total - 0.005 then
        Pag := 'Pago'
      else if Pago > 0 then
        Pag := 'Parcial'
      else
        Pag := 'Pendente';
      if FTipo = TIPO_PEDIDO then
        FGrade.AddLinha(Q.FieldByName('id').AsInteger, [NumeroDoc(FTipo, VInt(Q.FieldByName('numero').Value)),
          Q.FieldByName('data_emissao').Value, Q.FieldByName('cliente').AsString,
          Q.FieldByName('prazo').Value, Q.FieldByName('status').AsString, Pag, Total])
      else
        FGrade.AddLinha(Q.FieldByName('id').AsInteger, [NumeroDoc(FTipo, VInt(Q.FieldByName('numero').Value)),
          Q.FieldByName('data_emissao').Value, Q.FieldByName('cliente').AsString,
          Q.FieldByName('prazo').Value, Q.FieldByName('status').AsString,
          VInt(Q.FieldByName('itens').Value), Total]);
      Q.Next;
    end;
    FGrade.Finalizar;
  finally
    Q.Free;
  end;
end;

function TPagDocumentos.DescricaoQuantidade(N: Integer): string;
var
  I: Integer;
  Soma: Double;
begin
  Soma := 0;
  for I := 0 to FGrade.Quantidade - 1 do
    Soma := Soma + VNum(FGrade.Valor(I, 6));
  Result := Format('%d documento(s)  ·  total listado %s', [N, FmtMoeda(Soma)]);
end;

procedure TPagDocumentos.StatusChange(Sender: TObject);
begin
  Atualizar;
end;

procedure TPagDocumentos.Novo;
begin
  if TDlgDocumento.Executar(0, FTipo) then
    Atualizar;
end;

procedure TPagDocumentos.Editar(AId: Integer);
begin
  if TDlgDocumento.Executar(AId, FTipo) then
    Atualizar;
end;

procedure TPagDocumentos.Excluir(AId: Integer);
begin
  if Confirmar('Excluir definitivamente o documento selecionado?' + sLineBreak +
    'Esta ação não pode ser desfeita.') then
  begin
    ExcluirDocumento(AId);
    Atualizar;
  end;
end;

procedure TPagDocumentos.BtPdfClick(Sender: TObject);
begin
  if FGrade.IdSelecionado > 0 then
    AbrirDocumento(FGrade.IdSelecionado)
  else
    MsgInfo('Selecione um documento.');
end;

procedure TPagDocumentos.BtWhatsClick(Sender: TObject);
begin
  if FGrade.IdSelecionado > 0 then
    EnviarWhatsApp(FGrade.IdSelecionado)
  else
    MsgInfo('Selecione um documento.');
end;

procedure TPagDocumentos.BtPixClick(Sender: TObject);
begin
  if FGrade.IdSelecionado > 0 then
  begin
    // Com baixa automática o pagamento pode ter chegado com a janela aberta
    if TDlgPix.Executar(CarregarDocumento(FGrade.IdSelecionado)) then
      Atualizar;
  end
  else
    MsgInfo('Selecione um documento.');
end;

procedure TPagDocumentos.BtDuplicarClick(Sender: TObject);
var
  Id: Integer;
begin
  if FGrade.IdSelecionado = 0 then
  begin
    MsgInfo('Selecione um documento.');
    Exit;
  end;
  Id := DuplicarDocumento(FGrade.IdSelecionado);
  Atualizar;
  FGrade.SelecionarId(Id);
  TDlgDocumento.Executar(Id, FTipo);
  Atualizar;
end;

{ TPagOrcamentos }

constructor TPagOrcamentos.Create(AOwner: TComponent);
begin
  FTipo := TIPO_ORCAMENTO;
  inherited;
end;

procedure TPagOrcamentos.Montar;
begin
  inherited;
  DefinirTitulo('Orçamentos', 'Propostas enviadas aos clientes — aprove e converta em pedido com um clique');
  AddAcaoBarra('Converter em pedido', ICO_SETA, ebSuave, BtConverterClick);
end;

function TPagOrcamentos.TextoNovo: string;
begin
  Result := 'Novo orçamento';
end;

procedure TPagOrcamentos.Atualizar;
begin
  // Orçamentos vencidos passam a "Expirado" automaticamente
  Banco.Exec('UPDATE documento SET status = ''Expirado'' WHERE tipo = ''O'' ' +
    'AND status IN (''Rascunho'', ''Enviado'') AND data_validade IS NOT NULL AND data_validade <> '''' ' +
    'AND data_validade < date(''now'', ''localtime'')');
  inherited;
end;

procedure TPagOrcamentos.BtConverterClick(Sender: TObject);
var
  Id, NovoId: Integer;
  St: string;
begin
  Id := FGrade.IdSelecionado;
  if Id = 0 then
  begin
    MsgInfo('Selecione um orçamento.');
    Exit;
  end;
  St := VStr(Banco.Escalar('SELECT status FROM documento WHERE id = :id', [Id]));
  if St = STATUS_ORCAMENTO[5] then
  begin
    MsgInfo('Este orçamento já foi convertido em pedido.');
    Exit;
  end;
  if not Confirmar('Gerar um pedido a partir do orçamento selecionado?') then
    Exit;
  NovoId := ConverterEmPedido(Id);
  Atualizar;
  TDlgDocumento.Executar(NovoId, TIPO_PEDIDO);
end;

{ TPagPedidos }

constructor TPagPedidos.Create(AOwner: TComponent);
begin
  FTipo := TIPO_PEDIDO;
  inherited;
end;

procedure TPagPedidos.Montar;
begin
  inherited;
  DefinirTitulo('Pedidos', 'Acompanhe produção, entregas e recebimentos');
end;

function TPagPedidos.TextoNovo: string;
begin
  Result := 'Novo pedido';
end;

end.
