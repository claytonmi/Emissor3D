unit uCobranca;

{ Cobranças Pix vinculadas aos orçamentos e pedidos.

  Sem baixa automática, o Pix sai da chave cadastrada (QR estático, grátis) e
  o usuário lança o valor recebido à mão. Com o Mercado Pago, cada cobrança é
  criada na conta do usuário e guardada na tabela "cobranca"; o app consulta
  as pendentes de tempos em tempos e, quando o cliente paga, soma o valor no
  documento sozinho. }

interface

uses
  System.SysUtils, uServicos, uRecebimento;

type
  TPixGerado = record
    Codigo: string;        // copia e cola ('' se não deu para gerar)
    Automatico: Boolean;   // criado no Mercado Pago: terá baixa automática
    CobrancaId: Integer;
    Falha: string;         // por que voltou para o Pix da chave
  end;

  TPagamentoRecebido = record
    DocumentoId: Integer;
    Codigo: string;
    Valor: Double;
  end;

  TPagamentosRecebidos = TArray<TPagamentoRecebido>;
  TAoConferir = reference to procedure(const Recebidos: TPagamentosRecebidos);

{ Pix para cobrar Valor do documento: Mercado Pago quando configurado
  (reaproveitando uma cobrança pendente do mesmo valor), senão a chave. }
function GerarPix(const D: TDocumento; const R: TRecebimento; Valor: Double): TPixGerado;

function ExistemCobrancasPendentes: Boolean;
{ 'pendente', 'pago', 'cancelado' ou 'expirado' }
function SituacaoCobranca(ACobrancaId: Integer): string;

{ Consulta no Mercado Pago as cobranças pendentes (todas ou só uma) em segundo
  plano. As baixas são feitas na thread principal, antes de chamar AoTerminar. }
procedure ConferirCobrancas(const AoTerminar: TAoConferir; ACobrancaId: Integer = 0);

implementation

uses
  System.Classes, System.Math, System.DateUtils, Data.DB, FireDAC.Comp.Client,
  uUtil, uBanco, uCalculo, uMercadoPago;

const
  ST_PENDENTE = 'pendente';
  ST_PAGO = 'pago';
  ST_CANCELADO = 'cancelado';
  ST_EXPIRADO = 'expirado';
  PROVEDOR_MP = 'mercadopago';

var
  ConferindoTudo: Boolean;

function DataHora(D: TDateTime): string;
begin
  Result := FormatDateTime('yyyy"-"mm"-"dd hh":"nn":"ss', D);
end;

function EmailValido(const S: string): Boolean;
var
  P: Integer;
begin
  P := Pos('@', S);
  Result := (P > 1) and (Pos('.', Copy(S, P + 2, MaxInt)) > 0) and (Pos(' ', Trim(S)) = 0);
end;

function CriarNoMercadoPago(const D: TDocumento; const R: TRecebimento; Valor: Double): TPixGerado;
var
  Q: TFDQuery;
  Email, Empresa: string;
  Dias: Integer;
  Pag: TPagamentoMP;
