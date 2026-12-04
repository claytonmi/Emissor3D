unit uPagDashboard;

{ Painel inicial: indicadores do mês, faturamento dos últimos meses,
  próximas entregas e últimos orçamentos. }

interface

uses
  System.SysUtils, System.Classes, System.DateUtils, System.Math, Vcl.Controls,
  Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.Graphics, uTema, uComponentes, uPaginaBase;

type
  TKpi = record
    Card: TCard;
    Icone: TIconeCirculo;
    Titulo: TLabel;
    Valor: TLabel;
    Detalhe: TLabel;
  end;

  TAbrirPaginaEvent = procedure(const AChave: string) of object;

  TPagDashboard = class(TPagina)
  private
    FKpis: array[0..3] of TKpi;
    FCardGrafico: TCard;
    FGrafico: TGraficoBarras;
    FLbGrafico: TLabel;
    FCardAcoes: TCard;
    FCardEntregas: TCard;
    FCardOrcamentos: TCard;
    FGradeEntregas: TGrade;
    FGradeOrcamentos: TGrade;
    FOnAbrirPagina: TAbrirPaginaEvent;
    procedure CriarKpi(I: Integer; const Glifo, Titulo: string; CorFundo, CorIcone: TColor);
    function CriarCardLista(const Titulo, Chave: string; out Grade: TGrade): TCard;
    procedure Reposicionar(Sender: TObject);
    procedure AcaoClick(Sender: TObject);
    procedure VerTodosClick(Sender: TObject);
    procedure GradeEntregasDblClick(Sender: TObject);
    procedure GradeOrcamentosDblClick(Sender: TObject);
  protected
    procedure Montar; override;
  public
    procedure Atualizar; override;
    property OnAbrirPagina: TAbrirPaginaEvent read FOnAbrirPagina write FOnAbrirPagina;
  end;

implementation

uses
  FireDAC.Comp.Client, uUtil, uBanco, uServicos, uDlgDocumento, uDlgCadastros;

const
  MESES: array[1..12] of string = ('Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun', 'Jul', 'Ago',
    'Set', 'Out', 'Nov', 'Dez');

procedure TPagDashboard.CriarKpi(I: Integer; const Glifo, Titulo: string; CorFundo, CorIcone: TColor);
begin
  FKpis[I].Card := TCard.Create(FCorpo);
  FKpis[I].Card.Parent := FCorpo;
  FKpis[I].Card.Height := S(128);
  FKpis[I].Icone := TIconeCirculo.Create(FKpis[I].Card);
  FKpis[I].Icone.Parent := FKpis[I].Card;
  FKpis[I].Icone.SetBounds(S(20), S(20), S(40), S(40));
  FKpis[I].Icone.Glifo := Glifo;
  FKpis[I].Icone.CorFundo := CorFundo;
  FKpis[I].Icone.CorIcone := CorIcone;
  FKpis[I].Titulo := NovoRotulo(FKpis[I].Card, 72, 22, Titulo, 9, COR_TEXTO_SUAVE, True);
  FKpis[I].Valor := NovoRotulo(FKpis[I].Card, 20, 66, '—', 18, COR_TEXTO, True);
  FKpis[I].Detalhe := NovoRotulo(FKpis[I].Card, 20, 100, '', 9, COR_TEXTO_SUAVE);
  FKpis[I].Titulo.Top := S(30);
end;

function TPagDashboard.CriarCardLista(const Titulo, Chave: string; out Grade: TGrade): TCard;
var
  Topo: TPanel;
  B: TBotao;
begin
  Result := TCard.Create(FCorpo);
  Result.Parent := FCorpo;
  Result.Padding.SetBounds(S(1), S(1), S(1), S(10));
  Topo := TPanel.Create(Result);
  Topo.Parent := Result;
  Topo.Align := alTop;
  Topo.Height := S(56);
  Topo.BevelOuter := bvNone;
  Topo.ParentBackground := False;
  Topo.Color := clWhite;
  Topo.Caption := '';
  NovoRotulo(Topo, 20, 17, Titulo, 11, COR_TEXTO, True);
  B := NovoBotao(Topo, 'Ver todos', '', ebFantasma, VerTodosClick);
  B.Hint := Chave;
  B.AlignWithMargins := True;
  B.Margins.SetBounds(0, S(10), S(12), S(10));
  B.Align := alRight;
  Grade := TGrade.Create(Result);
  Grade.Parent := Result;
  Grade.Align := alClient;
  Grade.DefaultRowHeight := S(42);
