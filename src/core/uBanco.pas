unit uBanco;

{ Acesso ao banco SQLite (FireDAC), criação do esquema e migração
  automática do esquema antigo (versão 0.1) para o atual. }

interface

uses
  System.SysUtils, System.Classes, System.Variants, Data.DB,
  FireDAC.Stan.Intf, FireDAC.Stan.Option, FireDAC.Stan.Error,
  FireDAC.UI.Intf, FireDAC.Phys.Intf, FireDAC.Stan.Def,
  FireDAC.Stan.Pool, FireDAC.Stan.Async, FireDAC.Phys,
  FireDAC.VCLUI.Wait, FireDAC.Comp.Client,
  FireDAC.Phys.SQLite, FireDAC.Phys.SQLiteDef, FireDAC.Stan.ExprFuncs,
  FireDAC.Phys.SQLiteWrapper.Stat, FireDAC.DApt, FireDAC.Stan.Param,
  FireDAC.DatS, FireDAC.DApt.Intf, FireDAC.Comp.DataSet;

const
  VERSAO_BANCO = 4;
  VERSAO_SISTEMA = '2.3.1';

type
  TConfig = record
    CustoKwh: Double;
    ValorHoraMaoObra: Double;
    MargemPadrao: Double;
    TaxaFalha: Double;
    Impostos: Double;
    CustoEmbalagem: Double;
    ValidadeDias: Integer;
    PrazoDias: Integer;
    FormaPagamento: string;
    Termos: string;
    Arredondar: Boolean;
  end;

  TBanco = class
  private
    FConn: TFDConnection;
    FDriver: TFDPhysSQLiteDriverLink;
    FCaminho: string;
    function TabelaExiste(const ATabela: string): Boolean;
    function ColunaExiste(const ATabela, AColuna: string): Boolean;
    procedure CriarEsquema;
    procedure MigrarDaVersaoAntiga;
    procedure InserirDadosIniciais;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Inicializar(const ACaminho: string = '');

    function Abrir(const ASQL: string; const AParams: array of Variant): TFDQuery; overload;
    function Abrir(const ASQL: string): TFDQuery; overload;
    function Exec(const ASQL: string; const AParams: array of Variant): Integer; overload;
    function Exec(const ASQL: string): Integer; overload;
    function Escalar(const ASQL: string; const AParams: array of Variant): Variant; overload;
    function Escalar(const ASQL: string): Variant; overload;
    function UltimoId: Integer;

    procedure IniciarTransacao;
    procedure Confirmar;
    procedure Desfazer;

    function Config: TConfig;
    procedure SalvarConfig(const C: TConfig);

    property Conexao: TFDConnection read FConn;
    property Caminho: string read FCaminho;
  end;

var
  Banco: TBanco;

implementation

uses
  uUtil;

{ TBanco }

constructor TBanco.Create;
begin
  inherited Create;
  FDriver := TFDPhysSQLiteDriverLink.Create(nil);
  FConn := TFDConnection.Create(nil);
  FConn.LoginPrompt := False;
  FConn.DriverName := 'SQLite';
end;

destructor TBanco.Destroy;
begin
  FConn.Free;
  FDriver.Free;
  inherited;
end;

procedure TBanco.Inicializar(const ACaminho: string);
var
  Versao: Integer;
begin
  if ACaminho <> '' then
    FCaminho := ACaminho
  else
    FCaminho := IncludeTrailingPathDelimiter(PastaDados) + 'banco.db';

  FConn.Connected := False;
  FConn.Params.Clear;
  FConn.Params.Add('DriverID=SQLite');
  FConn.Params.Add('Database=' + FCaminho);
  FConn.Params.Add('LockingMode=Normal');
  FConn.Params.Add('StringFormat=Unicode');
  FConn.Params.Add('DateTimeFormat=String');
  FConn.Connected := True;

  FConn.ExecSQL('PRAGMA journal_mode=WAL');
  FConn.ExecSQL('PRAGMA busy_timeout=5000');

  // Banco da versão 0.1 (tabelas cliente/endereco/estado/pedido)?
  if TabelaExiste('endereco') or ColunaExiste('cliente', 'nome_cliente') then
    MigrarDaVersaoAntiga;

  FConn.ExecSQL('PRAGMA foreign_keys=ON');
  CriarEsquema;

  Versao := VInt(Escalar('SELECT COALESCE(MAX(versao),0) FROM sistema'));
  if Versao = 0 then
  begin
    Exec('INSERT INTO sistema (id, versao) VALUES (1, :v)', [VERSAO_BANCO]);
    InserirDadosIniciais;
  end
  else if Versao < VERSAO_BANCO then
    Exec('UPDATE sistema SET versao = :v', [VERSAO_BANCO]);