begin
  Result := Default(TPixGerado);

  // Reaproveita a cobrança do mesmo valor que ainda vale por pelo menos 12 horas
  Q := Banco.Abrir('SELECT id, qr_code FROM cobranca WHERE documento_id = :d AND status = :s ' +
    'AND ABS(valor - :v) < 0.005 AND expira_em > :lim ORDER BY id DESC LIMIT 1',
    [D.Id, ST_PENDENTE, Valor, DataHora(Now + 0.5)]);
  try
    if not Q.IsEmpty then
    begin
      Result.CobrancaId := Q.FieldByName('id').AsInteger;
      Result.Codigo := Q.FieldByName('qr_code').AsString;
      Result.Automatico := Result.Codigo <> '';
      if Result.Automatico then
        Exit;
    end;
  finally
    Q.Free;
  end;

  Email := Trim(VStr(Banco.Escalar('SELECT email FROM cliente WHERE id = :id', [D.ClienteId])));
  if not EmailValido(Email) then
    // O Mercado Pago exige um e-mail do pagador; no Pix ele não é usado para nada
    Email := 'cliente@emissor3d.app';
  Empresa := VStr(Banco.Escalar('SELECT nome_fantasia FROM empresa WHERE id = 1'));
  // A cobrança vale o mesmo prazo do orçamento (o Mercado Pago aceita até 30 dias)
  Dias := EnsureRange(Banco.Config.ValidadeDias, 1, 29);

  Pag := MpCriarPix(R.MpToken, D.Codigo + IfThenStr(Empresa <> '', ' - ' + Empresa, ''),
    Format('emissor3d-%s-%d', [D.Codigo, D.Id]), Email, Valor, Now + Dias);
  if Pag.Expira = 0 then
    Pag.Expira := Now + Dias;

  Banco.Exec('INSERT INTO cobranca (documento_id, provedor, externo_id, valor, status, qr_code, ' +
    'criado_em, expira_em) VALUES (:d, :p, :e, :v, :s, :q, :c, :x)',
    [D.Id, PROVEDOR_MP, Pag.Id, Valor, ST_PENDENTE, Pag.CopiaECola, DataHora(Now), DataHora(Pag.Expira)]);
  Result.CobrancaId := Banco.UltimoId;
  Result.Codigo := Pag.CopiaECola;
  Result.Automatico := True;
end;

function GerarPix(const D: TDocumento; const R: TRecebimento; Valor: Double): TPixGerado;
begin
  Result := Default(TPixGerado);
  Valor := Arredondar2(Valor);
  if R.PixAutomatico and (D.Id > 0) and (Valor >= 0.01) then
    try
      Result := CriarNoMercadoPago(D, R, Valor);
      if Result.Automatico then
        Exit;
    except
      on E: Exception do
        Result.Falha := E.Message;
    end;
  // Pix da chave cadastrada: funciona sempre, mas a baixa é manual
  if R.PixConfigurado then
    Result.Codigo := PixDoDocumento(D, R, Valor);
  Result.Automatico := False;
  Result.CobrancaId := 0;
end;

function ExistemCobrancasPendentes: Boolean;
begin
  Result := VInt(Banco.Escalar('SELECT COUNT(*) FROM cobranca WHERE status = :s', [ST_PENDENTE])) > 0;
end;

function SituacaoCobranca(ACobrancaId: Integer): string;
begin
  Result := VStr(Banco.Escalar('SELECT status FROM cobranca WHERE id = :id', [ACobrancaId]));
end;

{ Dá baixa uma única vez: só a primeira confirmação de cada cobrança soma no documento }
function AplicarPagamento(ACobrancaId: Integer; Valor: Double; Quando: TDateTime;
  out Recebido: TPagamentoRecebido): Boolean;
var
  DocId: Integer;
begin
  Result := False;
  Banco.IniciarTransacao;
  try
    if Banco.Exec('UPDATE cobranca SET status = :s, pago_em = :p, valor_pago = :v ' +
      'WHERE id = :id AND status = :pend',
      [ST_PAGO, DataHora(Quando), Valor, ACobrancaId, ST_PENDENTE]) = 1 then
    begin
      DocId := VInt(Banco.Escalar('SELECT documento_id FROM cobranca WHERE id = :id', [ACobrancaId]));
      Banco.Exec('UPDATE documento SET valor_pago = ROUND(COALESCE(valor_pago, 0) + :v, 2) WHERE id = :d',
        [Valor, DocId]);
      Recebido.DocumentoId := DocId;
      Recebido.Valor := Valor;
      Recebido.Codigo := NumeroDoc(
        VStr(Banco.Escalar('SELECT tipo FROM documento WHERE id = :d', [DocId])),
        VInt(Banco.Escalar('SELECT numero FROM documento WHERE id = :d', [DocId])));
      Result := True;
    end;
    Banco.Confirmar;
  except
    Banco.Desfazer;
    raise;
  end;
