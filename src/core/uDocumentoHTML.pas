unit uDocumentoHTML;

{ Geração do documento do orçamento/pedido para o cliente (HTML pronto
  para imprimir ou salvar em PDF pelo navegador) e mensagem de WhatsApp. }

interface

function GerarDocumentoHTML(ADocId: Integer): string;
procedure AbrirDocumento(ADocId: Integer);
function TextoWhatsApp(ADocId: Integer): string;
procedure EnviarWhatsApp(ADocId: Integer);

var
  { Motivo da última vez em que o Pix do Mercado Pago não pôde ser gerado
    e o documento saiu com o Pix da chave (sem baixa automática) }
  UltimaFalhaPix: string;

implementation

uses
  System.SysUtils, System.Classes, System.IOUtils, System.NetEncoding, System.Math, System.StrUtils,
  Vcl.Clipbrd, Vcl.Forms, Vcl.Controls, Data.DB, FireDAC.Comp.Client, uUtil, uBanco, uServicos, uCalculo,
  uRecebimento, uPix, uQRCode, uCobranca;

procedure AvisarFalhaPix;
begin
  if UltimaFalhaPix <> '' then
    MsgAviso('Não foi possível gerar o Pix pelo Mercado Pago:' + sLineBreak + UltimaFalhaPix + sLineBreak +
      sLineBreak + 'O documento saiu com o Pix da sua chave. Este pagamento não terá baixa ' +
      'automática: confira no banco e lance o valor recebido no pedido.');
  UltimaFalhaPix := '';
end;

type
  TEmpresa = record
    Nome, Razao, Cnpj, Telefone, Whatsapp, Email, Instagram, Site, Endereco, Logo, Pix: string;
  end;

  TClienteDoc = record
    Nome, Documento, Telefone, Email, Endereco: string;
  end;

