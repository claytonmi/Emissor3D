unit uServicos;

{ Regras de negócio de orçamentos/pedidos e consultas auxiliares
  (materiais, impressoras, produtos) usadas pelas telas. }

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, System.Math,
  uCalculo, uBanco;

const
  TIPO_ORCAMENTO = 'O';
  TIPO_PEDIDO = 'P';

  STATUS_ORCAMENTO: array[0..5] of string =
    ('Rascunho', 'Enviado', 'Aprovado', 'Recusado', 'Expirado', 'Convertido');
  STATUS_PEDIDO: array[0..5] of string =
    ('Aguardando', 'Em produção', 'Pós-processamento', 'Pronto', 'Entregue', 'Cancelado');
  FORMAS_PAGAMENTO: array[0..6] of string =
    ('PIX', 'Dinheiro', 'Cartão de crédito', 'Cartão de débito', 'Boleto',
     'Transferência', 'A combinar');
  TIPOS_MATERIAL: array[0..8] of string =
    ('PLA', 'PLA+', 'PETG', 'ABS', 'ASA', 'TPU', 'Nylon', 'Resina', 'Outro');
  UFS: array[0..26] of string =
    ('AC', 'AL', 'AP', 'AM', 'BA', 'CE', 'DF', 'ES', 'GO', 'MA', 'MT', 'MS', 'MG',
     'PA', 'PB', 'PR', 'PE', 'PI', 'RJ', 'RN', 'RS', 'RO', 'RR', 'SC', 'SP', 'SE', 'TO');

type
  TMaterialInfo = record
    Id: Integer;
    Nome: string;
    Tipo: string;
    PrecoKg: Double;
    function Rotulo: string;
  end;

  TImpressoraInfo = record
    Id: Integer;
    Nome: string;
    PotenciaW: Double;
    Valor: Double;
    VidaUtilH: Double;
    ManutencaoH: Double;
  end;

  TProdutoInfo = record
    Id: Integer;
    Nome: string;
    Descricao: string;
    MaterialId: Integer;
    ImpressoraId: Integer;
    PesoG: Double;
    TempoH: Double;
    MaoObraMin: Double;
    Extras: Double;
    Margem: Double;
    TemMargem: Boolean;
  end;

  TItemDoc = record
    Id: Integer;
    ProdutoId: Integer;
    Descricao: string;
    MaterialId: Integer;
    MaterialNome: string;
    ImpressoraId: Integer;
    P: TParamsCusto;
    PrecoManual: Boolean;
    PrecoUnitManual: Double;
    function Resultado: TResultadoCusto;
    function PrecoUnit: Double;
    function Total: Double;
    function CustoTotal: Double;
  end;

  PItemDoc = ^TItemDoc;

  TDocumento = record
    Id: Integer;
    Tipo: string;
    Numero: Integer;
    ClienteId: Integer;
    DataEmissao: TDateTime;
    DataValidade: TDateTime;
    DataEntrega: TDateTime;
    Status: string;
    FormaPagamento: string;
    Desconto: Double;
    Frete: Double;
    Embalagem: Double;
    ValorPago: Double;
    Observacao: string;
    OrigemId: Integer;
    Itens: TArray<TItemDoc>;
    function Subtotal: Double;
    function Total: Double;
    function CustoTotal: Double;
    function Lucro: Double;
    function Codigo: string;
  end;

function ListarMateriais(SomenteAtivos: Boolean = True): TArray<TMaterialInfo>;
function ListarImpressoras(SomenteAtivos: Boolean = True): TArray<TImpressoraInfo>;
function ListarProdutos: TArray<TProdutoInfo>;
function ObterProduto(AId: Integer; out P: TProdutoInfo): Boolean;
function ParamsPadrao: TParamsCusto;
procedure AplicarImpressora(var P: TParamsCusto; const I: TImpressoraInfo);
function PrecoSugeridoProduto(const Prod: TProdutoInfo): TResultadoCusto;

