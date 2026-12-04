unit uPix;

{ Pix "copia e cola" (BR Code estático, padrão EMV do Banco Central).
  O código leva chave, recebedor, cidade, valor e identificador do
  documento; o QR Code é gerado a partir dele (uQRCode). }

interface

const
  TIPOS_CHAVE_PIX: array[0..3] of string = ('CPF/CNPJ', 'Celular', 'E-mail', 'Chave aleatória');

function NormalizarChavePix(const Tipo, Chave: string): string;
function ValidarChavePix(const Tipo, Chave: string; out Erro: string): Boolean;
function GerarPixCopiaECola(const Chave, Recebedor, Cidade: string; Valor: Double;
  const Identificador: string): string;
function CRC16Pix(const S: string): Word;

implementation

uses
  System.SysUtils, uUtil;

function SemAcentos(const S: string): string;
const
  COM = 'áàâãäéèêëíìîïóòôõöúùûüçñÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ';
  SEM = 'aaaaaeeeeiiiiooooouuuucnAAAAAEEEEIIIIOOOOOUUUUCN';
var
  I, P: Integer;
  C: Char;
begin
  Result := '';
  for I := 1 to Length(S) do
  begin
    C := S[I];
    P := Pos(C, COM);
    if P > 0 then
      C := SEM[P];
    // Mantém apenas caracteres ASCII imprimíveis (exigência do padrão EMV)
    if (Ord(C) >= 32) and (Ord(C) <= 126) then
      Result := Result + C;
  end;
end;

function NormalizarChavePix(const Tipo, Chave: string): string;
var
  D: string;
begin
  Result := Trim(Chave);
  if Tipo = TIPOS_CHAVE_PIX[0] then
    Result := SomenteDigitos(Result)
  else if Tipo = TIPOS_CHAVE_PIX[1] then
  begin
    D := SomenteDigitos(Result);
    if (Length(D) = 10) or (Length(D) = 11) then
      D := '55' + D;
    Result := '+' + D;
  end
  else
    Result := LowerCase(Result);
end;

function ValidarChavePix(const Tipo, Chave: string; out Erro: string): Boolean;
var
  K: string;
begin
  Erro := '';
  K := NormalizarChavePix(Tipo, Chave);
  if Trim(Chave) = '' then
    Erro := 'Informe a chave Pix.'
  else if (Tipo = TIPOS_CHAVE_PIX[0]) and (Length(K) <> 11) and (Length(K) <> 14) then
    Erro := 'CPF deve ter 11 dígitos e CNPJ 14 dígitos.'
  else if (Tipo = TIPOS_CHAVE_PIX[1]) and (Length(K) <> 14) then
    Erro := 'Informe o celular com DDD (ex.: 48 99999-9999).'
  else if (Tipo = TIPOS_CHAVE_PIX[2]) and ((Pos('@', K) < 2) or (Pos('.', K) = 0)) then
    Erro := 'E-mail inválido.'
  else if (Tipo = TIPOS_CHAVE_PIX[3]) and (Length(K) <> 36) then
    Erro := 'A chave aleatória tem 36 caracteres (ex.: 123e4567-e89b-12d3-a456-426614174000).';
  Result := Erro = '';
end;

function Campo(const Id, Valor: string): string;
begin
  Result := Id + Format('%.2d', [Length(Valor)]) + Valor;
end;

function CRC16Pix(const S: string): Word;
var
  B: TBytes;
  I, J: Integer;
begin
  // CRC-16/CCITT-FALSE: polinômio 0x1021, valor inicial 0xFFFF
  Result := $FFFF;
  B := TEncoding.UTF8.GetBytes(S);
  for I := 0 to High(B) do
  begin
    Result := Result xor (Word(B[I]) shl 8);
    for J := 0 to 7 do
      if (Result and $8000) <> 0 then
        Result := Word((Result shl 1) xor $1021)
      else
        Result := Word(Result shl 1);
  end;
end;

function GerarPixCopiaECola(const Chave, Recebedor, Cidade: string; Valor: Double;
  const Identificador: string): string;
var
  Nome, Cid, TxId, Conta: string;
  I: Integer;
begin
  Nome := Copy(Trim(SemAcentos(Recebedor)), 1, 25);
  if Nome = '' then
    Nome := 'RECEBEDOR';
  Cid := Copy(Trim(SemAcentos(Cidade)), 1, 15);
  if Cid = '' then
    Cid := 'BRASIL';
  // txid: até 25 caracteres alfanuméricos; "***" quando não informado
  TxId := '';
  for I := 1 to Length(Identificador) do
    if CharInSet(Identificador[I], ['A'..'Z', 'a'..'z', '0'..'9']) then
      TxId := TxId + Identificador[I];
  TxId := Copy(TxId, 1, 25);
  if TxId = '' then
    TxId := '***';

  Conta := Campo('00', 'br.gov.bcb.pix') + Campo('01', Chave);
  Result :=
    Campo('00', '01') +                       // formato do payload
    Campo('26', Conta) +                      // conta do recebedor (Pix)
    Campo('52', '0000') +                     // categoria do comerciante
    Campo('53', '986');                       // moeda: BRL
  if Valor > 0 then
    Result := Result + Campo('54', FormatFloat('0.00', Valor, TFormatSettings.Invariant));
  Result := Result +
    Campo('58', 'BR') +
    Campo('59', Nome) +
    Campo('60', Cid) +
    Campo('62', Campo('05', TxId)) +
    '6304';
  Result := Result + IntToHex(CRC16Pix(Result), 4);
end;

end.
