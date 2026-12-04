unit uDlgDocumento;

{ Editor de orçamento / pedido: cliente, datas, status, itens calculados,
  descontos, frete, embalagem, recebimentos, PDF, WhatsApp e conversão. }

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Math, System.DateUtils,
  Vcl.Controls, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.ComCtrls, Vcl.Forms, Vcl.Graphics,
  FireDAC.Comp.Client, uTema, uComponentes, uDlgBase, uCalculo, uServicos, uRecebimento;

type
  TDlgDocumento = class(TDlgBase)
  private
    FDoc: TDocumento;
    FRec: TRecebimento;
    FCarregando: Boolean;
    FModificado: Boolean;
    FAbrirId: Integer;
    CbCliente: TComboModerno;
    BtNovoCliente: TBotao;
    DtEmissao: TDateTimePicker;
    DtPrazo: TDateTimePicker;
    LbPrazo: TLabel;
    CbStatus: TComboModerno;
    CbPagamento: TComboModerno;
    FGrade: TGrade;
    MmObs: TMemo;
    EdDesconto, EdFrete, EdEmbalagem, EdRecebido: TEditModerno;
    LbSubtotal, LbTotal, LbLucro, LbSaldo, LbRecebido: TLabel;
    BtPdf, BtWhats, BtConverter, BtPix: TBotao;
    procedure MontarTela;
    procedure CarregarClientes;
    procedure CarregarTela;
    procedure LerTela;
    procedure AtualizarItens;
    procedure AtualizarTotais;
    procedure Mudou(Sender: TObject);
    function GarantirSalvo: Boolean;
    procedure BtNovoClienteClick(Sender: TObject);
    procedure BtAddItemClick(Sender: TObject);
    procedure BtEditarItemClick(Sender: TObject);
    procedure BtRemoverItemClick(Sender: TObject);
    procedure BtDuplicarItemClick(Sender: TObject);
    procedure BtPdfClick(Sender: TObject);
    procedure BtWhatsClick(Sender: TObject);
    procedure BtPixClick(Sender: TObject);
    procedure BtConverterClick(Sender: TObject);
    procedure GradeDblClick(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
  protected
    function Validar: Boolean; override;
    procedure Salvar; override;
  public
    constructor Create(AOwner: TComponent); override;
    class function Executar(AId: Integer; const ATipo: string = TIPO_ORCAMENTO;
      AItemInicial: PItemDoc = nil): Boolean;
  end;

implementation

uses
  uUtil, uBanco, uDlgItem, uDlgCadastros, uDlgPix, uDocumentoHTML;

constructor TDlgDocumento.Create(AOwner: TComponent);
begin
  inherited;
  DefinirTamanho(1100, 704);
  OnCloseQuery := FormCloseQuery;
end;

procedure TDlgDocumento.MontarTela;
var
  F: string;
  CardItens, CardTot: TCard;
  BarraItens: TPanel;
  Lb: TLabel;
  B: TBotao;
  PBot: TPanel;
  Bots: TArray<TBotao>;
  X, XObs: Integer;
begin
  // Linha 1: dados gerais
  CbCliente := NovoCombo(FCorpo, 28, 14, 330, 'Cliente *');
  CbCliente.OnChange := Mudou;
  BtNovoCliente := NovoBotao(FCorpo, '', ICO_ADICIONAR, ebSuave, BtNovoClienteClick);
  BtNovoCliente.SetBounds(S(364), S(38), S(38), S(36));
  BtNovoCliente.Hint := 'Cadastrar novo cliente';
  BtNovoCliente.ShowHint := True;

  DtEmissao := NovaData(FCorpo, 420, 14, 150, 'Emissão');
  DtEmissao.OnChange := Mudou;
  DtPrazo := NovaData(FCorpo, 586, 14, 150, '');
  DtPrazo.OnChange := Mudou;
  LbPrazo := NovoRotulo(FCorpo, 586, 14, '', 9, COR_TEXTO_SUAVE, True);

  CbStatus := NovoCombo(FCorpo, 752, 14, 160, 'Status');
  if FDoc.Tipo = TIPO_PEDIDO then
    for F in STATUS_PEDIDO do CbStatus.Items.Add(F)
  else
    for F in STATUS_ORCAMENTO do CbStatus.Items.Add(F);
  CbStatus.OnChange := Mudou;

  CbPagamento := NovoCombo(FCorpo, 928, 14, 144, 'Pagamento');
  for F in FORMAS_PAGAMENTO do
    CbPagamento.Items.Add(F);
  CbPagamento.OnChange := Mudou;

  // Itens
  CardItens := NovoCard(FCorpo, 28, 90, 1044, 262);
  CardItens.Padding.SetBounds(S(1), S(1), S(1), S(8));
  BarraItens := TPanel.Create(CardItens);
  BarraItens.Parent := CardItens;
  BarraItens.Align := alTop;
  BarraItens.Height := S(54);
  BarraItens.BevelOuter := bvNone;
  BarraItens.ParentBackground := False;
  BarraItens.Color := clWhite;
  BarraItens.Caption := '';
  NovoRotulo(BarraItens, 18, 16, 'Itens', 12, COR_TEXTO, True);

  PBot := NovoPainel(BarraItens, alRight, clWhite, 10);
  X := 0;
  Bots := [NovoBotao(PBot, 'Adicionar item', ICO_ADICIONAR, ebPrimario, BtAddItemClick),
    NovoBotao(PBot, 'Editar', ICO_EDITAR, ebSecundario, BtEditarItemClick),
    NovoBotao(PBot, 'Duplicar', ICO_COPIAR, ebSecundario, BtDuplicarItemClick),
    NovoBotao(PBot, 'Remover', ICO_EXCLUIR, ebPerigo, BtRemoverItemClick)];
  for B in Bots do
  begin
    B.SetBounds(X, S(9), B.Width, S(36));
    Inc(X, B.Width + S(8));
  end;
  PBot.Width := X + S(10);

  FGrade := TGrade.Create(CardItens);
  FGrade.Parent := CardItens;
  FGrade.Align := alClient;
  FGrade.DefaultRowHeight := S(40);
  FGrade.TextoVazio := 'Nenhum item. Clique em "Adicionar item".';
  FGrade.AddColuna('Descrição', '', tcForte, 30);
  FGrade.AddColuna('Material', '', tcSuave, 15);
  FGrade.AddColuna('Qtd', '', tcTexto, 6, taCenter);
  FGrade.AddColuna('Peso / Tempo', '', tcSuave, 13);
  FGrade.AddColuna('Custo un.', '', tcMoeda, 10, taRightJustify);
  FGrade.AddColuna('Preço un.', '', tcMoeda, 11, taRightJustify);
  FGrade.AddColuna('Total', '', tcMoedaForte, 11, taRightJustify);
  FGrade.OnDblClick := GradeDblClick;

  // Observações (+ recebimento em pedidos)
  if FDoc.Tipo = TIPO_PEDIDO then
    XObs := 430
  else
    XObs := 600;
  MmObs := NovoMemo(FCorpo, 28, 366, XObs, 112, 'Observações para o cliente');
  MmObs.OnChange := Mudou;

  if FDoc.Tipo = TIPO_PEDIDO then
  begin
    EdRecebido := NovoEdit(FCorpo, 474, 366, 154, 'Valor recebido', True, '', 'R$');
    EdRecebido.Casas := 2;
    EdRecebido.OnChange := Mudou;
    LbRecebido := NovoRotulo(FCorpo, 474, 438, 'Saldo a receber', 9, COR_TEXTO_SUAVE);
    LbSaldo := NovoRotulo(FCorpo, 474, 456, '', 12, COR_ALERTA, True);
  end;

  // Totais
  CardTot := NovoCard(FCorpo, 648, 366, 424, 134);
  CardTot.CorFundo := COR_CABECALHO;
  EdDesconto := NovoEdit(CardTot, 16, 10, 122, 'Desconto', True, '', 'R$');
  EdFrete := NovoEdit(CardTot, 150, 10, 122, 'Frete', True, '', 'R$');
  EdEmbalagem := NovoEdit(CardTot, 284, 10, 124, 'Embalagem', True, '', 'R$');
  EdDesconto.Casas := 2;
  EdFrete.Casas := 2;
  EdEmbalagem.Casas := 2;
  EdDesconto.OnChange := Mudou;
  EdFrete.OnChange := Mudou;
  EdEmbalagem.OnChange := Mudou;

  LbSubtotal := NovoRotulo(CardTot, 16, 84, '', 9, COR_TEXTO_SUAVE);
  LbLucro := NovoRotulo(CardTot, 16, 104, '', 9, COR_SUCESSO, True);
  Lb := NovoRotulo(CardTot, 0, 80, 'TOTAL', 8, COR_TEXTO_SUAVE, True);
  Lb.AutoSize := False;
  Lb.Alignment := taRightJustify;
  Lb.SetBounds(S(200), S(78), S(208), S(16));
  LbTotal := NovoRotulo(CardTot, 0, 92, '', 18, COR_PRIMARIA, True);
  LbTotal.AutoSize := False;
  LbTotal.Alignment := taRightJustify;
  LbTotal.SetBounds(S(180), S(92), S(228), S(36));

  // Rodapé
  BtPdf := AddBotaoRodape('Imprimir / PDF', ICO_IMPRESSORA, ebSecundario, BtPdfClick, True);
  BtWhats := AddBotaoRodape('WhatsApp', ICO_CHAT, ebSecundario, BtWhatsClick, True);
  BtPix := AddBotaoRodape('Cobrar Pix', ICO_QRCODE, ebSecundario, BtPixClick, True);
  if FDoc.Tipo = TIPO_ORCAMENTO then
    BtConverter := AddBotaoRodape('Converter em pedido', ICO_SETA, ebSuave, BtConverterClick, True);
end;

procedure TDlgDocumento.CarregarClientes;
var
  Q: TFDQuery;
begin
  CbCliente.Items.BeginUpdate;
  try
    CbCliente.Items.Clear;
    Q := Banco.Abrir('SELECT id, nome FROM cliente ORDER BY nome COLLATE NOCASE');
    try
      while not Q.Eof do
      begin
        CbCliente.AdicionarId(Q.FieldByName('nome').AsString, Q.FieldByName('id').AsInteger);
        Q.Next;
      end;
    finally
      Q.Free;
    end;
  finally
    CbCliente.Items.EndUpdate;
  end;
end;

class function TDlgDocumento.Executar(AId: Integer; const ATipo: string;
  AItemInicial: PItemDoc): Boolean;
var
  D: TDlgDocumento;
  Abrir: Integer;
begin
  D := TDlgDocumento.Create(Application);
  try
    D.FRec := CarregarRecebimento;
    if AId > 0 then
      D.FDoc := CarregarDocumento(AId)
    else
    begin
      D.FDoc := NovoDocumento(ATipo);
      if AItemInicial <> nil then
        D.FDoc.Itens := [AItemInicial^];
    end;
    D.MontarTela;
    D.CarregarClientes;
    D.CarregarTela;
    D.FModificado := (AId = 0) and (AItemInicial <> nil);
    Result := D.ShowModal = mrOk;
    Result := Result or (D.FDoc.Id > 0);
    Abrir := D.FAbrirId;
  finally
    D.Free;
  end;
  if Abrir > 0 then
    Executar(Abrir, TIPO_PEDIDO);
end;

procedure TDlgDocumento.CarregarTela;
var
  Tit, Sub, Ico: string;
begin
  FCarregando := True;
  try
    if FDoc.Tipo = TIPO_PEDIDO then
    begin
      Ico := ICO_CARRINHO;
      LbPrazo.Caption := 'Previsão de entrega';
      if FDoc.Id = 0 then Tit := 'Novo pedido' else Tit := 'Pedido ' + FDoc.Codigo;
      Sub := 'Acompanhe produção, entrega e recebimento';
      DtPrazo.Date := IfThen(FDoc.DataEntrega > 0, FDoc.DataEntrega, Date);
    end
    else
    begin
      Ico := ICO_DOCUMENTO;
      LbPrazo.Caption := 'Válido até';
      if FDoc.Id = 0 then Tit := 'Novo orçamento' else Tit := 'Orçamento ' + FDoc.Codigo;
      Sub := 'Monte a proposta e envie ao cliente em PDF ou WhatsApp';
      DtPrazo.Date := IfThen(FDoc.DataValidade > 0, FDoc.DataValidade, Date);
    end;
    if FDoc.OrigemId > 0 then
      Sub := Sub + '  ·  gerado a partir do ' +
        NumeroDoc(TIPO_ORCAMENTO, VInt(Banco.Escalar('SELECT numero FROM documento WHERE id = :id', [FDoc.OrigemId])));
    DefinirTitulo(Tit, Sub, Ico);

    CbCliente.SelecionarId(FDoc.ClienteId);
    DtEmissao.Date := IfThen(FDoc.DataEmissao > 0, FDoc.DataEmissao, Date);
    CbStatus.SelecionarTexto(FDoc.Status);
    CbPagamento.SelecionarTexto(FDoc.FormaPagamento);
    MmObs.Text := FDoc.Observacao;
    EdDesconto.Valor := FDoc.Desconto;
    EdFrete.Valor := FDoc.Frete;
    EdEmbalagem.Valor := FDoc.Embalagem;
    if EdRecebido <> nil then
      EdRecebido.Valor := FDoc.ValorPago;
    AtualizarItens;
  finally
    FCarregando := False;
  end;
  FModificado := False;
end;

procedure TDlgDocumento.LerTela;
begin
  FDoc.ClienteId := CbCliente.IdSelecionado;
  FDoc.DataEmissao := DateOf(DtEmissao.Date);
  if FDoc.Tipo = TIPO_PEDIDO then
    FDoc.DataEntrega := DateOf(DtPrazo.Date)
  else
    FDoc.DataValidade := DateOf(DtPrazo.Date);
  FDoc.Status := CbStatus.Text;
  FDoc.FormaPagamento := CbPagamento.Text;
  FDoc.Observacao := MmObs.Text;
  FDoc.Desconto := EdDesconto.Valor;
  FDoc.Frete := EdFrete.Valor;
  FDoc.Embalagem := EdEmbalagem.Valor;
  if EdRecebido <> nil then
    FDoc.ValorPago := EdRecebido.Valor;
end;

procedure TDlgDocumento.AtualizarItens;
var
  It: TItemDoc;
  R: TResultadoCusto;
  Info: string;
  Sel: Integer;
begin
  Sel := FGrade.LinhaSelecionada;
  FGrade.Limpar;
  for It in FDoc.Itens do
  begin
    R := It.Resultado;
    Info := '';
    if It.P.PesoG > 0 then
      Info := FmtPeso(It.P.PesoG * It.P.Quantidade);
    if It.P.TempoH > 0 then
    begin
      if Info <> '' then Info := Info + ' · ';
      Info := Info + FmtHoras(It.P.TempoH * It.P.Quantidade);
    end;
    if It.PrecoManual then
    begin
      if Info <> '' then Info := Info + ' · ';
      Info := Info + 'preço manual';
    end;
    FGrade.AddLinha(It.Id, [It.Descricao, It.MaterialNome, FormatFloat('0.##', It.P.Quantidade),
      Info, R.CustoUnit, R.PrecoUnit, R.PrecoTotal]);
  end;
  FGrade.Finalizar;
  if Sel >= 0 then
    FGrade.SelecionarLinha(Min(Sel, FGrade.Quantidade - 1));
  AtualizarTotais;
end;

procedure TDlgDocumento.AtualizarTotais;
var
  Lucro, Pct, Taxa: Double;
begin
  LerTela;
  // Taxa da forma de pagamento (cartão / boleto) reduz o lucro real
  Taxa := FRec.TaxaPara(FDoc.FormaPagamento, FDoc.Total);
  if Taxa > 0 then
    LbSubtotal.Caption := Format('Itens %s  ·  custo %s  ·  taxa %s',
      [FmtMoeda(FDoc.Subtotal), FmtMoeda(FDoc.CustoTotal), FmtMoeda(Taxa)])
  else
    LbSubtotal.Caption := Format('Subtotal dos itens: %s  ·  custo %s',
      [FmtMoeda(FDoc.Subtotal), FmtMoeda(FDoc.CustoTotal)]);
  Lucro := FDoc.Lucro - Taxa;
  if FDoc.Total > 0 then
    Pct := Lucro / FDoc.Total * 100
  else
    Pct := 0;
  LbLucro.Caption := Format('Lucro estimado: %s (%s)', [FmtMoeda(Lucro), FmtPct(Pct)]);
  if Lucro < 0 then
    LbLucro.Font.Color := COR_PERIGO
  else
    LbLucro.Font.Color := COR_SUCESSO;
  LbTotal.Caption := FmtMoeda(FDoc.Total);
  if LbSaldo <> nil then
  begin
    LbSaldo.Caption := FmtMoeda(Max(FDoc.Total - FDoc.ValorPago, 0));
    if FDoc.ValorPago >= FDoc.Total - 0.005 then
    begin
      LbSaldo.Font.Color := COR_SUCESSO;
      LbRecebido.Caption := 'Pago integralmente';
    end
    else
    begin
      LbSaldo.Font.Color := COR_ALERTA;
      LbRecebido.Caption := 'Saldo a receber';
    end;
  end;
  if BtConverter <> nil then
    BtConverter.Enabled := FDoc.Status <> STATUS_ORCAMENTO[5];
end;

procedure TDlgDocumento.Mudou(Sender: TObject);
begin
  if FCarregando then
    Exit;
  FModificado := True;
  AtualizarTotais;
end;

procedure TDlgDocumento.BtNovoClienteClick(Sender: TObject);
var
  Id: Integer;
begin
  Id := TDlgCliente.Executar(0);
  if Id > 0 then
  begin
    CarregarClientes;
    CbCliente.SelecionarId(Id);
    Mudou(nil);
  end;
end;

procedure TDlgDocumento.BtAddItemClick(Sender: TObject);
var
  It: TItemDoc;
begin
  It := Default(TItemDoc);
  It.P.Quantidade := 1;
  if TDlgItem.Executar(It, True) then
  begin
    FDoc.Itens := FDoc.Itens + [It];
    FModificado := True;
    AtualizarItens;
    FGrade.SelecionarLinha(High(FDoc.Itens));
  end;
end;

procedure TDlgDocumento.BtEditarItemClick(Sender: TObject);
var
  L: Integer;
  It: TItemDoc;
begin
  L := FGrade.LinhaSelecionada;
  if L < 0 then
  begin
    MsgInfo('Selecione um item.');
    Exit;
  end;
  It := FDoc.Itens[L];
  if TDlgItem.Executar(It, False) then
  begin
    FDoc.Itens[L] := It;
    FModificado := True;
    AtualizarItens;
  end;
end;

procedure TDlgDocumento.BtDuplicarItemClick(Sender: TObject);
var
  L: Integer;
  It: TItemDoc;
begin
  L := FGrade.LinhaSelecionada;
  if L < 0 then
    Exit;
  It := FDoc.Itens[L];
  It.Id := 0;
  FDoc.Itens := FDoc.Itens + [It];
  FModificado := True;
  AtualizarItens;
  FGrade.SelecionarLinha(High(FDoc.Itens));
end;

procedure TDlgDocumento.BtRemoverItemClick(Sender: TObject);
var
  L: Integer;
begin
  L := FGrade.LinhaSelecionada;
  if L < 0 then
    Exit;
  if not Confirmar('Remover o item "' + FDoc.Itens[L].Descricao + '"?') then
    Exit;
  Delete(FDoc.Itens, L, 1);
  FModificado := True;
  AtualizarItens;
end;

procedure TDlgDocumento.GradeDblClick(Sender: TObject);
begin
  if FGrade.LinhaSelecionada >= 0 then
    BtEditarItemClick(nil);
end;

function TDlgDocumento.Validar: Boolean;
begin
  LerTela;
  Result := Exigir(FDoc.ClienteId > 0, 'Selecione o cliente.', CbCliente) and
    Exigir(Length(FDoc.Itens) > 0, 'Adicione ao menos um item.') and
    Exigir(FDoc.Desconto <= FDoc.Subtotal + FDoc.Frete + FDoc.Embalagem,
      'O desconto não pode ser maior que o valor do documento.', EdDesconto);
end;

procedure TDlgDocumento.Salvar;
begin
  LerTela;
  SalvarDocumento(FDoc);
  FModificado := False;
end;

function TDlgDocumento.GarantirSalvo: Boolean;
begin
  Result := False;
  if FModificado or (FDoc.Id = 0) then
  begin
    if not Validar then
      Exit;
    try
      Salvar;
    except
      on E: Exception do
      begin
        MsgErro('Não foi possível salvar.' + sLineBreak + E.Message);
        Exit;
      end;
    end;
    CarregarTela;
  end;
  Result := True;
end;

procedure TDlgDocumento.BtPdfClick(Sender: TObject);
begin
  if GarantirSalvo then
    AbrirDocumento(FDoc.Id);
end;

procedure TDlgDocumento.BtWhatsClick(Sender: TObject);
begin
  if not GarantirSalvo then
    Exit;
  EnviarWhatsApp(FDoc.Id);
  if (FDoc.Tipo = TIPO_ORCAMENTO) and (FDoc.Status = STATUS_ORCAMENTO[0]) then
  begin
    FDoc.Status := STATUS_ORCAMENTO[1];
    Banco.Exec('UPDATE documento SET status = :s WHERE id = :id', [FDoc.Status, FDoc.Id]);
    FCarregando := True;
    CbStatus.SelecionarTexto(FDoc.Status);
    FCarregando := False;
  end;
end;

procedure TDlgDocumento.BtPixClick(Sender: TObject);
var
  Mod_: Boolean;
begin
  if not GarantirSalvo then
    Exit;
  TDlgPix.Executar(FDoc);
  // A baixa automática pode ter lançado um pagamento enquanto a janela do Pix estava aberta
  FDoc.ValorPago := VNum(Banco.Escalar('SELECT valor_pago FROM documento WHERE id = :id', [FDoc.Id]));
  Mod_ := FModificado;
  FCarregando := True;
  try
    if EdRecebido <> nil then
      EdRecebido.Valor := FDoc.ValorPago;
  finally
    FCarregando := False;
  end;
  AtualizarTotais;
  FModificado := Mod_;
end;

procedure TDlgDocumento.BtConverterClick(Sender: TObject);
var
  NovoId: Integer;
begin
  if not GarantirSalvo then
    Exit;
  if not Confirmar('Gerar um pedido a partir deste orçamento?') then
    Exit;
  NovoId := ConverterEmPedido(FDoc.Id);
  FAbrirId := NovoId;
  ModalResult := mrOk;
end;

procedure TDlgDocumento.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  if (ModalResult = mrCancel) and FModificado then
    CanClose := Confirmar('Existem alterações não salvas. Deseja descartá-las?');
end;

end.