end;

type
  TConsulta = record
    CobrancaId: Integer;
    ExternoId: string;
    Valor: Double;
    Ok: Boolean;
    Pag: TPagamentoMP;
  end;

procedure ConferirCobrancas(const AoTerminar: TAoConferir; ACobrancaId: Integer);
var
  R: TRecebimento;
  Q: TFDQuery;
  Lista: TArray<TConsulta>;
  C: TConsulta;
  Token: string;
  Tudo: Boolean;
begin
  Tudo := ACobrancaId = 0;
  if Tudo and ConferindoTudo then
    Exit;

  // Pix vencido não pode mais ser pago: para de consultar
  Banco.Exec('UPDATE cobranca SET status = :x WHERE status = :p AND expira_em < :agora',
    [ST_EXPIRADO, ST_PENDENTE, DataHora(Now - 1 / 24)]);

  R := CarregarRecebimento;
  Token := R.MpToken;
  Lista := [];
  if Token <> '' then
  begin
    if Tudo then
      Q := Banco.Abrir('SELECT id, externo_id, valor FROM cobranca WHERE status = :s AND provedor = :p',
        [ST_PENDENTE, PROVEDOR_MP])
    else
      Q := Banco.Abrir('SELECT id, externo_id, valor FROM cobranca WHERE status = :s AND id = :id',
        [ST_PENDENTE, ACobrancaId]);
    try
      while not Q.Eof do
      begin
        C := Default(TConsulta);
        C.CobrancaId := Q.FieldByName('id').AsInteger;
        C.ExternoId := Q.FieldByName('externo_id').AsString;
        C.Valor := Q.FieldByName('valor').AsFloat;
        Lista := Lista + [C];
        Q.Next;
      end;
    finally
      Q.Free;
    end;
  end;

  if Length(Lista) = 0 then
  begin
    if Assigned(AoTerminar) then
      AoTerminar([]);
    Exit;
  end;

  if Tudo then
    ConferindoTudo := True;
  TThread.CreateAnonymousThread(
    procedure
    var
      I: Integer;
      Res: TArray<TConsulta>;
    begin
      Res := Copy(Lista);
      for I := 0 to High(Res) do
        try
          Res[I].Pag := MpConsultar(Token, Res[I].ExternoId);
          Res[I].Ok := True;
        except
          // Sem internet ou erro momentâneo: tenta de novo na próxima rodada
          Res[I].Ok := False;
        end;

      TThread.Queue(nil,
        procedure
        var
          J: Integer;
          Rec: TPagamentoRecebido;
          Recebidos: TPagamentosRecebidos;
          Quando: TDateTime;
          Valor: Double;
        begin
          Recebidos := [];
          try
            for J := 0 to High(Res) do
            begin
              if not Res[J].Ok then
                Continue;
              if Res[J].Pag.Status = 'approved' then
              begin
                Valor := Res[J].Pag.Valor;
                if Valor <= 0 then
                  Valor := Res[J].Valor;
                Quando := Res[J].Pag.Aprovado;
                if Quando = 0 then
                  Quando := Now;
                if AplicarPagamento(Res[J].CobrancaId, Valor, Quando, Rec) then
                  Recebidos := Recebidos + [Rec];
              end
              else if (Res[J].Pag.Status = 'cancelled') or (Res[J].Pag.Status = 'rejected') or
                (Res[J].Pag.Status = 'refunded') or (Res[J].Pag.Status = 'charged_back') then
                Banco.Exec('UPDATE cobranca SET status = :s WHERE id = :id AND status = :p',
                  [ST_CANCELADO, Res[J].CobrancaId, ST_PENDENTE]);
            end;
          finally
            if Tudo then
              ConferindoTudo := False;
          end;
          if Assigned(AoTerminar) then
            AoTerminar(Recebidos);
        end);
    end).Start;
end;

end.
