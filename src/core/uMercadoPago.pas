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
  System.Generics.Collections, System.NetConsts, System.Net.HttpClient, System.Net.URLClient;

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
  Msg, Causa: string;
  Arr: TJSONArray;
begin
  Msg := '';
  Causa := '';
  V := TJSONObject.ParseJSONValue(Corpo);
  try
    if V is TJSONObject then
    begin
      Msg := Texto(TJSONObject(V).GetValue('message'));
      if TJSONObject(V).TryGetValue<TJSONArray>('cause', Arr) and (Arr.Count > 0) and
        (Arr.Items[0] is TJSONObject) then
        Causa := Texto(TJSONObject(Arr.Items[0]).GetValue('description'));
    end;
  finally
    V.Free;
  end;
  if Causa <> '' then
    Msg := Causa;

  if (Status = 401) or ((Status = 403) and (Pos('token', LowerCase(Msg)) > 0)) then
    Result := 'O Access Token não foi aceito pelo Mercado Pago. Confira se copiou o token de ' +
      'produção inteiro (começa com APP_USR-) ou gere um novo no painel do Mercado Pago.'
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

{ Data no formato pedido pela API: 2026-12-10T23:59:59.000-03:00 }
function DataISO(D: TDateTime): string;
var
  Min: Integer;
  Sinal: Char;
begin
  Min := Round(TTimeZone.Local.GetUtcOffset(D).TotalMinutes);
  if Min < 0 then
    Sinal := '-'
  else
    Sinal := '+';
  Min := Abs(Min);
  Result := FormatDateTime('yyyy"-"mm"-"dd"T"hh":"nn":"ss".000"', D) +
    Format('%s%.2d:%.2d', [Sinal, Min div 60, Min mod 60]);
end;

function MpConta(const Token: string): string;
var
  C: THTTPClient;
  O: TJSONObject;
  Apelido, Email: string;
begin
  if Trim(Token) = '' then
    raise EMercadoPago.Create('Cole o Access Token do Mercado Pago.');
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
  Req, Pagador: TJSONObject;
  Corpo: TStringStream;
  O: TJSONObject;
begin
  Req := TJSONObject.Create;
  try
    Req.AddPair('transaction_amount', TJSONNumber.Create(Round(Valor * 100) / 100));
    Req.AddPair('payment_method_id', 'pix');
    Req.AddPair('description', Copy(Descricao, 1, 120));
    Req.AddPair('external_reference', Referencia);
    Req.AddPair('date_of_expiration', DataISO(Expira));
    Pagador := TJSONObject.Create;
    Pagador.AddPair('email', EmailPagador);
    Req.AddPair('payer', Pagador);
    Corpo := TStringStream.Create(Req.ToJSON, TEncoding.UTF8);
  finally
    Req.Free;
  end;
  C := NovoCliente(Token);
  try
    // A chave de idempotência evita cobrança duplicada se a requisição for repetida
    O := Conferir(C.Post(MpBaseUrl + '/v1/payments', Corpo, nil,
      [TNetHeader.Create('X-Idempotency-Key', TGUID.NewGuid.ToString.Trim(['{', '}']))]));
    try
      Result := LerPagamento(O);
    finally
      O.Free;
    end;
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
    O := Conferir(C.Get(MpBaseUrl + '/v1/payments/' + Id));
    try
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
