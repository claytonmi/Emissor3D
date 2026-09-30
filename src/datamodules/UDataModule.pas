unit UDataModule;

interface

uses
  System.SysUtils, System.Classes, System.IOUtils,
  FireDAC.Stan.Intf, FireDAC.Stan.Option, FireDAC.Stan.Error,
  FireDAC.UI.Intf, FireDAC.Phys.Intf, FireDAC.Stan.Def,
  FireDAC.Stan.Pool, FireDAC.Stan.Async, FireDAC.Phys,
  FireDAC.VCLUI.Wait, FireDAC.Comp.Client, Data.DB,
  FireDAC.Phys.SQLite, FireDAC.Phys.SQLiteDef, FireDAC.Stan.ExprFuncs,
  FireDAC.Phys.SQLiteWrapper.Stat,  FireDAC.DApt, FireDAC.Stan.Param,
  FireDAC.DatS, FireDAC.DApt.Intf, FireDAC.Comp.DataSet;

type
  TDataModulePrincipal = class(TDataModule)
    FDConnectionPrincipal: TFDConnection;
    FDPhysSQLiteDriverLink: TFDPhysSQLiteDriverLink;
    FDQueryEmpresa: TFDQuery;
    FDQueryCliente: TFDQuery;
    FDQueryPedido: TFDQuery;
    FDQueryEstado: TFDQuery;
    FDQuerySistema: TFDQuery;
    FDQueryEndereco: TFDQuery;
    DataSourceListaCliente: TDataSource;
    FDQueryPesquisaCliente: TFDQuery;
    FDQueryProduto: TFDQuery;
    DataSourcePesquisaProdutos: TDataSource;
    FDQueryPesquisaProduto: TFDQuery;
    FDQueryConfiguracao: TFDQuery;
    FDQueryItemPedido: TFDQuery;
    DataSourceItemPedido: TDataSource;
    FDQueryPedidoPesquisa: TFDQuery;
    DataSourcePesquisaPedido: TDataSource;
    procedure DataSourceListaClienteDataChange(Sender: TObject; Field: TField);
  private
    procedure CriarEstruturaBanco;
    procedure InserirConfiguracaoPadrao;
    procedure ValidarVersaoBanco;
    procedure AtualizarVersaoBanco;
    function ObterVersaoBanco: string;
    function TabelaExiste(ATabela: string): Boolean;
    function ColunaExiste(ATabela, AColuna: string): Boolean;
    procedure CriarColunaSeNaoExistir(ATabela, AColuna, ATipo: string);
      { Private declarations }
  public
    procedure InitializeDatabase;
    { Public declarations }
  end;

  const
  VERSAO_SISTEMA = '0.1';

var
  DataModulePrincipal: TDataModulePrincipal;

implementation

{%CLASSGROUP 'Vcl.Controls.TControl'}

{$R *.dfm}
{ ============================= }
{ INITIALIZE DATABASE }
{ ============================= }
procedure TDataModulePrincipal.InitializeDatabase;
var
  vBancoExiste: Boolean;
  vCaminhoPasta: string;
  vCaminhoBanco: string;
begin
  // Caminho LOCALAPPDATA
  vCaminhoPasta := IncludeTrailingPathDelimiter(
    GetEnvironmentVariable('LOCALAPPDATA')
  ) + 'DBEmissor3D';

  // Cria pasta se não existir
  if not DirectoryExists(vCaminhoPasta) then
    ForceDirectories(vCaminhoPasta);

  // Caminho completo do banco
  vCaminhoBanco := IncludeTrailingPathDelimiter(vCaminhoPasta) + 'banco.db';

  vBancoExiste := FileExists(vCaminhoBanco);

  FDConnectionPrincipal.Connected := False;
  FDConnectionPrincipal.Params.Clear;
  FDConnectionPrincipal.DriverName := 'SQLite';
  FDConnectionPrincipal.Params.Database := vCaminhoBanco;
  FDConnectionPrincipal.LoginPrompt := False;
  FDConnectionPrincipal.Connected := True;

  // Configurações importantes SQLite
  FDConnectionPrincipal.ExecSQL('PRAGMA journal_mode=WAL;');
  FDConnectionPrincipal.ExecSQL('PRAGMA busy_timeout = 5000;');
  FDConnectionPrincipal.ExecSQL('PRAGMA foreign_keys = ON;');

  if not vBancoExiste then
  begin
    CriarEstruturaBanco;
  end
  else
  begin
    ValidarVersaoBanco;
  end;
end;

{ ============================= }
{ CRIAR ESTRUTURA }
{ ============================= }