end;

procedure TPagDashboard.Montar;
const
  ACOES: array[0..3] of string = ('Calcular preço', 'Novo orçamento', 'Novo pedido', 'Novo cliente');
  ICONES: array[0..3] of string = (ICO_CALCULADORA, ICO_DOCUMENTO, ICO_CARRINHO, ICO_PESSOA);
var
  I: Integer;
  B: TBotao;
begin
  DefinirTitulo('Painel', 'Visão geral do seu negócio de impressão 3D');

  CriarKpi(0, ICO_DINHEIRO, 'FATURAMENTO DO MÊS', COR_PRIMARIA_SUAVE, COR_PRIMARIA);
  CriarKpi(1, ICO_FERRAMENTA, 'PEDIDOS EM ANDAMENTO', COR_LARANJA_SUAVE, COR_LARANJA);
  CriarKpi(2, ICO_DOCUMENTO, 'ORÇAMENTOS EM ABERTO', COR_INFO_SUAVE, COR_INFO);
  CriarKpi(3, ICO_RELOGIO, 'A RECEBER', COR_SUCESSO_SUAVE, COR_SUCESSO);

  FCardGrafico := TCard.Create(FCorpo);
  FCardGrafico.Parent := FCorpo;
  NovoRotulo(FCardGrafico, 20, 18, 'Faturamento — últimos 6 meses', 11, COR_TEXTO, True);
  FLbGrafico := NovoRotulo(FCardGrafico, 20, 42, '', 9, COR_TEXTO_SUAVE);
  FGrafico := TGraficoBarras.Create(FCardGrafico);
  FGrafico.Parent := FCardGrafico;

  FCardAcoes := TCard.Create(FCorpo);
  FCardAcoes.Parent := FCorpo;
  NovoRotulo(FCardAcoes, 20, 18, 'Ações rápidas', 11, COR_TEXTO, True);
  for I := 0 to High(ACOES) do
  begin
    B := NovoBotao(FCardAcoes, ACOES[I], ICONES[I], ebSuave, AcaoClick);
    B.Tag := I;
    B.Height := S(44);
  end;

  FCardEntregas := CriarCardLista('Próximas entregas', 'pedidos', FGradeEntregas);
  FGradeEntregas.TextoVazio := 'Nenhum pedido em andamento';
  FGradeEntregas.AddColuna('Pedido', 'codigo', tcForte, 11);
  FGradeEntregas.AddColuna('Cliente', 'cliente', tcTexto, 20);
  FGradeEntregas.AddColuna('Entrega', 'prazo', tcData, 11);
  FGradeEntregas.AddColuna('Status', 'status', tcStatus, 16);
  FGradeEntregas.AddColuna('Total', 'total', tcMoeda, 11, taRightJustify);
  FGradeEntregas.OnDblClick := GradeEntregasDblClick;

  FCardOrcamentos := CriarCardLista('Últimos orçamentos', 'orcamentos', FGradeOrcamentos);
  FGradeOrcamentos.TextoVazio := 'Nenhum orçamento emitido ainda';
  FGradeOrcamentos.AddColuna('Número', 'codigo', tcForte, 11);
  FGradeOrcamentos.AddColuna('Cliente', 'cliente', tcTexto, 20);
  FGradeOrcamentos.AddColuna('Status', 'status', tcStatus, 13);
  FGradeOrcamentos.AddColuna('Total', 'total', tcMoeda, 11, taRightJustify);
  FGradeOrcamentos.OnDblClick := GradeOrcamentosDblClick;

  FCorpo.OnResize := Reposicionar;
end;

procedure TPagDashboard.Reposicionar(Sender: TObject);
var
  L, T, W, Gap, KW, I, Y, HMeio, HBaixo, WGraf, BW: Integer;