function NovoDocumento(const ATipo: string): TDocumento;
function CarregarDocumento(AId: Integer): TDocumento;
procedure SalvarDocumento(var D: TDocumento);
procedure ExcluirDocumento(AId: Integer);
function ConverterEmPedido(AOrcamentoId: Integer): Integer;
function DuplicarDocumento(AId: Integer): Integer;
function ProximoNumero(const ATipo: string): Integer;

implementation

uses
  System.StrUtils, Data.DB, FireDAC.Comp.Client, uUtil;

{ TMaterialInfo }

function TMaterialInfo.Rotulo: string;
begin
  Result := Nome + '  ·  ' + FmtMoeda(PrecoKg) + '/kg';
end;

{ TItemDoc }

function TItemDoc.Resultado: TResultadoCusto;
begin
  Result := CalcularCusto(P);
  if PrecoManual then
    Result := AplicarPrecoManual(Result, PrecoUnitManual, P.ImpostosPct);
end;

function TItemDoc.PrecoUnit: Double;
begin
  Result := Resultado.PrecoUnit;
end;

function TItemDoc.Total: Double;
begin
  Result := Resultado.PrecoTotal;
end;

function TItemDoc.CustoTotal: Double;
begin
  Result := Resultado.CustoTotal;
end;

{ TDocumento }

function TDocumento.Subtotal: Double;
var
  I: TItemDoc;
begin
  Result := 0;
  for I in Itens do
    Result := Result + I.Total;
end;

function TDocumento.Total: Double;
begin
  Result := Arredondar2(Max(Subtotal - Desconto + Frete + Embalagem, 0));
end;

function TDocumento.CustoTotal: Double;
var
  I: TItemDoc;
begin
  Result := Embalagem;
  for I in Itens do
    Result := Result + I.CustoTotal;
end;

function TDocumento.Lucro: Double;
var
  I: TItemDoc;
  Impostos: Double;
begin
  Impostos := 0;
  for I in Itens do
    Impostos := Impostos + I.Resultado.Impostos * I.P.Quantidade;
  // Frete é repassado; desconto reduz o lucro
  Result := Total - Frete - CustoTotal - Impostos;
end;

function TDocumento.Codigo: string;
begin
  if Numero > 0 then
    Result := NumeroDoc(Tipo, Numero)
  else
    Result := 'Novo';
end;

{ Consultas }

function ListarMateriais(SomenteAtivos: Boolean): TArray<TMaterialInfo>;
var
  Q: TFDQuery;
  L: TList<TMaterialInfo>;
  M: TMaterialInfo;
begin
  L := TList<TMaterialInfo>.Create;
  Q := Banco.Abrir('SELECT id, nome, tipo, preco_kg FROM material ' +
    IfThen(SomenteAtivos, 'WHERE ativo = 1 ', '') + 'ORDER BY nome');
  try
    while not Q.Eof do
    begin
      M.Id := Q.FieldByName('id').AsInteger;
      M.Nome := Q.FieldByName('nome').AsString;
      M.Tipo := Q.FieldByName('tipo').AsString;
      M.PrecoKg := VNum(Q.FieldByName('preco_kg').Value);
      L.Add(M);
      Q.Next;
    end;
    Result := L.ToArray;
  finally
    Q.Free;
    L.Free;
  end;
end;

function ListarImpressoras(SomenteAtivos: Boolean): TArray<TImpressoraInfo>;
var
  Q: TFDQuery;
  L: TList<TImpressoraInfo>;
  I: TImpressoraInfo;