procedure TDataModulePrincipal.CriarEstruturaBanco;
begin
  if not TabelaExiste('empresa') then
  begin
    FDConnectionPrincipal.ExecSQL(
      'CREATE TABLE empresa (' +
      'id INTEGER PRIMARY KEY AUTOINCREMENT,' +
      'nome_empresa VARCHAR(150) NOT NULL,' +
      'nome_razao VARCHAR(150),' +
      'cnpj VARCHAR(20),' +
      'cidade VARCHAR(100),' +
      'rua VARCHAR(150),' +
      'numero VARCHAR(20),' +
      'telefone VARCHAR(20),' +
      'logo VARCHAR(255))'
    );
  end;

  if not TabelaExiste('configuracao') then
  begin
    FDConnectionPrincipal.ExecSQL(
      'CREATE TABLE configuracao (' +
      'id INTEGER PRIMARY KEY AUTOINCREMENT,' +

      { Margens  }
      'margem_erro REAL DEFAULT 0,' +
      'porcentagem_lucro REAL DEFAULT 0,' +

      { Custos fixos por pedido     }
      'custo_embalagem REAL DEFAULT 0,' +
      'custo_acabamento REAL DEFAULT 0,' +
      'custo_fixo REAL DEFAULT 0,' +
      'tempo_preparacao_min REAL DEFAULT 0,' +

      { Energia   }
      'custo_kwh REAL DEFAULT 0,' +
      'potencia_watts REAL DEFAULT 0,' +

      { Depreciação  }
      'valor_impressora REAL DEFAULT 0,' +
      'vida_util_horas REAL DEFAULT 0,' +

      { Manutenção     }
      'custo_manutencao REAL DEFAULT 0,' +

      { Material       }
      'valor_filamento_kg REAL DEFAULT 0,' +
      'custo_grama_filamento REAL DEFAULT 0,' +

      { Resultado calculado  }
      'custo_hora_maquina REAL DEFAULT 0)'
    );
  end;


  if not TabelaExiste('pedido') then
  begin
    FDConnectionPrincipal.ExecSQL(
      'CREATE TABLE pedido (' +
      'id INTEGER PRIMARY KEY AUTOINCREMENT,' +
      'cliente_id INTEGER NOT NULL,' +
      'data DATETIME DEFAULT CURRENT_TIMESTAMP,' +
      'valor_total REAL DEFAULT 0,' +
      'observacao VARCHAR(300),' +
      'status VARCHAR(20),' +
      'FOREIGN KEY (cliente_id) REFERENCES cliente(id) ON DELETE RESTRICT)'
    );
  end;


  if not TabelaExiste('itempedido') then
  begin
    FDConnectionPrincipal.ExecSQL(
      'CREATE TABLE itempedido (' +
      'id INTEGER PRIMARY KEY AUTOINCREMENT,' +
      'pedido_id INTEGER NOT NULL,' +
      'produto_id INTEGER,' +  // opcional
      'descricao VARCHAR(150),' +
      'peso_gramas REAL,' +
      'tempo_horas REAL,' +
      'custo_material REAL,' +
      'custo_energia REAL,' +
      'custo_hora_maquina REAL,' +
      'custo_acabamento REAL,' +
      'custo_embalagem REAL,' +
      'margem_aplicada REAL,' +
      'custo_total REAL,' +
      'preco_venda REAL,' +
      'quantidade INTEGER DEFAULT 1,' +
      'FOREIGN KEY (pedido_id) REFERENCES pedido(id) ON DELETE CASCADE,' +
      'FOREIGN KEY (produto_id) REFERENCES produto(id))'
    );
  end;


  if not TabelaExiste('produto') then
  begin
    FDConnectionPrincipal.ExecSQL(
      'CREATE TABLE produto (' +
      'id INTEGER PRIMARY KEY AUTOINCREMENT,' +
      'descricao VARCHAR(150) NOT NULL,' +
      'peso_gramas REAL DEFAULT 0,' +
      'margem_lucro REAL  DEFAULT 0,' +
      'tempo_horas REAL  DEFAULT 0,' +
      'tipo_filamento VARCHAR(30),'+
      'observacao TEXT,'+
      'ativo INTEGER DEFAULT 1)'
    );
  end;

  if not TabelaExiste('estado') then
  begin
    FDConnectionPrincipal.ExecSQL(
      'CREATE TABLE estado (' +
      'id INTEGER PRIMARY KEY AUTOINCREMENT,' +
      'nome VARCHAR(100) NOT NULL,' +
      'uf VARCHAR(2) NOT NULL UNIQUE)'
    );

  FDConnectionPrincipal.ExecSQL(
    'INSERT INTO estado (nome, uf) VALUES ' +
    '(''Acre'', ''AC''),' +
    '(''Alagoas'', ''AL''),' +
    '(''Amapá'', ''AP''),' +
    '(''Amazonas'', ''AM''),' +
    '(''Bahia'', ''BA''),' +
    '(''Ceará'', ''CE''),' +
    '(''Distrito Federal'', ''DF''),' +
    '(''Espírito Santo'', ''ES''),' +
    '(''Goiás'', ''GO''),' +
    '(''Maranhão'', ''MA''),' +
    '(''Mato Grosso'', ''MT''),' +
    '(''Mato Grosso do Sul'', ''MS''),' +
    '(''Minas Gerais'', ''MG''),' +
    '(''Pará'', ''PA''),' +
    '(''Paraíba'', ''PB''),' +
    '(''Paraná'', ''PR''),' +
    '(''Pernambuco'', ''PE''),' +
    '(''Piauí'', ''PI''),' +
    '(''Rio de Janeiro'', ''RJ''),' +
    '(''Rio Grande do Norte'', ''RN''),' +
    '(''Rio Grande do Sul'', ''RS''),' +
    '(''Rondônia'', ''RO''),' +
    '(''Roraima'', ''RR''),' +
    '(''Santa Catarina'', ''SC''),' +
    '(''São Paulo'', ''SP''),' +
    '(''Sergipe'', ''SE''),' +
    '(''Tocantins'', ''TO'')'
  );
  end;

  if not TabelaExiste('endereco') then
  begin
    FDConnectionPrincipal.ExecSQL(
      'CREATE TABLE endereco (' +
      'id INTEGER PRIMARY KEY AUTOINCREMENT,' +
      'rua VARCHAR(150) NOT NULL,' +
      'numero VARCHAR(20),' +
      'bairro VARCHAR(100),' +
      'cep VARCHAR(15),' +
      'cidade VARCHAR(100) NOT NULL,' +
      'estado_id INTEGER NOT NULL,' +
      'FOREIGN KEY (estado_id) REFERENCES estado(id))'
    );
  end;

  if not TabelaExiste('cliente') then
  begin
    FDConnectionPrincipal.ExecSQL(
      'CREATE TABLE cliente (' +
      'id INTEGER PRIMARY KEY AUTOINCREMENT,' +
      'nome_cliente VARCHAR(150),' +
      'cpf VARCHAR(20),' +
      'telefone VARCHAR(20),' +
      'endereco_id INTEGER NOT NULL,' +
      'FOREIGN KEY (endereco_id) REFERENCES endereco(id) ON DELETE CASCADE)'
    );
  end;

  if not TabelaExiste('sistema') then
  begin
  FDConnectionPrincipal.ExecSQL(
    'CREATE TABLE sistema (' +
    'id INTEGER PRIMARY KEY AUTOINCREMENT,' +
    'versao REAL)'
  );
  InserirConfiguracaoPadrao;
  end;