function H(const S: string): string;
begin
  Result := S;
  Result := StringReplace(Result, '&', '&amp;', [rfReplaceAll]);
  Result := StringReplace(Result, '<', '&lt;', [rfReplaceAll]);
  Result := StringReplace(Result, '>', '&gt;', [rfReplaceAll]);
  Result := StringReplace(Result, '"', '&quot;', [rfReplaceAll]);
  Result := StringReplace(Result, sLineBreak, '<br>', [rfReplaceAll]);
  Result := StringReplace(Result, #10, '<br>', [rfReplaceAll]);
end;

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

function CarregarEmpresa: TEmpresa;
var
  Q: TFDQuery;
begin
  Result := Default(TEmpresa);
  Q := Banco.Abrir('SELECT * FROM empresa WHERE id = 1');
  try
    if Q.IsEmpty then
      Exit;
    Result.Nome := Q.FieldByName('nome_fantasia').AsString;
    Result.Razao := Q.FieldByName('razao_social').AsString;
    Result.Cnpj := Q.FieldByName('cnpj').AsString;
    Result.Telefone := Q.FieldByName('telefone').AsString;
    Result.Whatsapp := Q.FieldByName('whatsapp').AsString;
    Result.Email := Q.FieldByName('email').AsString;
    Result.Instagram := Q.FieldByName('instagram').AsString;
    Result.Site := Q.FieldByName('site').AsString;
    Result.Logo := Q.FieldByName('logo').AsString;
    Result.Pix := Q.FieldByName('chave_pix').AsString;
    Result.Endereco := Juntar([
      Juntar([Q.FieldByName('rua').AsString, Q.FieldByName('numero').AsString], ', '),
      Q.FieldByName('bairro').AsString,
      Juntar([Q.FieldByName('cidade').AsString, Q.FieldByName('uf').AsString], '/'),
      Q.FieldByName('cep').AsString], ' · ');
  finally
    Q.Free;
  end;
end;

function CarregarCliente(AId: Integer): TClienteDoc;
var
  Q: TFDQuery;
begin
  Result := Default(TClienteDoc);
  Q := Banco.Abrir('SELECT * FROM cliente WHERE id = :id', [AId]);
  try
    if Q.IsEmpty then
      Exit;
    Result.Nome := Q.FieldByName('nome').AsString;
    Result.Documento := Q.FieldByName('documento').AsString;
    Result.Telefone := Q.FieldByName('telefone').AsString;
    Result.Email := Q.FieldByName('email').AsString;
    Result.Endereco := Juntar([
      Juntar([Q.FieldByName('rua').AsString, Q.FieldByName('numero').AsString], ', '),
      Q.FieldByName('bairro').AsString,
      Juntar([Q.FieldByName('cidade').AsString, Q.FieldByName('uf').AsString], '/'),
      Q.FieldByName('cep').AsString], ' · ');
  finally
    Q.Free;
  end;
end;

function LogoDataUri(const Caminho: string): string;
var
  Ext, Mime: string;
  Enc: TBase64Encoding;
begin
  Result := '';
  if (Caminho = '') or not FileExists(Caminho) then
    Exit;
  Ext := LowerCase(ExtractFileExt(Caminho));
  if (Ext = '.jpg') or (Ext = '.jpeg') then
    Mime := 'image/jpeg'
  else if Ext = '.png' then
    Mime := 'image/png'
  else if Ext = '.gif' then
    Mime := 'image/gif'
  else if Ext = '.bmp' then
    Mime := 'image/bmp'
  else if Ext = '.svg' then
    Mime := 'image/svg+xml'
  else
    Exit;
  Enc := TBase64Encoding.Create(0);
  try
    Result := 'data:' + Mime + ';base64,' + Enc.EncodeBytesToString(TFile.ReadAllBytes(Caminho));
  finally
    Enc.Free;
  end;
end;

const
  CSS =
    '*{box-sizing:border-box;margin:0;padding:0}' +
    'body{font-family:"Segoe UI",Inter,Arial,sans-serif;color:#101828;background:#eef0f4;font-size:13px;line-height:1.45}' +
    '.page{width:210mm;min-height:297mm;margin:24px auto;background:#fff;padding:18mm 16mm 14mm;box-shadow:0 8px 30px rgba(16,24,40,.12);position:relative}' +
    '.top{display:flex;justify-content:space-between;align-items:flex-start;gap:24px;padding-bottom:18px;border-bottom:3px solid #4f46e5}' +
    '.brand{display:flex;gap:14px;align-items:center}.brand img{max-height:64px;max-width:160px;object-fit:contain}' +
    '.brand h1{font-size:20px;letter-spacing:-.3px}.muted{color:#667085}.small{font-size:11.5px}' +
    '.doc{text-align:right}.doc .tipo{font-size:11px;font-weight:700;letter-spacing:2px;color:#4f46e5}' +
    '.doc .num{font-size:24px;font-weight:700;letter-spacing:-.5px}' +
    '.pill{display:inline-block;margin-top:6px;padding:3px 10px;border-radius:999px;background:#eef2ff;color:#4338ca;font-weight:600;font-size:11px}' +
    '.grid{display:grid;grid-template-columns:1.4fr 1fr;gap:16px;margin:20px 0}' +
    '.box{border:1px solid #e4e7ec;border-radius:10px;padding:12px 14px}' +
    '.box h3{font-size:10.5px;letter-spacing:1.2px;text-transform:uppercase;color:#667085;margin-bottom:6px}' +
    '.box .nome{font-weight:700;font-size:14px}' +
    '.kv{display:flex;justify-content:space-between;padding:2px 0}.kv span:first-child{color:#667085}' +
    'table{width:100%;border-collapse:collapse;margin-top:6px}' +
    'thead th{background:#f9fafb;color:#667085;font-size:10.5px;letter-spacing:1px;text-transform:uppercase;text-align:left;padding:9px 10px;border-bottom:1px solid #e4e7ec}' +
    'tbody td{padding:10px;border-bottom:1px solid #f0f2f5;vertical-align:top}' +
    '.r{text-align:right}.c{text-align:center}.item{font-weight:600}' +
    '.tot{display:flex;justify-content:flex-end;margin-top:14px}.tot .box{width:300px}' +
    '.tot .total{display:flex;justify-content:space-between;align-items:baseline;border-top:1px solid #e4e7ec;margin-top:8px;padding-top:8px}' +
    '.tot .total b{font-size:22px;color:#4f46e5}' +
    '.info{display:grid;grid-template-columns:1fr 1fr;gap:16px;margin-top:20px}' +
    '.foot{margin-top:40px;display:flex;justify-content:space-between;align-items:flex-end;gap:24px}' +
    '.ass{width:260px;border-top:1px solid #98a2b3;padding-top:6px;text-align:center;color:#667085;font-size:11.5px}' +
    '.bar{position:sticky;top:0;background:#101828;color:#fff;padding:10px 16px;display:flex;justify-content:center;gap:12px;z-index:9}' +
    '.bar button{background:#4f46e5;color:#fff;border:0;border-radius:8px;padding:9px 18px;font-weight:600;font-size:13px;cursor:pointer}' +
    '.bar span{align-self:center;color:#cbd5e1;font-size:12px}' +
    '.pay{margin-top:18px;border:1px solid #c7d2fe;background:#fafaff;border-radius:10px;padding:14px 16px;display:flex;gap:18px;align-items:flex-start;page-break-inside:avoid}' +
    '.pay h3{font-size:10.5px;letter-spacing:1.2px;text-transform:uppercase;color:#4f46e5;margin-bottom:6px}' +
    '.pay .qr{width:148px;height:148px;flex:none;border:1px solid #e4e7ec;border-radius:8px;padding:4px;background:#fff}' +
    '.pay .qr svg{width:100%;height:100%;display:block}.pay .det{flex:1;min-width:0}' +
    '.pay .valor{font-size:18px;font-weight:700;color:#101828}.pay .lin{padding:1px 0}' +
    '.pay .code{font-family:Consolas,monospace;font-size:9.5px;word-break:break-all;background:#fff;border:1px dashed #c7d2fe;border-radius:6px;padding:6px 8px;margin-top:6px}' +
    '.pay a{color:#4f46e5;font-weight:600;word-break:break-all}.pay .aceitas{margin-top:8px;color:#667085;font-size:11.5px}' +
    '@page{size:A4;margin:0}@media print{body{background:#fff}.page{margin:0;box-shadow:none;width:auto;min-height:auto}.bar{display:none}}';

function TextoParcelamento(const R: TRecebimento): string;
begin
  if R.CreditoParcelas <= 1 then
    Result := 'Cartão de crédito à vista'
  else if R.CreditoSemJuros >= R.CreditoParcelas then
    Result := Format('Cartão de crédito em até %dx sem juros', [R.CreditoParcelas])
  else if R.CreditoSemJuros > 1 then
    Result := Format('Cartão de crédito em até %dx (sem juros até %dx)', [R.CreditoParcelas, R.CreditoSemJuros])
  else
    Result := Format('Cartão de crédito em até %dx', [R.CreditoParcelas]);
end;

function TextoBoleto(const R: TRecebimento): string;
begin
  Result := Format('Boleto bancário com vencimento em %d dia(s)', [Max(R.BoletoVencimento, 1)]);
  if (R.BoletoMulta > 0) or (R.BoletoJuros > 0) then
    Result := Result + Format('. Após o vencimento: multa de %s e juros de %s ao mês',
      [FmtPct(R.BoletoMulta), FmtPct(R.BoletoJuros)]);
end;

{ Bloco "Como pagar" do documento, conforme a forma de pagamento escolhida }
function HtmlPagamento(const D: TDocumento; const R: TRecebimento): string;
var
  SB: TStringBuilder;
  Valor: Double;
  Desc, Forma, Aceitas: string;
  Pix: TPixGerado;
  TemPix: Boolean;
begin
  Result := '';
  if D.Total - D.ValorPago <= 0.005 then
    Exit;
  Valor := ValorACobrar(D, R, Desc);
  Forma := D.FormaPagamento;
  TemPix := False;
  if (Forma = FORMA_PIX) and R.PixDisponivel then
  begin
    Pix := GerarPix(D, R, Valor);
    TemPix := Pix.Codigo <> '';
    if Pix.Falha <> '' then
      UltimaFalhaPix := Pix.Falha;
  end;
  Aceitas := R.FormasAceitas;

  SB := TStringBuilder.Create;
  try
    SB.Append('<div class="pay">');
    if TemPix and R.PixQRCode then
      SB.Append('<div class="qr">' + QRCodeSVG(GerarQRCode(Pix.Codigo), 2) + '</div>');
    SB.Append('<div class="det"><h3>Como pagar</h3>');
    SB.Append('<div class="muted small">' + H(Desc) + '</div><div class="valor">' + FmtMoeda(Valor) + '</div>');

    if TemPix then
    begin
      if Pix.Automatico then
        // Pix do Mercado Pago: o cliente paga pelo QR/código, sem digitar chave
        SB.Append('<div class="lin" style="margin-top:6px"><b>Pix</b> · pagamento confirmado ' +
          'automaticamente</div>')
      else
      begin
        SB.Append('<div class="lin" style="margin-top:6px"><b>Pix</b> · chave (' + H(R.PixTipo) + '): <b>' +
          H(R.ChavePixNormalizada) + '</b></div>');
        if R.PixNome <> '' then
          SB.Append('<div class="lin muted small">Favorecido: ' + H(R.PixNome) + '</div>');
      end;
      SB.Append('<div class="muted small" style="margin-top:6px">Pix copia e cola' +
        IfThen(R.PixQRCode, ' (ou aponte a câmera do app do banco para o QR Code)', '') + ':</div>');
      SB.Append('<div class="code">' + H(Pix.Codigo) + '</div>');
    end
    else if (Forma = FORMA_TRANSFERENCIA) and R.TransferenciaConfigurada then
    begin
      SB.Append('<div class="lin" style="margin-top:6px"><b>Transferência bancária</b></div>');
      SB.Append('<div class="lin">' + H(R.DadosBancarios) + '</div>');
      SB.Append('<div class="lin">Titular: <b>' + H(R.TedTitular) + '</b>' +
        IfThen(R.TedDocumento <> '', ' · CPF/CNPJ ' + H(R.TedDocumento), '') + '</div>');
      if R.PixConfigurado then
        SB.Append('<div class="lin muted small">Também aceitamos Pix: ' + H(R.ChavePixNormalizada) + '</div>');
    end
    else if Forma = FORMA_CREDITO then
    begin
      SB.Append('<div class="lin" style="margin-top:6px"><b>' + H(TextoParcelamento(R)) + '</b></div>');
      if R.CreditoLink <> '' then
        SB.Append('<div class="lin">Pague online: <a href="' + H(R.CreditoLink) + '">' + H(R.CreditoLink) + '</a></div>');
    end
    else if Forma = FORMA_DEBITO then
      SB.Append('<div class="lin" style="margin-top:6px"><b>Cartão de débito</b> na entrega ou retirada</div>')
    else if Forma = FORMA_BOLETO then
    begin
      SB.Append('<div class="lin" style="margin-top:6px"><b>' + H(TextoBoleto(R)) + '</b></div>');
      if R.BoletoInstrucoes <> '' then
        SB.Append('<div class="lin muted small">' + H(R.BoletoInstrucoes) + '</div>');
      if R.BoletoLink <> '' then
        SB.Append('<div class="lin">Boleto / pagamento online: <a href="' + H(R.BoletoLink) + '">' +
          H(R.BoletoLink) + '</a></div>')
      else
        SB.Append('<div class="lin muted small">O boleto será enviado separadamente após a confirmação.</div>');
    end
    else if Forma = FORMA_DINHEIRO then
      SB.Append('<div class="lin" style="margin-top:6px"><b>Dinheiro</b> na entrega ou retirada</div>');

    if (R.SinalPct > 0) and (R.SinalPct < 100) and (D.ValorPago <= 0.005) then
      SB.Append('<div class="lin muted small" style="margin-top:4px">Entrada de ' + FmtPct(R.SinalPct) +
        ' para iniciar a produção; restante (' + FmtMoeda(Arredondar2(D.Total - Valor)) + ') na entrega.</div>');
    if Aceitas <> '' then
      SB.Append('<div class="aceitas">Formas aceitas: ' + H(Aceitas) + '</div>');
    SB.Append('</div></div>');
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

{ Linhas de pagamento da mensagem de WhatsApp }
procedure LinhasPagamento(L: TStrings; const D: TDocumento; const R: TRecebimento);
var
  Valor: Double;
  Desc, Forma: string;
  Pix: TPixGerado;
begin
  if D.Total - D.ValorPago <= 0.005 then
    Exit;
  Valor := ValorACobrar(D, R, Desc);
  Forma := D.FormaPagamento;
  if (R.SinalPct > 0) and (R.SinalPct < 100) and (D.ValorPago <= 0.005) then
    L.Add(Format('Entrada de %s (%s) para iniciar a produção; restante na entrega.',
      [FmtPct(R.SinalPct), FmtMoeda(Valor)]));

  Pix := Default(TPixGerado);
  if (Forma = FORMA_PIX) and R.PixDisponivel then
  begin
    Pix := GerarPix(D, R, Valor);
    if Pix.Falha <> '' then
      UltimaFalhaPix := Pix.Falha;
  end;

  if Pix.Codigo <> '' then
  begin
    L.Add('');
    L.Add('*Pague com Pix* — ' + FmtMoeda(Valor));
    if Pix.Automatico then
      L.Add('Copie o código abaixo e cole no app do seu banco (Pix › Copia e cola). ' +
        'A confirmação chega para mim automaticamente.')
    else
    begin
      L.Add('Chave (' + R.PixTipo + '): ' + R.ChavePixNormalizada);
      if R.PixNome <> '' then
        L.Add('Favorecido: ' + R.PixNome);
    end;
    L.Add('');
    L.Add('Pix copia e cola:');
    L.Add(Pix.Codigo);
  end
  else if (Forma = FORMA_TRANSFERENCIA) and R.TransferenciaConfigurada then
  begin
    L.Add('');
    L.Add('*Dados para transferência*');
    L.Add(R.DadosBancarios);
    L.Add('Titular: ' + R.TedTitular + IfThen(R.TedDocumento <> '', ' · CPF/CNPJ ' + R.TedDocumento, ''));
  end
  else if Forma = FORMA_CREDITO then
  begin
    L.Add(TextoParcelamento(R) + '.');
    if R.CreditoLink <> '' then
      L.Add('Link para pagamento: ' + R.CreditoLink);
  end
  else if Forma = FORMA_BOLETO then
  begin
    L.Add(TextoBoleto(R) + '.');
    if R.BoletoLink <> '' then
      L.Add('Boleto / pagamento: ' + R.BoletoLink);
  end;
end;

function GerarDocumentoHTML(ADocId: Integer): string;
var
  D: TDocumento;
  E: TEmpresa;
  C: TClienteDoc;
  SB: TStringBuilder;
  Rec: TRecebimento;
  It: TItemDoc;
  R: TResultadoCusto;
  Logo, TipoNome, DataLabel, Nome, Detalhe: string;
  N: Integer;
  Termos: string;
begin
  D := CarregarDocumento(ADocId);
  E := CarregarEmpresa;
  C := CarregarCliente(D.ClienteId);
  Termos := Banco.Config.Termos;
  Rec := CarregarRecebimento;
  Logo := LogoDataUri(E.Logo);
  if D.Tipo = TIPO_PEDIDO then
  begin
    TipoNome := 'PEDIDO';
    DataLabel := 'Previsão de entrega';
  end
  else
  begin
    TipoNome := 'ORÇAMENTO';
    DataLabel := 'Válido até';
  end;

  SB := TStringBuilder.Create;
  try
    SB.Append('<!doctype html><html lang="pt-BR"><head><meta charset="utf-8">');
    SB.Append('<meta name="viewport" content="width=device-width,initial-scale=1">');
    SB.Append('<title>' + H(TipoNome + ' ' + D.Codigo + ' - ' + C.Nome) + '</title>');
    SB.Append('<style>' + CSS + '</style></head><body>');
    SB.Append('<div class="bar"><span>Use "Salvar como PDF" na janela de impressão para enviar ao cliente.</span>');
    SB.Append('<button onclick="window.print()">Imprimir / Salvar PDF</button></div>');
    SB.Append('<div class="page">');

    // Cabeçalho
    SB.Append('<div class="top"><div class="brand">');
    if Logo <> '' then
      SB.Append('<img src="' + Logo + '" alt="">');
    SB.Append('<div><h1>' + H(E.Nome) + '</h1>');
    if E.Razao <> '' then
      SB.Append('<div class="muted small">' + H(Juntar([E.Razao, E.Cnpj], ' · CNPJ ')) + '</div>')
    else if E.Cnpj <> '' then
      SB.Append('<div class="muted small">CNPJ ' + H(E.Cnpj) + '</div>');
    SB.Append('<div class="muted small">' + H(Juntar([E.Whatsapp, E.Telefone, E.Email], ' · ')) + '</div>');
    SB.Append('<div class="muted small">' + H(Juntar([E.Instagram, E.Site], ' · ')) + '</div>');
    if E.Endereco <> '' then
      SB.Append('<div class="muted small">' + H(E.Endereco) + '</div>');
    SB.Append('</div></div>');
    SB.Append('<div class="doc"><div class="tipo">' + TipoNome + '</div><div class="num">' + H(D.Codigo) + '</div>');
    SB.Append('<div class="muted small">Emitido em ' + FmtData(D.DataEmissao) + '</div>');
    SB.Append('<div class="pill">' + H(D.Status) + '</div></div></div>');

    // Cliente e condições
    SB.Append('<div class="grid"><div class="box"><h3>Cliente</h3><div class="nome">' + H(C.Nome) + '</div>');
    if C.Documento <> '' then
      SB.Append('<div class="muted">' + H(C.Documento) + '</div>');
    SB.Append('<div class="muted">' + H(Juntar([C.Telefone, C.Email], ' · ')) + '</div>');
    if C.Endereco <> '' then
      SB.Append('<div class="muted">' + H(C.Endereco) + '</div>');
    SB.Append('</div><div class="box"><h3>Condições</h3>');
    SB.Append('<div class="kv"><span>Emissão</span><b>' + FmtData(D.DataEmissao) + '</b></div>');
    if D.Tipo = TIPO_PEDIDO then
      SB.Append('<div class="kv"><span>' + DataLabel + '</span><b>' + FmtData(D.DataEntrega) + '</b></div>')
    else
      SB.Append('<div class="kv"><span>' + DataLabel + '</span><b>' + FmtData(D.DataValidade) + '</b></div>');
    SB.Append('<div class="kv"><span>Pagamento</span><b>' + H(D.FormaPagamento) + '</b></div>');
    SB.Append('</div></div>');

    // Itens
    SB.Append('<table><thead><tr><th style="width:36px">#</th><th>Descrição</th>' +
      '<th class="c" style="width:60px">Qtd</th><th class="r" style="width:110px">Unitário</th>' +
      '<th class="r" style="width:120px">Total</th></tr></thead><tbody>');
    N := 0;
    for It in D.Itens do
    begin
      Inc(N);
      R := It.Resultado;
      Nome := H(It.Descricao);
      Detalhe := Juntar([It.MaterialNome,
        IfThen(It.P.PesoG > 0, FmtPeso(It.P.PesoG), '')], ' · ');
      SB.Append('<tr><td class="muted">' + IntToStr(N) + '</td><td><div class="item">' + Nome + '</div>');
      if Detalhe <> '' then
        SB.Append('<div class="muted small">' + H(Detalhe) + '</div>');
      SB.Append('</td><td class="c">' + FormatFloat('0.##', It.P.Quantidade) + '</td>');
      SB.Append('<td class="r">' + FmtMoeda(R.PrecoUnit) + '</td><td class="r"><b>' + FmtMoeda(R.PrecoTotal) + '</b></td></tr>');
    end;
    SB.Append('</tbody></table>');

    // Totais
    SB.Append('<div class="tot"><div class="box">');
    SB.Append('<div class="kv"><span>Subtotal</span><span>' + FmtMoeda(D.Subtotal) + '</span></div>');
    if D.Desconto > 0 then
      SB.Append('<div class="kv"><span>Desconto</span><span>- ' + FmtMoeda(D.Desconto) + '</span></div>');
    if D.Embalagem > 0 then
      SB.Append('<div class="kv"><span>Embalagem</span><span>' + FmtMoeda(D.Embalagem) + '</span></div>');
    if D.Frete > 0 then
      SB.Append('<div class="kv"><span>Frete</span><span>' + FmtMoeda(D.Frete) + '</span></div>');
    SB.Append('<div class="total"><span>Total</span><b>' + FmtMoeda(D.Total) + '</b></div>');
    if (D.Tipo = TIPO_PEDIDO) and (D.ValorPago > 0) then
    begin
      SB.Append('<div class="kv"><span>Valor recebido</span><span>' + FmtMoeda(D.ValorPago) + '</span></div>');
      SB.Append('<div class="kv"><span>Saldo a pagar</span><b>' + FmtMoeda(Max(D.Total - D.ValorPago, 0)) + '</b></div>');
    end;
    SB.Append('</div></div>');

    // Como pagar (Pix com QR Code, transferência, cartão, boleto...)
    SB.Append(HtmlPagamento(D, Rec));

    // Observações
    if Trim(D.Observacao) <> '' then
      SB.Append('<div class="box" style="margin-top:16px"><h3>Observações</h3><div>' + H(D.Observacao) + '</div></div>');

    SB.Append('<div class="foot"><div class="muted small" style="max-width:420px">' + H(Termos) + '</div>');
    SB.Append('<div class="ass">' + H(C.Nome) + '<br>De acordo</div></div>');
    SB.Append('</div></body></html>');

    Result := TPath.Combine(PastaDocumentos, Format('%s - %s.html',
      [D.Codigo, StringReplace(StringReplace(C.Nome, '/', '-', [rfReplaceAll]), '\', '-', [rfReplaceAll])]));
    TFile.WriteAllText(Result, SB.ToString, TEncoding.UTF8);
  finally
    SB.Free;
  end;
end;

procedure AbrirDocumento(ADocId: Integer);
var
  Arq: string;
begin
  UltimaFalhaPix := '';
  // Com Mercado Pago a cobrança é criada na internet: pode levar um instante
  Screen.Cursor := crHourGlass;
  try
    Arq := GerarDocumentoHTML(ADocId);
  finally
    Screen.Cursor := crDefault;
  end;
  AbrirArquivo(Arq);
  AvisarFalhaPix;
end;

function TextoWhatsApp(ADocId: Integer): string;
var
  D: TDocumento;
  E: TEmpresa;
  C: TClienteDoc;
  It: TItemDoc;
  L: TStringList;
  PrimeiroNome: string;
begin
  D := CarregarDocumento(ADocId);
  E := CarregarEmpresa;
  C := CarregarCliente(D.ClienteId);
  PrimeiroNome := Trim(C.Nome);
  if Pos(' ', PrimeiroNome) > 0 then
    PrimeiroNome := Copy(PrimeiroNome, 1, Pos(' ', PrimeiroNome) - 1);
  L := TStringList.Create;
  try
    L.Add('Olá, ' + PrimeiroNome + '! Tudo bem?');
    L.Add('');
    if D.Tipo = TIPO_PEDIDO then
      L.Add('Segue o resumo do seu *pedido ' + D.Codigo + '*:')
    else
      L.Add('Segue o seu *orçamento ' + D.Codigo + '*:');
    L.Add('');
    for It in D.Itens do
      L.Add(Format('• %s x %s — %s', [FormatFloat('0.##', It.P.Quantidade), It.Descricao, FmtMoeda(It.Total)]));
    L.Add('');
    if D.Desconto > 0 then
      L.Add('Desconto: - ' + FmtMoeda(D.Desconto));
    if D.Frete > 0 then
      L.Add('Frete: ' + FmtMoeda(D.Frete));
    if D.Embalagem > 0 then
      L.Add('Embalagem: ' + FmtMoeda(D.Embalagem));
    L.Add('*Total: ' + FmtMoeda(D.Total) + '*');
    L.Add('Pagamento: ' + D.FormaPagamento);
    if D.Tipo = TIPO_PEDIDO then
    begin
      if D.DataEntrega > 0 then
        L.Add('Previsão de entrega: ' + FmtData(D.DataEntrega));
      if D.ValorPago > 0 then
        L.Add('Recebido: ' + FmtMoeda(D.ValorPago) + ' · Saldo: ' + FmtMoeda(Max(D.Total - D.ValorPago, 0)));
    end
    else if D.DataValidade > 0 then
      L.Add('Válido até: ' + FmtData(D.DataValidade));
    LinhasPagamento(L, D, CarregarRecebimento);
    L.Add('');
    L.Add('Qualquer dúvida estou à disposição!');
    if E.Nome <> '' then
      L.Add(E.Nome);
    Result := TrimRight(L.Text);
  finally
    L.Free;
  end;
end;

function CodificarURL(const S: string): string;
var
  B: TBytes;
  I: Integer;
begin
  Result := '';
  B := TEncoding.UTF8.GetBytes(S);
  for I := 0 to High(B) do
    if CharInSet(Char(B[I]), ['A'..'Z', 'a'..'z', '0'..'9', '-', '_', '.', '~']) then
      Result := Result + Char(B[I])
    else
      Result := Result + '%' + IntToHex(B[I], 2);
end;

procedure EnviarWhatsApp(ADocId: Integer);
var
  Texto, Fone: string;
  D: TDocumento;
begin
  UltimaFalhaPix := '';
  Screen.Cursor := crHourGlass;
  try
    Texto := TextoWhatsApp(ADocId);
  finally
    Screen.Cursor := crDefault;
  end;
  AvisarFalhaPix;
  Clipboard.AsText := Texto;
  D := CarregarDocumento(ADocId);
  Fone := SomenteDigitos(VStr(Banco.Escalar('SELECT telefone FROM cliente WHERE id = :id', [D.ClienteId])));
  if (Length(Fone) = 10) or (Length(Fone) = 11) then
    Fone := '55' + Fone;
  if Fone <> '' then
    AbrirArquivo('https://wa.me/' + Fone + '?text=' + CodificarURL(Texto))
  else
    MsgInfo('O cliente não tem telefone cadastrado.' + sLineBreak +
      'A mensagem foi copiada — cole no WhatsApp (Ctrl+V).');
end;

end.