begin
  L := FCorpo.Padding.Left;
  T := 0;
  W := FCorpo.ClientWidth - FCorpo.Padding.Left - FCorpo.Padding.Right;
  Gap := S(20);
  if W <= 0 then
    Exit;
  KW := (W - Gap * 3) div 4;
  for I := 0 to 3 do
    FKpis[I].Card.SetBounds(L + I * (KW + Gap), T, KW, S(128));

  Y := T + S(128) + Gap;
  HMeio := S(262);
  WGraf := (W - Gap) * 66 div 100;
  FCardGrafico.SetBounds(L, Y, WGraf, HMeio);
  FGrafico.SetBounds(S(20), S(72), WGraf - S(40), HMeio - S(88));
  FCardAcoes.SetBounds(L + WGraf + Gap, Y, W - WGraf - Gap, HMeio);
  BW := FCardAcoes.Width - S(40);
  for I := 0 to FCardAcoes.ControlCount - 1 do
    if FCardAcoes.Controls[I] is TBotao then
      FCardAcoes.Controls[I].SetBounds(S(20), S(56) + FCardAcoes.Controls[I].Tag * S(50), BW, S(44));

  Y := Y + HMeio + Gap;
  HBaixo := Max(FCorpo.ClientHeight - FCorpo.Padding.Bottom - Y, S(200));
  FCardEntregas.SetBounds(L, Y, (W - Gap) div 2, HBaixo);
  FCardOrcamentos.SetBounds(L + (W - Gap) div 2 + Gap, Y, W - (W - Gap) div 2 - Gap, HBaixo);
end;

procedure TPagDashboard.Atualizar;
var
  Q: TFDQuery;
  Fat, FatAnt, Lucro, Aberto, AReceber: Double;
  NProd, NAtras, NAbertos, I: Integer;
  Rotulos: TArray<string>;
  Valores: TArray<Double>;
  Ref: TDateTime;
  Var_: string;