begin
  L := TList<TImpressoraInfo>.Create;
  Q := Banco.Abrir('SELECT * FROM impressora ' +
    IfThen(SomenteAtivos, 'WHERE ativo = 1 ', '') + 'ORDER BY nome');
  try
    while not Q.Eof do
    begin
      I.Id := Q.FieldByName('id').AsInteger;
      I.Nome := Q.FieldByName('nome').AsString;
      I.PotenciaW := VNum(Q.FieldByName('potencia_w').Value);
      I.Valor := VNum(Q.FieldByName('valor').Value);
      I.VidaUtilH := VNum(Q.FieldByName('vida_util_h').Value);
      I.ManutencaoH := VNum(Q.FieldByName('manutencao_h').Value);
      L.Add(I);
      Q.Next;
    end;
    Result := L.ToArray;
  finally
    Q.Free;
    L.Free;
  end;
end;

procedure LerProduto(Q: TFDQuery; out P: TProdutoInfo);
begin
  P.Id := Q.FieldByName('id').AsInteger;
  P.Nome := Q.FieldByName('nome').AsString;
  P.Descricao := Q.FieldByName('descricao').AsString;
  P.MaterialId := VInt(Q.FieldByName('material_id').Value);
  P.ImpressoraId := VInt(Q.FieldByName('impressora_id').Value);
  P.PesoG := VNum(Q.FieldByName('peso_g').Value);
  P.TempoH := VNum(Q.FieldByName('tempo_h').Value);
  P.MaoObraMin := VNum(Q.FieldByName('mao_obra_min').Value);
  P.Extras := VNum(Q.FieldByName('extras').Value);
  P.TemMargem := not Q.FieldByName('margem').IsNull;
  P.Margem := VNum(Q.FieldByName('margem').Value);
end;

function ListarProdutos: TArray<TProdutoInfo>;
var
  Q: TFDQuery;
  L: TList<TProdutoInfo>;
  P: TProdutoInfo;
begin
  L := TList<TProdutoInfo>.Create;
  Q := Banco.Abrir('SELECT * FROM produto WHERE ativo = 1 ORDER BY nome');
  try
    while not Q.Eof do
    begin
      LerProduto(Q, P);
      L.Add(P);
      Q.Next;
    end;
    Result := L.ToArray;
  finally
    Q.Free;
    L.Free;
  end;
end;

function ObterProduto(AId: Integer; out P: TProdutoInfo): Boolean;
var
  Q: TFDQuery;
begin
  P := Default(TProdutoInfo);
  Q := Banco.Abrir('SELECT * FROM produto WHERE id = :id', [AId]);
  try
    Result := not Q.IsEmpty;
    if Result then
      LerProduto(Q, P);
  finally
    Q.Free;
  end;
end;

function ParamsPadrao: TParamsCusto;
var
  C: TConfig;
begin
  C := Banco.Config;
  Result.Limpar;
  Result.CustoKwh := C.CustoKwh;
  Result.ValorHoraMaoObra := C.ValorHoraMaoObra;
  Result.TaxaFalhaPct := C.TaxaFalha;
  Result.MargemPct := C.MargemPadrao;
  Result.ImpostosPct := C.Impostos;
  Result.Arredondar := C.Arredondar;
end;

procedure AplicarImpressora(var P: TParamsCusto; const I: TImpressoraInfo);
begin
  P.PotenciaW := I.PotenciaW;
  P.ValorImpressora := I.Valor;
  P.VidaUtilH := I.VidaUtilH;
  P.ManutencaoH := I.ManutencaoH;
end;

function PrecoSugeridoProduto(const Prod: TProdutoInfo): TResultadoCusto;
var
  P: TParamsCusto;
  Q: TFDQuery;
