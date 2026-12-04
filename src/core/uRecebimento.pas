unit uRecebimento;

{ Configurações de recebimento (Pix, transferência, cartões, boleto,
  dinheiro e entrada/sinal) e regras usadas no documento do cliente,
  no WhatsApp e na cobrança via Pix. }

interface

uses
  uServicos;

const
  TIPOS_CONTA: array[0..2] of string = ('Corrente', 'Poupança', 'Pagamento');
  PROVEDORES_BOLETO: array[0..6] of string = ('Meu banco (emissão manual)', 'Asaas',
    'Mercado Pago', 'PagBank', 'Banco Inter', 'Cora', 'Outro');

  FORMA_PIX = 'PIX';
  FORMA_DINHEIRO = 'Dinheiro';
  FORMA_CREDITO = 'Cartão de crédito';
  FORMA_DEBITO = 'Cartão de débito';
  FORMA_BOLETO = 'Boleto';
  FORMA_TRANSFERENCIA = 'Transferência';

type
  TRecebimento = record
    PixAtivo: Boolean;
    PixTipo, PixChave, PixNome, PixCidade: string;
    PixQRCode: Boolean;
    TedAtivo: Boolean;
    TedBanco, TedAgencia, TedConta, TedTipoConta, TedTitular, TedDocumento: string;
    CreditoAtivo: Boolean;
    CreditoTaxa: Double;
    CreditoParcelas, CreditoSemJuros: Integer;
    CreditoLink: string;
    DebitoAtivo: Boolean;
    DebitoTaxa: Double;
    DinheiroAtivo: Boolean;
    BoletoAtivo: Boolean;
    BoletoProvedor: string;
    BoletoTaxa: Double;
    BoletoVencimento: Integer;
    BoletoMulta, BoletoJuros: Double;
    BoletoInstrucoes, BoletoLink: string;
    SinalPct: Double;
    // Baixa automática do Pix pelo Mercado Pago (opcional)
    MpAtivo: Boolean;
    MpToken: string;
    MpConta: string;
    MpTaxa: Double;
    { Pix com a chave cadastrada (QR estático, baixa manual) }
    function PixConfigurado: Boolean;
    { Pix gerado pelo Mercado Pago, com baixa automática }
    function PixAutomatico: Boolean;
    { Há alguma forma de gerar o Pix (chave ou Mercado Pago) }
    function PixDisponivel: Boolean;
    function ChavePixNormalizada: string;
    function TransferenciaConfigurada: Boolean;
    function TaxaPara(const Forma: string; Valor: Double): Double;
    function FormasAceitas: string;
    function DadosBancarios: string;
  end;

function CarregarRecebimento: TRecebimento;
procedure SalvarRecebimento(const R: TRecebimento);

{ Valor sugerido para cobrança: a entrada (sinal) quando nada foi pago
  e há percentual configurado; senão, o saldo em aberto. }
function ValorACobrar(const D: TDocumento; const R: TRecebimento; out Descricao: string): Double;
function PixDoDocumento(const D: TDocumento; const R: TRecebimento; Valor: Double): string;

implementation

uses
  System.SysUtils, System.Math, Data.DB, FireDAC.Comp.Client, uUtil, uBanco, uCalculo, uPix, uMercadoPago;

function Juntar(const Partes: array of string; const Sep: string): string;
var
  P: string;
begin
  Result := '';
  for P in Partes do
    if Trim(P) <> '' then
    begin
      if Result <> '' then
        Result := Result + Sep;
      Result := Result + Trim(P);
    end;
end;

{ TRecebimento }

function TRecebimento.ChavePixNormalizada: string;
begin
  Result := NormalizarChavePix(PixTipo, PixChave);
end;

function TRecebimento.PixConfigurado: Boolean;
var
  Erro: string;
begin
  Result := PixAtivo and ValidarChavePix(PixTipo, PixChave, Erro);
end;

function TRecebimento.PixAutomatico: Boolean;
begin
  Result := PixAtivo and MpAtivo and (Trim(MpToken) <> '');
end;

function TRecebimento.PixDisponivel: Boolean;
begin
  Result := PixConfigurado or PixAutomatico;
end;

function TRecebimento.TransferenciaConfigurada: Boolean;
begin
  Result := TedAtivo and (Trim(TedBanco) <> '') and (Trim(TedConta) <> '');
end;

function TRecebimento.TaxaPara(const Forma: string; Valor: Double): Double;
begin
  if Forma = FORMA_CREDITO then
    Result := Valor * CreditoTaxa / 100
  else if Forma = FORMA_DEBITO then
    Result := Valor * DebitoTaxa / 100
  else if Forma = FORMA_BOLETO then
    Result := BoletoTaxa
  else if (Forma = FORMA_PIX) and PixAutomatico then
    Result := Valor * MpTaxa / 100
  else
    Result := 0;
  Result := Arredondar2(Result);