begin
  Fat := VNum(Banco.Escalar('SELECT COALESCE(SUM(total), 0) FROM documento WHERE tipo = ''P'' ' +
    'AND status <> ''Cancelado'' AND strftime(''%Y-%m'', data_emissao) = strftime(''%Y-%m'', ''now'', ''localtime'')'));
  FatAnt := VNum(Banco.Escalar('SELECT COALESCE(SUM(total), 0) FROM documento WHERE tipo = ''P'' ' +
    'AND status <> ''Cancelado'' AND strftime(''%Y-%m'', data_emissao) = strftime(''%Y-%m'', ''now'', ''localtime'', ''start of month'', ''-1 month'')'));
  Lucro := VNum(Banco.Escalar('SELECT COALESCE(SUM(total - frete - custo_total), 0) FROM documento WHERE tipo = ''P'' ' +
    'AND status <> ''Cancelado'' AND strftime(''%Y-%m'', data_emissao) = strftime(''%Y-%m'', ''now'', ''localtime'')'));
  FKpis[0].Valor.Caption := FmtMoeda(Fat);
  if FatAnt > 0 then
  begin
    Var_ := FormatFloat('+0.0;-0.0', (Fat - FatAnt) / FatAnt * 100) + '% vs mês anterior';
    FKpis[0].Detalhe.Caption := Var_ + '  ·  lucro ' + FmtMoeda(Lucro);
  end
  else
    FKpis[0].Detalhe.Caption := 'Lucro estimado ' + FmtMoeda(Lucro);

  NProd := VInt(Banco.Escalar('SELECT COUNT(*) FROM documento WHERE tipo = ''P'' ' +
    'AND status IN (''Aguardando'', ''Em produção'', ''Pós-processamento'', ''Pronto'')'));
  NAtras := VInt(Banco.Escalar('SELECT COUNT(*) FROM documento WHERE tipo = ''P'' ' +
    'AND status IN (''Aguardando'', ''Em produção'', ''Pós-processamento'', ''Pronto'') ' +
    'AND data_entrega <> '''' AND data_entrega < date(''now'', ''localtime'')'));
  FKpis[1].Valor.Caption := IntToStr(NProd);
  if NAtras > 0 then
  begin
    FKpis[1].Detalhe.Caption := Format('%d com entrega atrasada', [NAtras]);
    FKpis[1].Detalhe.Font.Color := COR_PERIGO;
  end
  else
  begin
    FKpis[1].Detalhe.Caption := 'Nenhuma entrega atrasada';
    FKpis[1].Detalhe.Font.Color := COR_TEXTO_SUAVE;
  end;

  NAbertos := VInt(Banco.Escalar('SELECT COUNT(*) FROM documento WHERE tipo = ''O'' ' +
    'AND status IN (''Rascunho'', ''Enviado'', ''Aprovado'')'));
  Aberto := VNum(Banco.Escalar('SELECT COALESCE(SUM(total), 0) FROM documento WHERE tipo = ''O'' ' +
    'AND status IN (''Rascunho'', ''Enviado'', ''Aprovado'')'));
  FKpis[2].Valor.Caption := IntToStr(NAbertos);
  FKpis[2].Detalhe.Caption := FmtMoeda(Aberto) + ' em negociação';

  AReceber := VNum(Banco.Escalar('SELECT COALESCE(SUM(total - valor_pago), 0) FROM documento ' +
    'WHERE tipo = ''P'' AND status <> ''Cancelado'' AND total > valor_pago'));
  FKpis[3].Valor.Caption := FmtMoeda(AReceber);
  FKpis[3].Detalhe.Caption := 'Saldo de pedidos não quitados';

  // Gráfico: últimos 6 meses
  SetLength(Rotulos, 6);
  SetLength(Valores, 6);
  for I := 0 to 5 do
  begin
    Ref := IncMonth(StartOfTheMonth(Date), I - 5);
    Rotulos[I] := MESES[MonthOf(Ref)];
    Valores[I] := VNum(Banco.Escalar('SELECT COALESCE(SUM(total), 0) FROM documento WHERE tipo = ''P'' ' +
      'AND status <> ''Cancelado'' AND strftime(''%Y-%m'', data_emissao) = :m', [FormatDateTime('yyyy"-"mm', Ref)]));
  end;
  FGrafico.Definir(Rotulos, Valores);
  FLbGrafico.Caption := 'Total no período: ' + FmtMoeda(Valores[0] + Valores[1] + Valores[2] +
    Valores[3] + Valores[4] + Valores[5]);

  Q := Banco.Abrir('SELECT d.id, ''PED-'' || substr(''0000'' || d.numero, -4) AS codigo, c.nome AS cliente, ' +
    'd.data_entrega AS prazo, d.status, d.total FROM documento d JOIN cliente c ON c.id = d.cliente_id ' +
    'WHERE d.tipo = ''P'' AND d.status NOT IN (''Entregue'', ''Cancelado'') ' +
    'ORDER BY CASE WHEN d.data_entrega IS NULL OR d.data_entrega = '''' THEN 1 ELSE 0 END, d.data_entrega LIMIT 20');
  try
    FGradeEntregas.CarregarDataSet(Q);
  finally
    Q.Free;
  end;

  Q := Banco.Abrir('SELECT d.id, ''ORC-'' || substr(''0000'' || d.numero, -4) AS codigo, c.nome AS cliente, ' +
    'd.status, d.total FROM documento d JOIN cliente c ON c.id = d.cliente_id ' +
    'WHERE d.tipo = ''O'' ORDER BY d.numero DESC LIMIT 20');
  try
    FGradeOrcamentos.CarregarDataSet(Q);
  finally
    Q.Free;
  end;
  Reposicionar(nil);
end;

procedure TPagDashboard.AcaoClick(Sender: TObject);
begin
  case TComponent(Sender).Tag of
    0:
      if Assigned(FOnAbrirPagina) then
        FOnAbrirPagina('calculadora');
    1:
      if TDlgDocumento.Executar(0, TIPO_ORCAMENTO) then
        Atualizar;
    2:
      if TDlgDocumento.Executar(0, TIPO_PEDIDO) then
        Atualizar;
    3:
      TDlgCliente.Executar(0);
  end;
end;

procedure TPagDashboard.VerTodosClick(Sender: TObject);
begin
  if Assigned(FOnAbrirPagina) then
    FOnAbrirPagina(TControl(Sender).Hint);
end;

procedure TPagDashboard.GradeEntregasDblClick(Sender: TObject);
begin
  if (FGradeEntregas.IdSelecionado > 0) and TDlgDocumento.Executar(FGradeEntregas.IdSelecionado, TIPO_PEDIDO) then
    Atualizar;
end;

procedure TPagDashboard.GradeOrcamentosDblClick(Sender: TObject);
begin
  if (FGradeOrcamentos.IdSelecionado > 0) and TDlgDocumento.Executar(FGradeOrcamentos.IdSelecionado, TIPO_ORCAMENTO) then
    Atualizar;
end;

end.
