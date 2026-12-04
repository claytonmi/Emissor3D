unit uMercadoPago;

{ Cliente mínimo da API do Mercado Pago para cobranças Pix: cria o
  pagamento (QR Code e copia e cola), consulta a situação e valida o
  Access Token. As chamadas são síncronas: quem puder roda em segundo plano.

  Também guarda o token protegido pelo Windows (DPAPI): só o mesmo usuário
  do Windows, no mesmo computador, consegue ler. }

interface

uses
  System.SysUtils;

const
  MP_URL_PAINEL = 'https://www.mercadopago.com.br/developers/panel/app';
  MP_TAXA_PADRAO = 0.99;

type
  TPagamentoMP = record
    Id: string;
    Status: string;        // pending, approved, cancelled, rejected, refunded, charged_back...
    StatusDetalhe: string;
    Valor: Double;
    CopiaECola: string;
    Expira: TDateTime;
    Aprovado: TDateTime;
  end;

  EMercadoPago = class(Exception);

{ Endereço da API (EMISSOR3D_MP_API permite testar com um servidor simulado) }
function MpBaseUrl: string;
{ Valida o token e devolve a identificação da conta (apelido · e-mail) }
function MpConta(const Token: string): string;
function MpCriarPix(const Token, Descricao, Referencia, EmailPagador: string; Valor: Double;
  Expira: TDateTime): TPagamentoMP;
function MpConsultar(const Token, Id: string): TPagamentoMP;

function ProtegerTexto(const S: string): string;
function DesprotegerTexto(const S: string): string;

implementation

uses
  Winapi.Windows, System.Classes, System.JSON, System.DateUtils, System.NetEncoding, System.TimeSpan,
  System.Generics.Collections, System.NetConsts, System.Net.HttpClient, System.Net.URLClient,
  System.RegularExpressions;

function MpBaseUrl: string;
begin
  Result := GetEnvironmentVariable('EMISSOR3D_MP_API');
  if Result = '' then
    Result := 'https://api.mercadopago.com';
  if Result.EndsWith('/') then
    SetLength(Result, Length(Result) - 1);
end;

function NovoCliente(const Token: string): THTTPClient;
begin
  Result := THTTPClient.Create;
  Result.ConnectionTimeout := 10000;
  Result.ResponseTimeout := 20000;
  Result.ContentType := 'application/json';
  Result.Accept := 'application/json';
  Result.CustomHeaders['Authorization'] := 'Bearer ' + Trim(Token);
end;

function Texto(V: TJSONValue): string;
begin
  if (V = nil) or (V is TJSONNull) then
    Result := ''
  else
    Result := V.Value;
end;

function Data(V: TJSONValue): TDateTime;
begin
  Result := 0;
  if Texto(V) <> '' then
    try
      Result := ISO8601ToDate(Texto(V), False);
    except
      Result := 0;
    end;
end;

{ Converte a resposta de erro do Mercado Pago em uma mensagem que o usuário entenda }
function MensagemErro(Status: Integer; const Corpo: string): string;
var
  V: TJSONValue;
  Msg, Causa, Codigo, Baixo: string;
  Arr: TJSONArray;
begin
  Msg := '';
  Causa := '';
  Codigo := '';
  V := TJSONObject.ParseJSONValue(Corpo);
  try
    if V is TJSONObject then
    begin
      Msg := Texto(TJSONObject(V).GetValue('message'));
      Codigo := Texto(TJSONObject(V).GetValue('code'));
      if TJSONObject(V).TryGetValue<TJSONArray>('cause', Arr) and (Arr.Count > 0) and
        (Arr.Items[0] is TJSONObject) then
        Causa := Texto(TJSONObject(Arr.Items[0]).GetValue('description'));
      // API de Orders: {"errors": [{"code": "...", "message": "..."}]}
      if TJSONObject(V).TryGetValue<TJSONArray>('errors', Arr) and (Arr.Count > 0) and
        (Arr.Items[0] is TJSONObject) then
      begin
        Causa := Texto(TJSONObject(Arr.Items[0]).GetValue('message'));
        Codigo := Codigo + ' ' + Texto(TJSONObject(Arr.Items[0]).GetValue('code'));
      end;
    end;
  finally
    V.Free;
  end;
  if Causa <> '' then
    Msg := Causa;
  Baixo := LowerCase(Msg + ' ' + Codigo);

  if (Status = 401) and (Pos('test', Baixo) > 0) then
    Result := 'Esse é um token de Teste. No painel do Mercado Pago, em "Credenciais", mude para ' +
      '"Produção" e copie o Access Token de lá.'
  else if (Status = 401) or (Pos('token', Baixo) > 0) or (Pos('polic', Baixo) > 0) or
    (Pos('unauthorized', Baixo) > 0) then
    Result := 'O Mercado Pago não aceitou a chave. Confira se colou o "Access Token" de Produção ' +
      '(não a Public Key nem o de Teste) e se o ambiente de produção da aplicação está ativado.'
  else if (Pos('key', LowerCase(Msg)) > 0) and (Pos('qr', LowerCase(Msg)) > 0) then
    Result := 'Sua conta Mercado Pago ainda não tem chave Pix cadastrada. Cadastre uma no app ' +
      'do Mercado Pago (Pix › Minhas chaves) e tente de novo.'
  else if Msg <> '' then
    Result := 'Mercado Pago: ' + Msg + Format(' (%d)', [Status])
  else
    Result := Format('O Mercado Pago respondeu com erro %d.', [Status]);