end;

procedure TDataModulePrincipal.DataSourceListaClienteDataChange(Sender: TObject;
  Field: TField);
begin

end;

{ ============================= }
{ CONFIGURAÇÃO PADRÃO }
{ ============================= }

procedure TDataModulePrincipal.InserirConfiguracaoPadrao;
begin
  FDConnectionPrincipal.ExecSQL(
    'INSERT INTO sistema (' +
    'versao) VALUES (0.1)'
  );
end;

{ ============================= }
{ VALIDAÇÃO DE VERSAO }
{ ============================= }

procedure TDataModulePrincipal.ValidarVersaoBanco;
var
  vVersaoBanco: string;
begin
  if not TabelaExiste('sistema') then
  begin
    CriarEstruturaBanco;
    Exit;
  end;

  vVersaoBanco := ObterVersaoBanco;

  if vVersaoBanco <> VERSAO_SISTEMA then
  begin
    CriarEstruturaBanco; // valida tabelas
    AtualizarVersaoBanco;
  end;
end;

procedure TDataModulePrincipal.AtualizarVersaoBanco;
begin
  FDConnectionPrincipal.ExecSQL(
    'UPDATE sistema SET versao = :v',
    [VERSAO_SISTEMA]
  );
end;

function TDataModulePrincipal.ObterVersaoBanco: string;
var
  Q: TFDQuery;
begin
  Result := '';

  Q := TFDQuery.Create(nil);
  try
    Q.Connection := FDConnectionPrincipal;
    Q.SQL.Text := 'SELECT versao FROM sistema LIMIT 1';
    Q.Open;

    if not Q.IsEmpty then
      Result := Q.FieldByName('versao').AsString;
  finally
    Q.Free;
  end;
end;

function TDataModulePrincipal.TabelaExiste(ATabela: string): Boolean;
var
  Q: TFDQuery;
begin
  Q := TFDQuery.Create(nil);
  try
    Q.Connection := FDConnectionPrincipal;
    Q.SQL.Text :=
      'SELECT name FROM sqlite_master WHERE type=''table'' AND name=:t';
    Q.ParamByName('t').AsString := ATabela;
    Q.Open;

    Result := not Q.IsEmpty;
  finally
    Q.Free;
  end;
end;

function TDataModulePrincipal.ColunaExiste(ATabela, AColuna: string): Boolean;
var
  Q: TFDQuery;
begin
  Result := False;

  Q := TFDQuery.Create(nil);
  try
    Q.Connection := FDConnectionPrincipal;
    Q.SQL.Text := 'PRAGMA table_info(' + ATabela + ')';
    Q.Open;

    while not Q.Eof do
    begin
      if SameText(Q.FieldByName('name').AsString, AColuna) then
      begin
        Result := True;
        Break;
      end;
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

procedure TDataModulePrincipal.CriarColunaSeNaoExistir(
  ATabela, AColuna, ATipo: string);
begin
  if not ColunaExiste(ATabela, AColuna) then
  begin
    FDConnectionPrincipal.ExecSQL(
      Format('ALTER TABLE %s ADD COLUMN %s %s',
      [ATabela, AColuna, ATipo])
    );
  end;
end;
end.