begin
  P := ParamsPadrao;
  P.PesoG := Prod.PesoG;
  P.TempoH := Prod.TempoH;
  P.MaoObraMin := Prod.MaoObraMin;
  P.Extras := Prod.Extras;
  if Prod.TemMargem then
    P.MargemPct := Prod.Margem;
  if Prod.MaterialId > 0 then
    P.PrecoKg := VNum(Banco.Escalar('SELECT preco_kg FROM material WHERE id = :id', [Prod.MaterialId]));
  // Sem impressora definida (ex.: produtos migrados), usa a primeira ativa
  if Prod.ImpressoraId > 0 then
    Q := Banco.Abrir('SELECT * FROM impressora WHERE id = :id', [Prod.ImpressoraId])
  else
    Q := Banco.Abrir('SELECT * FROM impressora WHERE ativo = 1 ORDER BY id LIMIT 1');
  try
    if not Q.IsEmpty then
    begin
      P.PotenciaW := VNum(Q.FieldByName('potencia_w').Value);
      P.ValorImpressora := VNum(Q.FieldByName('valor').Value);
      P.VidaUtilH := VNum(Q.FieldByName('vida_util_h').Value);
      P.ManutencaoH := VNum(Q.FieldByName('manutencao_h').Value);
    end;
  finally
    Q.Free;
  end;
  Result := CalcularCusto(P);
end;

{ Documentos }

function ProximoNumero(const ATipo: string): Integer;
begin
  Result := VInt(Banco.Escalar('SELECT COALESCE(MAX(numero), 0) + 1 FROM documento WHERE tipo = :t', [ATipo]));
end;

function NovoDocumento(const ATipo: string): TDocumento;
var
  C: TConfig;
begin
  C := Banco.Config;
  Result := Default(TDocumento);
  Result.Tipo := ATipo;
  Result.DataEmissao := Date;
  Result.FormaPagamento := C.FormaPagamento;
  Result.Embalagem := C.CustoEmbalagem;
  if ATipo = TIPO_PEDIDO then
  begin
    Result.Status := STATUS_PEDIDO[0];
    Result.DataEntrega := Date + C.PrazoDias;
  end
  else
  begin
    Result.Status := STATUS_ORCAMENTO[0];
    Result.DataValidade := Date + C.ValidadeDias;
  end;
end;

function CarregarDocumento(AId: Integer): TDocumento;
var
  Q: TFDQuery;
  L: TList<TItemDoc>;
  It: TItemDoc;