end;

function Conferir(const R: IHTTPResponse): TJSONObject;
var
  Corpo: string;
  V: TJSONValue;
begin
  Corpo := R.ContentAsString(TEncoding.UTF8);
  if (R.StatusCode < 200) or (R.StatusCode > 299) then
    raise EMercadoPago.Create(MensagemErro(R.StatusCode, Corpo));
  V := TJSONObject.ParseJSONValue(Corpo);
  if not (V is TJSONObject) then
  begin
    V.Free;
    raise EMercadoPago.Create('Resposta inesperada do Mercado Pago.');
  end;
  Result := TJSONObject(V);
end;

function Numero(V: TJSONValue): Double;
begin
  // A API de Orders manda valores como texto ("138.75")
  Result := StrToFloatDef(Texto(V), 0, TFormatSettings.Invariant);
end;

{ Pagamento da API antiga (/v1/payments): só para cobranças criadas na versão 2.3 }
function LerPagamento(O: TJSONObject): TPagamentoMP;
begin
  Result := Default(TPagamentoMP);
  Result.Id := Texto(O.GetValue('id'));
  Result.Status := Texto(O.GetValue('status'));
  Result.StatusDetalhe := Texto(O.GetValue('status_detail'));
  Result.Valor := O.GetValue<Double>('transaction_amount', 0);
  Result.CopiaECola := Texto(O.FindValue('point_of_interaction.transaction_data.qr_code'));
  Result.Expira := Data(O.GetValue('date_of_expiration'));
  Result.Aprovado := Data(O.GetValue('date_approved'));
  if Result.Id = '' then
    raise EMercadoPago.Create('O Mercado Pago não devolveu o número do pagamento.');
end;

{ Pedido da API de Orders. A situação é traduzida para os nomes que o resto do
  sistema usa: approved (pago), pending, cancelled, refunded, charged_back. }
function LerPedido(O: TJSONObject): TPagamentoMP;
var
  St, Det: string;
  Pags: TJSONArray;
  P: TJSONObject;
begin
  Result := Default(TPagamentoMP);
  Result.Id := Texto(O.GetValue('id'));
  St := Texto(O.GetValue('status'));
  Det := Texto(O.GetValue('status_detail'));
  Result.StatusDetalhe := St + '/' + Det;
  Result.Valor := Numero(O.GetValue('total_paid_amount'));
  if Result.Valor <= 0 then
    Result.Valor := Numero(O.GetValue('total_amount'));
  if O.TryGetValue<TJSONArray>('transactions.payments', Pags) and (Pags.Count > 0) and
    (Pags.Items[0] is TJSONObject) then
  begin
    P := TJSONObject(Pags.Items[0]);
    Result.CopiaECola := Texto(P.FindValue('payment_method.qr_code'));
    Result.Expira := Data(P.GetValue('date_of_expiration'));
  end;
  if (St = 'processed') and ((Det = 'accredited') or (Det = 'partially_refunded')) then
  begin
    Result.Status := 'approved';
    Result.Aprovado := Data(O.GetValue('last_updated_date'));
  end
  else if (St = 'canceled') or (St = 'failed') then
    Result.Status := 'cancelled'
  else if (St = 'refunded') or (St = 'charged_back') then
    Result.Status := St
  else
    Result.Status := 'pending';
  if Result.Id = '' then
    raise EMercadoPago.Create('O Mercado Pago não devolveu o número da cobrança.');