end;

function TRecebimento.FormasAceitas: string;
var
  L: TArray<string>;
begin
  L := [];
  if PixDisponivel then L := L + ['Pix'];
  if CreditoAtivo then
  begin
    if CreditoParcelas > 1 then
      L := L + [Format('cartão de crédito (até %dx)', [CreditoParcelas])]
    else
      L := L + ['cartão de crédito'];
  end;
  if DebitoAtivo then L := L + ['cartão de débito'];
  if TransferenciaConfigurada then L := L + ['transferência'];
  if BoletoAtivo then L := L + ['boleto'];
  if DinheiroAtivo then L := L + ['dinheiro'];
  Result := Juntar(L, ', ');
  if Result <> '' then
    Result := UpperCase(Copy(Result, 1, 1)) + Copy(Result, 2, MaxInt);
end;

function TRecebimento.DadosBancarios: string;
begin
  Result := Juntar([TedBanco,
    IfThenStr(TedAgencia <> '', 'Ag. ' + TedAgencia, ''),
    IfThenStr(TedConta <> '', 'Conta ' + LowerCase(TedTipoConta) + ' ' + TedConta, '')], ' · ');
end;

function CarregarRecebimento: TRecebimento;
var
  Q: TFDQuery;
begin
  Result := Default(TRecebimento);
  Result.PixTipo := TIPOS_CHAVE_PIX[0];
  Result.TedTipoConta := TIPOS_CONTA[0];
  Result.CreditoParcelas := 1;
  Result.CreditoSemJuros := 1;
  Result.BoletoVencimento := 3;
  Result.MpTaxa := MP_TAXA_PADRAO;
  Q := Banco.Abrir('SELECT * FROM recebimento WHERE id = 1');
  try
    if Q.IsEmpty then
      Exit;
    Result.PixAtivo := VInt(Q.FieldByName('pix_ativo').Value) = 1;
    Result.PixTipo := VStr(Q.FieldByName('pix_tipo').Value);
    if Result.PixTipo = '' then
      Result.PixTipo := TIPOS_CHAVE_PIX[0];
    Result.PixChave := VStr(Q.FieldByName('pix_chave').Value);
    Result.PixNome := VStr(Q.FieldByName('pix_nome').Value);
    Result.PixCidade := VStr(Q.FieldByName('pix_cidade').Value);
    Result.PixQRCode := VInt(Q.FieldByName('pix_qrcode').Value) = 1;
    Result.TedAtivo := VInt(Q.FieldByName('ted_ativo').Value) = 1;
    Result.TedBanco := VStr(Q.FieldByName('ted_banco').Value);
    Result.TedAgencia := VStr(Q.FieldByName('ted_agencia').Value);
    Result.TedConta := VStr(Q.FieldByName('ted_conta').Value);
    Result.TedTipoConta := VStr(Q.FieldByName('ted_tipo_conta').Value);
    if Result.TedTipoConta = '' then
      Result.TedTipoConta := TIPOS_CONTA[0];
    Result.TedTitular := VStr(Q.FieldByName('ted_titular').Value);
    Result.TedDocumento := VStr(Q.FieldByName('ted_documento').Value);
    Result.CreditoAtivo := VInt(Q.FieldByName('credito_ativo').Value) = 1;
    Result.CreditoTaxa := VNum(Q.FieldByName('credito_taxa').Value);
    Result.CreditoParcelas := Max(1, VInt(Q.FieldByName('credito_parcelas').Value));
    Result.CreditoSemJuros := Max(1, VInt(Q.FieldByName('credito_sem_juros').Value));
    Result.CreditoLink := VStr(Q.FieldByName('credito_link').Value);
    Result.DebitoAtivo := VInt(Q.FieldByName('debito_ativo').Value) = 1;
    Result.DebitoTaxa := VNum(Q.FieldByName('debito_taxa').Value);
    Result.DinheiroAtivo := VInt(Q.FieldByName('dinheiro_ativo').Value) = 1;
    Result.BoletoAtivo := VInt(Q.FieldByName('boleto_ativo').Value) = 1;
    Result.BoletoProvedor := VStr(Q.FieldByName('boleto_provedor').Value);
    Result.BoletoTaxa := VNum(Q.FieldByName('boleto_taxa').Value);
    Result.BoletoVencimento := VInt(Q.FieldByName('boleto_vencimento').Value);
    Result.BoletoMulta := VNum(Q.FieldByName('boleto_multa').Value);
    Result.BoletoJuros := VNum(Q.FieldByName('boleto_juros').Value);
    Result.BoletoInstrucoes := VStr(Q.FieldByName('boleto_instrucoes').Value);
    Result.BoletoLink := VStr(Q.FieldByName('boleto_link').Value);
    Result.SinalPct := VNum(Q.FieldByName('sinal_pct').Value);
    Result.MpAtivo := VInt(Q.FieldByName('mp_ativo').Value) = 1;
    Result.MpToken := DesprotegerTexto(VStr(Q.FieldByName('mp_token').Value));
    Result.MpConta := VStr(Q.FieldByName('mp_conta').Value);
    Result.MpTaxa := VNum(Q.FieldByName('mp_taxa').Value);
  finally
    Q.Free;
  end;