begin
  Result := Default(TDocumento);
  Q := Banco.Abrir('SELECT * FROM documento WHERE id = :id', [AId]);
  try
    if Q.IsEmpty then
      raise Exception.Create('Documento não encontrado.');
    Result.Id := AId;
    Result.Tipo := Q.FieldByName('tipo').AsString;
    Result.Numero := VInt(Q.FieldByName('numero').Value);
    Result.ClienteId := VInt(Q.FieldByName('cliente_id').Value);
    Result.DataEmissao := VData(Q.FieldByName('data_emissao').Value);
    Result.DataValidade := VData(Q.FieldByName('data_validade').Value);
    Result.DataEntrega := VData(Q.FieldByName('data_entrega').Value);
    Result.Status := Q.FieldByName('status').AsString;
    Result.FormaPagamento := Q.FieldByName('forma_pagamento').AsString;
    Result.Desconto := VNum(Q.FieldByName('desconto').Value);
    Result.Frete := VNum(Q.FieldByName('frete').Value);
    Result.Embalagem := VNum(Q.FieldByName('embalagem').Value);
    Result.ValorPago := VNum(Q.FieldByName('valor_pago').Value);
    Result.Observacao := Q.FieldByName('observacao').AsString;
    Result.OrigemId := VInt(Q.FieldByName('origem_id').Value);
  finally
    Q.Free;
  end;

  L := TList<TItemDoc>.Create;
  Q := Banco.Abrir('SELECT * FROM documento_item WHERE documento_id = :id ORDER BY id', [AId]);
  try
    while not Q.Eof do
    begin
      It := Default(TItemDoc);
      It.Id := Q.FieldByName('id').AsInteger;
      It.ProdutoId := VInt(Q.FieldByName('produto_id').Value);
      It.Descricao := Q.FieldByName('descricao').AsString;
      It.MaterialId := VInt(Q.FieldByName('material_id').Value);
      It.MaterialNome := Q.FieldByName('material_nome').AsString;
      It.ImpressoraId := VInt(Q.FieldByName('impressora_id').Value);
      It.P.Quantidade := VNum(Q.FieldByName('quantidade').Value);
      It.P.PesoG := VNum(Q.FieldByName('peso_g').Value);
      It.P.TempoH := VNum(Q.FieldByName('tempo_h').Value);
      It.P.MaoObraMin := VNum(Q.FieldByName('mao_obra_min').Value);
      It.P.Extras := VNum(Q.FieldByName('extras').Value);
      It.P.PrecoKg := VNum(Q.FieldByName('preco_kg').Value);
      It.P.PotenciaW := VNum(Q.FieldByName('potencia_w').Value);
      It.P.CustoKwh := VNum(Q.FieldByName('custo_kwh').Value);
      It.P.ValorImpressora := VNum(Q.FieldByName('valor_impressora').Value);
      It.P.VidaUtilH := VNum(Q.FieldByName('vida_util_h').Value);
      It.P.ManutencaoH := VNum(Q.FieldByName('manutencao_h').Value);
      It.P.ValorHoraMaoObra := VNum(Q.FieldByName('valor_hora_mao_obra').Value);
      It.P.TaxaFalhaPct := VNum(Q.FieldByName('taxa_falha').Value);
      It.P.MargemPct := VNum(Q.FieldByName('margem').Value);
      It.P.ImpostosPct := VNum(Q.FieldByName('impostos').Value);
      It.P.Arredondar := VInt(Q.FieldByName('arredondar').Value) = 1;
      It.PrecoManual := VInt(Q.FieldByName('preco_manual').Value) = 1;
      It.PrecoUnitManual := VNum(Q.FieldByName('preco_unit').Value);
      if It.P.Quantidade <= 0 then
        It.P.Quantidade := 1;
      L.Add(It);
      Q.Next;
    end;
    Result.Itens := L.ToArray;
  finally
    Q.Free;
    L.Free;
  end;
end;

procedure InserirItens(const D: TDocumento);
var
  It: TItemDoc;
  R: TResultadoCusto;
begin
  for It in D.Itens do
  begin
    R := It.Resultado;
    Banco.Exec('INSERT INTO documento_item (documento_id, produto_id, descricao, material_id, ' +
      'material_nome, impressora_id, quantidade, peso_g, tempo_h, mao_obra_min, extras, preco_kg, ' +
      'potencia_w, custo_kwh, valor_impressora, vida_util_h, manutencao_h, valor_hora_mao_obra, ' +
      'taxa_falha, margem, impostos, arredondar, preco_manual, custo_unit, preco_unit, total) VALUES (' +
      ':doc, NULLIF(:prod, 0), :descr, NULLIF(:mat, 0), :matnome, NULLIF(:imp, 0), :qtd, :peso, :tempo, ' +
      ':mao, :extras, :precokg, :pot, :kwh, :valimp, :vida, :manut, :hora, :falha, :margem, :impostos, ' +
      ':arred, :manual, :custo, :preco, :total)',
      [D.Id, It.ProdutoId, It.Descricao, It.MaterialId, It.MaterialNome, It.ImpressoraId,
       It.P.Quantidade, It.P.PesoG, It.P.TempoH, It.P.MaoObraMin, It.P.Extras, It.P.PrecoKg,
       It.P.PotenciaW, It.P.CustoKwh, It.P.ValorImpressora, It.P.VidaUtilH, It.P.ManutencaoH,
       It.P.ValorHoraMaoObra, It.P.TaxaFalhaPct, It.P.MargemPct, It.P.ImpostosPct,
       Ord(It.P.Arredondar), Ord(It.PrecoManual), R.CustoUnit, R.PrecoUnit, R.PrecoTotal]);
  end;
end;