end;

{ Duração ISO 8601 até a data de expiração: P7D ou PT36H (Pix aceita de 30 min a 30 dias) }
function DuracaoISO(Expira: TDateTime): string;
var
  Horas: Integer;
begin
  Horas := Round((Expira - Now) * 24);
  if Horas < 1 then
    Horas := 1;
  if Horas > 29 * 24 then
    Horas := 29 * 24;
  if Horas mod 24 = 0 then
    Result := Format('P%dD', [Horas div 24])
  else
    Result := Format('PT%dH', [Horas]);
end;

{ external_reference: até 64 caracteres, só letras, números e _ }
function ReferenciaSegura(const S: string): string;
var
  C: Char;
begin
  Result := '';
  for C in S do
    if CharInSet(C, ['A'..'Z', 'a'..'z', '0'..'9', '_']) then
      Result := Result + C
    else if CharInSet(C, ['-', ' ', '.', '/']) then
      Result := Result + '_';
  Result := Copy(Result, 1, 64);
end;

function Valor2(V: Double): string;
begin
  Result := FormatFloat('0.00', Round(V * 100) / 100, TFormatSettings.Invariant);
end;

{ Pega os enganos comuns antes de ir ao Mercado Pago }
procedure ValidarToken(const Token: string);
begin
  if Trim(Token) = '' then
    raise EMercadoPago.Create('Cole o Access Token do Mercado Pago.');
  // A Public Key fica ao lado do Access Token e é a mais curta: APP_USR-xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
  if TRegEx.IsMatch(Trim(Token), '^(APP_USR|TEST)-[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$') then
    raise EMercadoPago.Create('Isso é a Public Key, não o Access Token. Na tela "Credenciais" do Mercado ' +
      'Pago, copie o campo "Access Token" (é bem mais longo, com números no meio).');
end;

function MpConta(const Token: string): string;
var
  C: THTTPClient;
  O: TJSONObject;
  Apelido, Email: string;
begin
  ValidarToken(Token);
  C := NovoCliente(Token);
  try
    O := Conferir(C.Get(MpBaseUrl + '/users/me'));
    try
      Apelido := Texto(O.GetValue('nickname'));
      Email := Texto(O.GetValue('email'));
      Result := Apelido;
      if Email <> '' then
        if Result <> '' then
          Result := Result + ' · ' + Email
        else
          Result := Email;
      if Result = '' then
        Result := 'conta ' + Texto(O.GetValue('id'));
    finally
      O.Free;
    end;
  finally
    C.Free;
  end;
end;

function MpCriarPix(const Token, Descricao, Referencia, EmailPagador: string; Valor: Double;
  Expira: TDateTime): TPagamentoMP;
var
  C: THTTPClient;
  Req, Pagador, Metodo, Pag, Transacoes: TJSONObject;
  Pags: TJSONArray;
  Corpo: TStringStream;
  O: TJSONObject;
begin
  ValidarToken(Token);
  // API de Orders (a de Payments está sendo descontinuada pelo Mercado Pago)
  Req := TJSONObject.Create;
  try
    Req.AddPair('type', 'online');
    Req.AddPair('processing_mode', 'automatic');
    Req.AddPair('total_amount', Valor2(Valor));
    Req.AddPair('external_reference', ReferenciaSegura(Referencia));
    Req.AddPair('description', Copy(Descricao, 1, 120));
    Pagador := TJSONObject.Create;
    Pagador.AddPair('email', EmailPagador);
    Req.AddPair('payer', Pagador);
    Metodo := TJSONObject.Create;
    Metodo.AddPair('id', 'pix');
    Metodo.AddPair('type', 'bank_transfer');
    Pag := TJSONObject.Create;
    Pag.AddPair('amount', Valor2(Valor));
    Pag.AddPair('payment_method', Metodo);
    Pag.AddPair('expiration_time', DuracaoISO(Expira));
    Pags := TJSONArray.Create;
    Pags.AddElement(Pag);
    Transacoes := TJSONObject.Create;
    Transacoes.AddPair('payments', Pags);
    Req.AddPair('transactions', Transacoes);
    Corpo := TStringStream.Create(Req.ToJSON, TEncoding.UTF8);
  finally
    Req.Free;
  end;
  C := NovoCliente(Token);
  try
    // A chave de idempotência evita cobrança duplicada se a requisição for repetida
    O := Conferir(C.Post(MpBaseUrl + '/v1/orders', Corpo, nil,
      [TNetHeader.Create('X-Idempotency-Key', TGUID.NewGuid.ToString.Trim(['{', '}']))]));
    try
      Result := LerPedido(O);
    finally
      O.Free;
    end;
    if Result.Expira = 0 then
      Result.Expira := Expira;
    if Result.CopiaECola = '' then
      raise EMercadoPago.Create('O Mercado Pago não devolveu o código Pix.');
  finally
    C.Free;
    Corpo.Free;
  end;