end;

procedure SalvarRecebimento(const R: TRecebimento);
begin
  Banco.Exec('UPDATE recebimento SET pix_ativo = :a1, pix_tipo = :a2, pix_chave = :a3, pix_nome = :a4, ' +
    'pix_cidade = :a5, pix_qrcode = :a6, ted_ativo = :b1, ted_banco = :b2, ted_agencia = :b3, ' +
    'ted_conta = :b4, ted_tipo_conta = :b5, ted_titular = :b6, ted_documento = :b7, ' +
    'credito_ativo = :c1, credito_taxa = :c2, credito_parcelas = :c3, credito_sem_juros = :c4, ' +
    'credito_link = :c5, debito_ativo = :d1, debito_taxa = :d2, dinheiro_ativo = :d3, ' +
    'boleto_ativo = :e1, boleto_provedor = :e2, boleto_taxa = :e3, boleto_vencimento = :e4, ' +
    'boleto_multa = :e5, boleto_juros = :e6, boleto_instrucoes = :e7, boleto_link = :e8, ' +
    'sinal_pct = :f1 WHERE id = 1',
    [Ord(R.PixAtivo), R.PixTipo, Trim(R.PixChave), Trim(R.PixNome), Trim(R.PixCidade), Ord(R.PixQRCode),
     Ord(R.TedAtivo), Trim(R.TedBanco), Trim(R.TedAgencia), Trim(R.TedConta), R.TedTipoConta,
     Trim(R.TedTitular), Trim(R.TedDocumento),
     Ord(R.CreditoAtivo), R.CreditoTaxa, R.CreditoParcelas, R.CreditoSemJuros, Trim(R.CreditoLink),
     Ord(R.DebitoAtivo), R.DebitoTaxa, Ord(R.DinheiroAtivo),
     Ord(R.BoletoAtivo), R.BoletoProvedor, R.BoletoTaxa, R.BoletoVencimento, R.BoletoMulta,
     R.BoletoJuros, R.BoletoInstrucoes, Trim(R.BoletoLink),
     R.SinalPct]);
  Banco.Exec('UPDATE recebimento SET mp_ativo = :a, mp_token = :b, mp_conta = :c, mp_taxa = :d WHERE id = 1',
    [Ord(R.MpAtivo), ProtegerTexto(Trim(R.MpToken)), Trim(R.MpConta), R.MpTaxa]);
  // Mantém a coluna antiga em sincronia (versões anteriores liam daqui)
  Banco.Exec('UPDATE empresa SET chave_pix = :c WHERE id = 1', [Trim(R.PixChave)]);
end;

function ValorACobrar(const D: TDocumento; const R: TRecebimento; out Descricao: string): Double;
var
  Saldo: Double;
begin
  Saldo := Arredondar2(Max(D.Total - D.ValorPago, 0));
  if (R.SinalPct > 0) and (R.SinalPct < 100) and (D.ValorPago <= 0.005) and (Saldo > 0) then
  begin
    Result := Arredondar2(D.Total * R.SinalPct / 100);
    Descricao := Format('Entrada de %s para iniciar a produção', [FmtPct(R.SinalPct)]);
  end
  else
  begin
    Result := Saldo;
    if D.ValorPago > 0.005 then
      Descricao := 'Saldo a pagar'
    else
      Descricao := 'Valor total';
  end;
end;

function PixDoDocumento(const D: TDocumento; const R: TRecebimento; Valor: Double): string;
var
  Cidade: string;
begin
  Cidade := R.PixCidade;
  if Trim(Cidade) = '' then
    Cidade := VStr(Banco.Escalar('SELECT cidade FROM empresa WHERE id = 1'));
  Result := GerarPixCopiaECola(R.ChavePixNormalizada, R.PixNome, Cidade, Valor,
    StringReplace(D.Codigo, '-', '', [rfReplaceAll]));
end;

end.