end;

function TBanco.TabelaExiste(const ATabela: string): Boolean;
begin
  Result := VInt(FConn.ExecSQLScalar(
    'SELECT COUNT(*) FROM sqlite_master WHERE type=''table'' AND name=:t', [ATabela])) > 0;
end;

function TBanco.ColunaExiste(const ATabela, AColuna: string): Boolean;
var
  Q: TFDQuery;
begin
  Result := False;
  if not TabelaExiste(ATabela) then
    Exit;
  Q := Abrir('PRAGMA table_info(' + ATabela + ')');
  try
    while not Q.Eof do
    begin
      if SameText(Q.FieldByName('name').AsString, AColuna) then
        Exit(True);
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

procedure TBanco.CriarEsquema;
begin
  Exec('CREATE TABLE IF NOT EXISTS sistema (id INTEGER PRIMARY KEY, versao INTEGER)');

  Exec('CREATE TABLE IF NOT EXISTS empresa (' +
    'id INTEGER PRIMARY KEY, nome_fantasia TEXT, razao_social TEXT, cnpj TEXT, ' +
    'telefone TEXT, whatsapp TEXT, email TEXT, instagram TEXT, site TEXT, ' +
    'cep TEXT, rua TEXT, numero TEXT, bairro TEXT, cidade TEXT, uf TEXT, ' +
    'logo TEXT, chave_pix TEXT)');

  Exec('CREATE TABLE IF NOT EXISTS configuracao (' +
    'id INTEGER PRIMARY KEY, ' +
    'custo_kwh REAL DEFAULT 0.95, ' +
    'valor_hora_mao_obra REAL DEFAULT 25, ' +
    'margem_padrao REAL DEFAULT 100, ' +
    'taxa_falha REAL DEFAULT 10, ' +
    'impostos_taxas REAL DEFAULT 0, ' +
    'custo_embalagem REAL DEFAULT 5, ' +
    'validade_dias INTEGER DEFAULT 7, ' +
    'prazo_dias INTEGER DEFAULT 5, ' +
    'forma_pagamento TEXT DEFAULT ''PIX'', ' +
    'termos TEXT, ' +
    'arredondar INTEGER DEFAULT 1)');

  Exec('CREATE TABLE IF NOT EXISTS material (' +
    'id INTEGER PRIMARY KEY AUTOINCREMENT, nome TEXT NOT NULL, tipo TEXT, ' +
    'marca TEXT, cor TEXT, preco_kg REAL DEFAULT 0, estoque_g REAL DEFAULT 0, ' +
    'ativo INTEGER DEFAULT 1)');

  Exec('CREATE TABLE IF NOT EXISTS impressora (' +
    'id INTEGER PRIMARY KEY AUTOINCREMENT, nome TEXT NOT NULL, modelo TEXT, ' +
    'potencia_w REAL DEFAULT 0, valor REAL DEFAULT 0, vida_util_h REAL DEFAULT 0, ' +
    'manutencao_h REAL DEFAULT 0, ativo INTEGER DEFAULT 1)');

  Exec('CREATE TABLE IF NOT EXISTS cliente (' +
    'id INTEGER PRIMARY KEY AUTOINCREMENT, nome TEXT NOT NULL, documento TEXT, ' +
    'telefone TEXT, email TEXT, cep TEXT, rua TEXT, numero TEXT, bairro TEXT, ' +
    'cidade TEXT, uf TEXT, observacao TEXT, ' +
    'criado_em TEXT DEFAULT CURRENT_TIMESTAMP)');

  Exec('CREATE TABLE IF NOT EXISTS produto (' +
    'id INTEGER PRIMARY KEY AUTOINCREMENT, nome TEXT NOT NULL, descricao TEXT, ' +
    'material_id INTEGER REFERENCES material(id) ON DELETE SET NULL, ' +
    'impressora_id INTEGER REFERENCES impressora(id) ON DELETE SET NULL, ' +
    'peso_g REAL DEFAULT 0, tempo_h REAL DEFAULT 0, mao_obra_min REAL DEFAULT 0, ' +
    'extras REAL DEFAULT 0, margem REAL, ativo INTEGER DEFAULT 1)');

  Exec('CREATE TABLE IF NOT EXISTS documento (' +
    'id INTEGER PRIMARY KEY AUTOINCREMENT, tipo TEXT NOT NULL, numero INTEGER NOT NULL, ' +
    'cliente_id INTEGER NOT NULL REFERENCES cliente(id) ON DELETE RESTRICT, ' +
    'data_emissao DATE, data_validade DATE, data_entrega DATE, status TEXT, ' +
    'forma_pagamento TEXT, subtotal REAL DEFAULT 0, desconto REAL DEFAULT 0, ' +
    'frete REAL DEFAULT 0, embalagem REAL DEFAULT 0, total REAL DEFAULT 0, ' +
    'custo_total REAL DEFAULT 0, valor_pago REAL DEFAULT 0, observacao TEXT, ' +
    'origem_id INTEGER, criado_em TEXT DEFAULT CURRENT_TIMESTAMP)');

  Exec('CREATE TABLE IF NOT EXISTS documento_item (' +
    'id INTEGER PRIMARY KEY AUTOINCREMENT, ' +
    'documento_id INTEGER NOT NULL REFERENCES documento(id) ON DELETE CASCADE, ' +
    'produto_id INTEGER, descricao TEXT, material_id INTEGER, material_nome TEXT, ' +
    'impressora_id INTEGER, quantidade REAL DEFAULT 1, peso_g REAL DEFAULT 0, ' +
    'tempo_h REAL DEFAULT 0, mao_obra_min REAL DEFAULT 0, extras REAL DEFAULT 0, ' +
    'preco_kg REAL DEFAULT 0, potencia_w REAL DEFAULT 0, custo_kwh REAL DEFAULT 0, ' +
    'valor_impressora REAL DEFAULT 0, vida_util_h REAL DEFAULT 0, ' +
    'manutencao_h REAL DEFAULT 0, valor_hora_mao_obra REAL DEFAULT 0, ' +
    'taxa_falha REAL DEFAULT 0, margem REAL DEFAULT 0, impostos REAL DEFAULT 0, ' +
    'arredondar INTEGER DEFAULT 0, preco_manual INTEGER DEFAULT 0, ' +
    'custo_unit REAL DEFAULT 0, preco_unit REAL DEFAULT 0, total REAL DEFAULT 0)');

  Exec('CREATE INDEX IF NOT EXISTS ix_documento_tipo ON documento(tipo, numero)');
  Exec('CREATE INDEX IF NOT EXISTS ix_documento_cliente ON documento(cliente_id)');
  Exec('CREATE INDEX IF NOT EXISTS ix_item_documento ON documento_item(documento_id)');

  Exec('INSERT OR IGNORE INTO configuracao (id, termos) VALUES (1, ' +
    '''Orçamento válido pelo prazo indicado. Produção iniciada após confirmação do pagamento. ' +
    'Pequenas variações de cor e textura são características do processo de impressão 3D.'')');
  Exec('INSERT OR IGNORE INTO empresa (id, nome_fantasia) VALUES (1, ''Minha Impressão 3D'')');

  // Versão 3: formas de recebimento (Pix, transferência, cartões, boleto)
  Exec('CREATE TABLE IF NOT EXISTS recebimento (id INTEGER PRIMARY KEY, ' +
    'pix_ativo INTEGER DEFAULT 1, pix_tipo TEXT DEFAULT ''CPF/CNPJ'', pix_chave TEXT, ' +
    'pix_nome TEXT, pix_cidade TEXT, pix_qrcode INTEGER DEFAULT 1, ' +
    'ted_ativo INTEGER DEFAULT 0, ted_banco TEXT, ted_agencia TEXT, ted_conta TEXT, ' +
    'ted_tipo_conta TEXT DEFAULT ''Corrente'', ted_titular TEXT, ted_documento TEXT, ' +
    'credito_ativo INTEGER DEFAULT 0, credito_taxa REAL DEFAULT 4.99, credito_parcelas INTEGER DEFAULT 3, ' +
    'credito_sem_juros INTEGER DEFAULT 1, credito_link TEXT, ' +
    'debito_ativo INTEGER DEFAULT 0, debito_taxa REAL DEFAULT 1.99, dinheiro_ativo INTEGER DEFAULT 1, ' +
    'boleto_ativo INTEGER DEFAULT 0, boleto_provedor TEXT, boleto_taxa REAL DEFAULT 0, ' +
    'boleto_vencimento INTEGER DEFAULT 3, boleto_multa REAL DEFAULT 2, boleto_juros REAL DEFAULT 1, ' +
    'boleto_instrucoes TEXT, boleto_link TEXT, sinal_pct REAL DEFAULT 0)');
  // Aproveita a chave Pix e os dados já cadastrados na empresa
  Exec('INSERT OR IGNORE INTO recebimento (id, pix_chave, pix_nome, pix_cidade, ted_titular, ted_documento) ' +
    'SELECT 1, chave_pix, COALESCE(NULLIF(razao_social, ''''), nome_fantasia), cidade, ' +
    'COALESCE(NULLIF(razao_social, ''''), nome_fantasia), cnpj FROM empresa WHERE id = 1');

  // Versão 4: baixa automática do Pix pelo Mercado Pago
  if not ColunaExiste('recebimento', 'mp_ativo') then
  begin
    Exec('ALTER TABLE recebimento ADD COLUMN mp_ativo INTEGER DEFAULT 0');
    Exec('ALTER TABLE recebimento ADD COLUMN mp_token TEXT');
    Exec('ALTER TABLE recebimento ADD COLUMN mp_conta TEXT');
    Exec('ALTER TABLE recebimento ADD COLUMN mp_taxa REAL DEFAULT 0.99');
  end;
  Exec('CREATE TABLE IF NOT EXISTS cobranca (' +
    'id INTEGER PRIMARY KEY AUTOINCREMENT, ' +
    'documento_id INTEGER NOT NULL REFERENCES documento(id) ON DELETE CASCADE, ' +
    'provedor TEXT NOT NULL, externo_id TEXT NOT NULL, valor REAL NOT NULL, ' +
    'status TEXT NOT NULL DEFAULT ''pendente'', qr_code TEXT, ' +
    'criado_em TEXT, expira_em TEXT, pago_em TEXT, valor_pago REAL DEFAULT 0)');
  Exec('CREATE INDEX IF NOT EXISTS ix_cobranca_documento ON cobranca(documento_id)');
  Exec('CREATE INDEX IF NOT EXISTS ix_cobranca_status ON cobranca(status)');
end;

procedure TBanco.InserirDadosIniciais;
begin
  if VInt(Escalar('SELECT COUNT(*) FROM material')) = 0 then
  begin
    Exec('INSERT INTO material (nome, tipo, marca, cor, preco_kg, estoque_g) VALUES ' +
      '(''PLA Preto'', ''PLA'', '''', ''Preto'', 110, 1000), ' +
      '(''PLA Branco'', ''PLA'', '''', ''Branco'', 110, 1000), ' +
      '(''PETG Transparente'', ''PETG'', '''', ''Transparente'', 130, 1000), ' +
      '(''TPU Flexível'', ''TPU'', '''', ''Preto'', 180, 500)');
  end;
  if VInt(Escalar('SELECT COUNT(*) FROM impressora')) = 0 then
    Exec('INSERT INTO impressora (nome, modelo, potencia_w, valor, vida_util_h, manutencao_h) ' +
      'VALUES (''Impressora 1'', ''FDM'', 150, 3500, 6000, 0.40)');
end;

procedure TBanco.MigrarDaVersaoAntiga;

  procedure Renomear(const De, Para: string);
  begin
    if TabelaExiste(De) and not TabelaExiste(Para) then
      Exec(Format('ALTER TABLE %s RENAME TO %s', [De, Para]));
  end;

  procedure Remover(const T: string);
  begin
    if TabelaExiste(T) then
      Exec('DROP TABLE ' + T);
  end;

begin
  FConn.ExecSQL('PRAGMA foreign_keys=OFF');
  FConn.StartTransaction;
  try
    Renomear('cliente', '_old_cliente');
    Renomear('produto', '_old_produto');
    Renomear('configuracao', '_old_configuracao');
    Renomear('empresa', '_old_empresa');
    Renomear('pedido', '_old_pedido');
    Renomear('itempedido', '_old_itempedido');
    Remover('sistema');

    CriarEsquema;

    if TabelaExiste('_old_cliente') then
    begin
      if TabelaExiste('endereco') and TabelaExiste('estado') then
        Exec('INSERT INTO cliente (id, nome, documento, telefone, rua, numero, bairro, cep, cidade, uf) ' +
          'SELECT c.id, COALESCE(NULLIF(c.nome_cliente, ''''), ''Cliente '' || c.id), c.cpf, c.telefone, ' +
          'e.rua, e.numero, e.bairro, e.cep, e.cidade, s.uf FROM _old_cliente c ' +
          'LEFT JOIN endereco e ON e.id = c.endereco_id LEFT JOIN estado s ON s.id = e.estado_id')
      else
        Exec('INSERT INTO cliente (id, nome, documento, telefone) ' +
          'SELECT id, COALESCE(NULLIF(nome_cliente, ''''), ''Cliente '' || id), cpf, telefone FROM _old_cliente');
    end;

    if TabelaExiste('_old_produto') then
      Exec('INSERT INTO produto (id, nome, descricao, peso_g, tempo_h, margem, ativo) ' +
        'SELECT id, descricao, observacao, COALESCE(peso_gramas,0), COALESCE(tempo_horas,0), ' +
        'NULLIF(margem_lucro, 0), COALESCE(ativo, 1) FROM _old_produto');

    if TabelaExiste('_old_empresa') then
      Exec('UPDATE empresa SET (nome_fantasia, razao_social, cnpj, cidade, rua, numero, telefone, logo) = ' +
        '(SELECT nome_empresa, nome_razao, cnpj, cidade, rua, numero, telefone, logo FROM _old_empresa LIMIT 1) ' +
        'WHERE id = 1 AND EXISTS (SELECT 1 FROM _old_empresa)');

    if TabelaExiste('_old_configuracao') then
    begin
      Exec('UPDATE configuracao SET (custo_kwh, margem_padrao, taxa_falha, custo_embalagem) = ' +
        '(SELECT custo_kwh, porcentagem_lucro, margem_erro, custo_embalagem FROM _old_configuracao LIMIT 1) ' +
        'WHERE id = 1 AND EXISTS (SELECT 1 FROM _old_configuracao)');
      Exec('INSERT INTO material (nome, tipo, preco_kg) ' +
        'SELECT ''Filamento padrão'', ''PLA'', valor_filamento_kg FROM _old_configuracao ' +
        'WHERE valor_filamento_kg > 0 LIMIT 1');
      Exec('INSERT INTO impressora (nome, potencia_w, valor, vida_util_h, manutencao_h) ' +
        'SELECT ''Impressora principal'', potencia_watts, valor_impressora, vida_util_horas, ' +
        'CASE WHEN vida_util_horas > 0 THEN custo_manutencao / vida_util_horas ELSE 0 END ' +
        'FROM _old_configuracao WHERE potencia_watts > 0 OR valor_impressora > 0 LIMIT 1');
    end;

    if TabelaExiste('_old_pedido') then
    begin
      Exec('INSERT INTO documento (id, tipo, numero, cliente_id, data_emissao, status, observacao) ' +
        'SELECT id, ''P'', id, cliente_id, date(data), ''Aguardando'', observacao ' +
        'FROM _old_pedido WHERE cliente_id IN (SELECT id FROM cliente)');
      if TabelaExiste('_old_itempedido') then
        Exec('INSERT INTO documento_item (documento_id, produto_id, descricao, quantidade, ' +
          'peso_g, tempo_h, custo_unit, preco_unit, total, preco_manual) ' +
          'SELECT pedido_id, produto_id, descricao, COALESCE(quantidade, 1), COALESCE(peso_gramas,0), ' +
          'COALESCE(tempo_horas,0), COALESCE(custo_total,0), COALESCE(preco_venda,0), ' +
          'COALESCE(preco_venda,0) * COALESCE(quantidade, 1), 1 ' +
          'FROM _old_itempedido WHERE pedido_id IN (SELECT id FROM documento)');
      Exec('UPDATE documento SET ' +
        'subtotal = (SELECT COALESCE(SUM(total),0) FROM documento_item i WHERE i.documento_id = documento.id), ' +
        'custo_total = (SELECT COALESCE(SUM(custo_unit * quantidade),0) FROM documento_item i WHERE i.documento_id = documento.id)');
      Exec('UPDATE documento SET total = subtotal');
    end;

    Remover('_old_itempedido');
    Remover('_old_pedido');
    Remover('_old_produto');
    Remover('_old_cliente');
    Remover('_old_configuracao');
    Remover('_old_empresa');
    Remover('endereco');
    Remover('estado');

    Exec('INSERT INTO sistema (id, versao) VALUES (1, :v)', [VERSAO_BANCO]);
    FConn.Commit;
  except
    FConn.Rollback;
    raise;
  end;
end;

function TBanco.Abrir(const ASQL: string; const AParams: array of Variant): TFDQuery;
begin
  Result := TFDQuery.Create(nil);
  try
    Result.Connection := FConn;
    Result.FetchOptions.Mode := fmAll;
    Result.Open(ASQL, AParams);
  except
    Result.Free;
    raise;
  end;
end;

function TBanco.Abrir(const ASQL: string): TFDQuery;
begin
  Result := Abrir(ASQL, []);
end;

function TBanco.Exec(const ASQL: string; const AParams: array of Variant): Integer;
begin
  Result := FConn.ExecSQL(ASQL, AParams);
end;

function TBanco.Exec(const ASQL: string): Integer;
begin
  Result := FConn.ExecSQL(ASQL);
end;

function TBanco.Escalar(const ASQL: string; const AParams: array of Variant): Variant;
begin
  Result := FConn.ExecSQLScalar(ASQL, AParams);
end;

function TBanco.Escalar(const ASQL: string): Variant;
begin
  Result := FConn.ExecSQLScalar(ASQL);
end;

function TBanco.UltimoId: Integer;
begin
  Result := VInt(FConn.ExecSQLScalar('SELECT last_insert_rowid()'));
end;

procedure TBanco.IniciarTransacao;
begin
  FConn.StartTransaction;
end;

procedure TBanco.Confirmar;
begin
  FConn.Commit;
end;

procedure TBanco.Desfazer;
begin
  if FConn.InTransaction then
    FConn.Rollback;
end;

function TBanco.Config: TConfig;
var
  Q: TFDQuery;
begin
  Result := Default(TConfig);
  Q := Abrir('SELECT * FROM configuracao WHERE id = 1');
  try
    if Q.IsEmpty then
      Exit;
    Result.CustoKwh := VNum(Q.FieldByName('custo_kwh').Value);
    Result.ValorHoraMaoObra := VNum(Q.FieldByName('valor_hora_mao_obra').Value);
    Result.MargemPadrao := VNum(Q.FieldByName('margem_padrao').Value);
    Result.TaxaFalha := VNum(Q.FieldByName('taxa_falha').Value);
    Result.Impostos := VNum(Q.FieldByName('impostos_taxas').Value);
    Result.CustoEmbalagem := VNum(Q.FieldByName('custo_embalagem').Value);
    Result.ValidadeDias := VInt(Q.FieldByName('validade_dias').Value);
    Result.PrazoDias := VInt(Q.FieldByName('prazo_dias').Value);
    Result.FormaPagamento := VStr(Q.FieldByName('forma_pagamento').Value);
    Result.Termos := VStr(Q.FieldByName('termos').Value);
    Result.Arredondar := VInt(Q.FieldByName('arredondar').Value) = 1;
  finally
    Q.Free;
  end;
end;

procedure TBanco.SalvarConfig(const C: TConfig);
begin
  Exec('UPDATE configuracao SET custo_kwh = :a, valor_hora_mao_obra = :b, margem_padrao = :c, ' +
    'taxa_falha = :d, impostos_taxas = :e, custo_embalagem = :f, validade_dias = :g, ' +
    'prazo_dias = :h, forma_pagamento = :i, termos = :j, arredondar = :k WHERE id = 1',
    [C.CustoKwh, C.ValorHoraMaoObra, C.MargemPadrao, C.TaxaFalha, C.Impostos,
     C.CustoEmbalagem, C.ValidadeDias, C.PrazoDias, C.FormaPagamento, C.Termos,
     Ord(C.Arredondar)]);
end;

end.