end;

function MpConsultar(const Token, Id: string): TPagamentoMP;
var
  C: THTTPClient;
  O: TJSONObject;
begin
  C := NovoCliente(Token);
  try
    // Cobranças novas são pedidos da API de Orders (ORD...); as numéricas vieram da 2.3
    if Id.StartsWith('ORD') then
      O := Conferir(C.Get(MpBaseUrl + '/v1/orders/' + Id))
    else
      O := Conferir(C.Get(MpBaseUrl + '/v1/payments/' + Id));
    try
      if Id.StartsWith('ORD') then
        Result := LerPedido(O)
      else
        Result := LerPagamento(O);
    finally
      O.Free;
    end;
  finally
    C.Free;
  end;
end;

{ ---- Proteção do token (DPAPI) ---- }

type
  TDataBlob = record
    cbData: DWORD;
    pbData: PByte;
  end;
  PDataBlob = ^TDataBlob;

const
  CRYPTPROTECT_UI_FORBIDDEN = 1;
  PREFIXO_PROTEGIDO = 'dpapi:';

function CryptProtectData(pDataIn: PDataBlob; szDataDescr: PWideChar; pOptionalEntropy: PDataBlob;
  pvReserved, pPromptStruct: Pointer; dwFlags: DWORD; pDataOut: PDataBlob): BOOL; stdcall;
  external 'crypt32.dll';
function CryptUnprotectData(pDataIn: PDataBlob; ppszDataDescr: PPWideChar; pOptionalEntropy: PDataBlob;
  pvReserved, pPromptStruct: Pointer; dwFlags: DWORD; pDataOut: PDataBlob): BOOL; stdcall;
  external 'crypt32.dll';

function ProtegerTexto(const S: string): string;
var
  Entrada, Saida: TDataBlob;
  B, Cifrado: TBytes;
begin
  if S = '' then
    Exit('');
  B := TEncoding.UTF8.GetBytes(S);
  Entrada.cbData := Length(B);
  Entrada.pbData := @B[0];
  if not CryptProtectData(@Entrada, nil, nil, nil, nil, CRYPTPROTECT_UI_FORBIDDEN, @Saida) then
    RaiseLastOSError;
  try
    SetLength(Cifrado, Saida.cbData);
    Move(Saida.pbData^, Cifrado[0], Saida.cbData);
  finally
    LocalFree(HLOCAL(Saida.pbData));
  end;
  Result := PREFIXO_PROTEGIDO + TNetEncoding.Base64.EncodeBytesToString(Cifrado).Replace(#13#10, '');
end;

function DesprotegerTexto(const S: string): string;
var
  Entrada, Saida: TDataBlob;
  B, Claro: TBytes;
begin
  if not S.StartsWith(PREFIXO_PROTEGIDO) then
    Exit(S);
  Result := '';
  try
    B := TNetEncoding.Base64.DecodeStringToBytes(Copy(S, Length(PREFIXO_PROTEGIDO) + 1, MaxInt));
  except
    Exit;
  end;
  if Length(B) = 0 then
    Exit;
  Entrada.cbData := Length(B);
  Entrada.pbData := @B[0];
  // Falha quando o banco veio de outro computador/usuário: o token precisa ser colado de novo
  if not CryptUnprotectData(@Entrada, nil, nil, nil, nil, CRYPTPROTECT_UI_FORBIDDEN, @Saida) then
    Exit;
  try
    SetLength(Claro, Saida.cbData);
    if Saida.cbData > 0 then
      Move(Saida.pbData^, Claro[0], Saida.cbData);
  finally
    LocalFree(HLOCAL(Saida.pbData));
  end;
  Result := TEncoding.UTF8.GetString(Claro);
end;

end.