procedure SalvarDocumento(var D: TDocumento);
begin
  Banco.IniciarTransacao;
  try
    if D.Id = 0 then
    begin
      D.Numero := ProximoNumero(D.Tipo);
      Banco.Exec('INSERT INTO documento (tipo, numero, cliente_id) VALUES (:t, :n, :c)',
        [D.Tipo, D.Numero, D.ClienteId]);
      D.Id := Banco.UltimoId;
    end;

    Banco.Exec('UPDATE documento SET cliente_id = :c, data_emissao = :de, data_validade = :dv, ' +
      'data_entrega = :den, status = :st, forma_pagamento = :fp, subtotal = :sub, desconto = :des, ' +
      'frete = :fre, embalagem = :emb, total = :tot, custo_total = :custo, valor_pago = :pago, ' +
      'observacao = :obs, origem_id = NULLIF(:orig, 0) WHERE id = :id',
      [D.ClienteId, DataSQL(D.DataEmissao), DataSQL(D.DataValidade), DataSQL(D.DataEntrega),
       D.Status, D.FormaPagamento, D.Subtotal, D.Desconto, D.Frete, D.Embalagem, D.Total,
       D.CustoTotal, D.ValorPago, D.Observacao, D.OrigemId, D.Id]);

    Banco.Exec('DELETE FROM documento_item WHERE documento_id = :id', [D.Id]);
    InserirItens(D);
    Banco.Confirmar;
  except
    Banco.Desfazer;
    raise;
  end;
end;

procedure ExcluirDocumento(AId: Integer);
begin
  Banco.IniciarTransacao;
  try
    Banco.Exec('UPDATE documento SET origem_id = NULL WHERE origem_id = :id', [AId]);
    Banco.Exec('DELETE FROM documento_item WHERE documento_id = :id', [AId]);
    Banco.Exec('DELETE FROM documento WHERE id = :id', [AId]);
    Banco.Confirmar;
  except
    Banco.Desfazer;
    raise;
  end;
end;

function ConverterEmPedido(AOrcamentoId: Integer): Integer;
var
  Orc, Ped: TDocumento;
  C: TConfig;
  I: Integer;
begin
  Orc := CarregarDocumento(AOrcamentoId);
  if Orc.Tipo <> TIPO_ORCAMENTO then
    raise Exception.Create('Somente orçamentos podem ser convertidos em pedido.');
  C := Banco.Config;
  Ped := Orc;
  Ped.Id := 0;
  Ped.Numero := 0;
  Ped.Tipo := TIPO_PEDIDO;
  Ped.Status := STATUS_PEDIDO[0];
  Ped.DataEmissao := Date;
  Ped.DataValidade := 0;
  Ped.DataEntrega := Date + C.PrazoDias;
  // A entrada paga no orçamento (ex.: Pix) continua valendo no pedido
  Ped.ValorPago := Orc.ValorPago;
  Ped.OrigemId := Orc.Id;
  for I := 0 to High(Ped.Itens) do
    Ped.Itens[I].Id := 0;
  SalvarDocumento(Ped);
  // Cobranças Pix ainda em aberto passam a dar baixa no pedido
  Banco.Exec('UPDATE cobranca SET documento_id = :p WHERE documento_id = :o', [Ped.Id, Orc.Id]);
  Banco.Exec('UPDATE documento SET status = :s WHERE id = :id', [STATUS_ORCAMENTO[5], Orc.Id]);
  Result := Ped.Id;
end;

function DuplicarDocumento(AId: Integer): Integer;
var
  D, N: TDocumento;
begin
  D := CarregarDocumento(AId);
  N := NovoDocumento(D.Tipo);
  N.ClienteId := D.ClienteId;
  N.FormaPagamento := D.FormaPagamento;
  N.Desconto := D.Desconto;
  N.Frete := D.Frete;
  N.Embalagem := D.Embalagem;
  N.Observacao := D.Observacao;
  N.Itens := Copy(D.Itens);
  SalvarDocumento(N);
  Result := N.Id;
end;

end.
