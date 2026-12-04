program TestesNucleo;

{ Testes do núcleo (cálculo, banco, migração, documentos).
  Usa bancos temporários; não toca no banco real do usuário. }

{$APPTYPE CONSOLE}

uses
  Winapi.Windows, System.SysUtils, System.IOUtils, System.Math,
  FireDAC.Comp.Client,
  uUtil in '..\core\uUtil.pas',
  uCalculo in '..\core\uCalculo.pas',
  uBanco in '..\core\uBanco.pas',
  uServicos in '..\core\uServicos.pas';

var
  Falhas: Integer = 0;
  Total: Integer = 0;

procedure Checar(Cond: Boolean; const Nome: string);
begin
  Inc(Total);
  if Cond then
    Writeln('  ok   ', Nome)
  else
  begin
    Inc(Falhas);
    Writeln('  FALHA ', Nome);
  end;
end;

function Perto(A, B: Double): Boolean;
begin
  Result := Abs(A - B) < 0.005;
end;

procedure TestarCalculo;
var
  P: TParamsCusto;
  R: TResultadoCusto;
begin
  Writeln('Cálculo');
  P.Limpar;
  P.PesoG := 100; P.PrecoKg := 120;           // material 12,00
  P.TempoH := 5; P.PotenciaW := 200; P.CustoKwh := 1;  // energia 1,00
  P.ValorImpressora := 3000; P.VidaUtilH := 6000;      // depreciação 2,50
  P.ManutencaoH := 0.2;                                 // manutenção 1,00
  P.TaxaFalhaPct := 10;                                 // falhas 1,65
  P.MaoObraMin := 30; P.ValorHoraMaoObra := 20;         // mão de obra 10,00
  P.Extras := 2;
  P.MargemPct := 100;
  P.ImpostosPct := 0;
  P.Quantidade := 3;
  R := CalcularCusto(P);
  Checar(Perto(R.Material, 12), 'material');
  Checar(Perto(R.Energia, 1), 'energia');
  Checar(Perto(R.Depreciacao, 2.5), 'depreciação');
  Checar(Perto(R.Manutencao, 1), 'manutenção');
  Checar(Perto(R.Falhas, 1.65), 'falhas');
  Checar(Perto(R.MaoObra, 10), 'mão de obra');
  Checar(Perto(R.CustoUnit, 28.15), 'custo unitário');
  Checar(Perto(R.PrecoUnit, 56.30), 'preço com margem 100%');
  Checar(Perto(R.PrecoTotal, 168.90), 'total x3');

  P.ImpostosPct := 10;
  R := CalcularCusto(P);
  Checar(Perto(R.PrecoUnit, 62.56), 'preço com 10% de impostos (divisor)');
  Checar(Perto(R.Lucro, R.PrecoUnit - R.Impostos - R.CustoUnit), 'lucro consistente');

  P.Arredondar := True;
  R := CalcularCusto(P);
  Checar(Perto(R.PrecoUnit, 63.00), 'arredondamento para R$ 0,50');

  R := AplicarPrecoManual(R, 80, 10);
  Checar(Perto(R.Lucro, 80 - 8 - 28.15), 'preço manual recalcula lucro');

  Checar(Perto(ParseNum('1.234,56'), 1234.56), 'ParseNum pt-BR');
  Checar(Perto(ParseNum('12.5'), 12.5), 'ParseNum ponto');
  Checar(Perto(ParseNum('R$ 7,90'), 7.9), 'ParseNum moeda');
  Checar(FormatarDocumento('12345678901') = '123.456.789-01', 'formata CPF');
end;

procedure TestarBancoNovo(const Arq: string);
var
  D: TDocumento;
  Pid, ClienteId: Integer;
  It: TItemDoc;
  L: TDocumento;
begin
  Writeln('Banco novo');
  Banco := TBanco.Create;
  try
    Banco.Inicializar(Arq);
    Checar(VInt(Banco.Escalar('SELECT COUNT(*) FROM material')) > 0, 'materiais iniciais');
    Checar(Banco.Config.MargemPadrao = 100, 'config padrão');

    Banco.Exec('INSERT INTO cliente (nome, telefone) VALUES (''Maria Teste'', ''11999990000'')');
    ClienteId := Banco.UltimoId;

    D := NovoDocumento(TIPO_ORCAMENTO);
    D.ClienteId := ClienteId;
    D.Desconto := 5;
    D.Frete := 10;
    D.Embalagem := 3;
    It := Default(TItemDoc);
    It.Descricao := 'Vaso geométrico';
    It.P := ParamsPadrao;
    It.P.PesoG := 80; It.P.PrecoKg := 100; It.P.TempoH := 4; It.P.Quantidade := 2;
    D.Itens := [It];
    SalvarDocumento(D);
    Checar(D.Numero = 1, 'numeração ORC-0001');

    L := CarregarDocumento(D.Id);
    Checar(Length(L.Itens) = 1, 'item persistido');
    Checar(Perto(L.Total, D.Total), 'total recalculado igual');
    Checar(L.Itens[0].Descricao = 'Vaso geométrico', 'acentos preservados');

    Pid := ConverterEmPedido(D.Id);
    L := CarregarDocumento(Pid);
    Checar((L.Tipo = TIPO_PEDIDO) and (L.Numero = 1), 'convertido em PED-0001');
    Checar(Perto(L.Total, D.Total), 'pedido mantém total');
    Checar(VStr(Banco.Escalar('SELECT status FROM documento WHERE id = :i', [D.Id])) = 'Convertido',
      'orçamento marcado como convertido');

    Pid := DuplicarDocumento(D.Id);
    Checar(CarregarDocumento(Pid).Numero = 2, 'duplicar gera ORC-0002');
    ExcluirDocumento(Pid);
    Checar(VInt(Banco.Escalar('SELECT COUNT(*) FROM documento_item WHERE documento_id = :i', [Pid])) = 0,
      'excluir remove itens');
  finally
    FreeAndNil(Banco);
  end;
end;

procedure TestarMigracao(const Arq: string);
var
  C: TFDConnection;
begin
  Writeln('Migração do banco 0.1');
  C := TFDConnection.Create(nil);
  try
    C.DriverName := 'SQLite';
    C.Params.Values['Database'] := Arq;
    C.LoginPrompt := False;
    C.Connected := True;
    C.ExecSQL('CREATE TABLE empresa (id INTEGER PRIMARY KEY AUTOINCREMENT, nome_empresa VARCHAR(150) NOT NULL, nome_razao VARCHAR(150), cnpj VARCHAR(20), cidade VARCHAR(100), rua VARCHAR(150), numero VARCHAR(20), telefone VARCHAR(20), logo VARCHAR(255))');
    C.ExecSQL('CREATE TABLE configuracao (id INTEGER PRIMARY KEY AUTOINCREMENT, margem_erro REAL DEFAULT 0, porcentagem_lucro REAL DEFAULT 0, custo_embalagem REAL DEFAULT 0, custo_acabamento REAL DEFAULT 0, custo_fixo REAL DEFAULT 0, tempo_preparacao_min REAL DEFAULT 0, custo_kwh REAL DEFAULT 0, potencia_watts REAL DEFAULT 0, valor_impressora REAL DEFAULT 0, vida_util_horas REAL DEFAULT 0, custo_manutencao REAL DEFAULT 0, valor_filamento_kg REAL DEFAULT 0, custo_grama_filamento REAL DEFAULT 0, custo_hora_maquina REAL DEFAULT 0)');
    C.ExecSQL('CREATE TABLE estado (id INTEGER PRIMARY KEY AUTOINCREMENT, nome VARCHAR(100) NOT NULL, uf VARCHAR(2) NOT NULL UNIQUE)');
    C.ExecSQL('CREATE TABLE endereco (id INTEGER PRIMARY KEY AUTOINCREMENT, rua VARCHAR(150) NOT NULL, numero VARCHAR(20), bairro VARCHAR(100), cep VARCHAR(15), cidade VARCHAR(100) NOT NULL, estado_id INTEGER NOT NULL, FOREIGN KEY (estado_id) REFERENCES estado(id))');
    C.ExecSQL('CREATE TABLE cliente (id INTEGER PRIMARY KEY AUTOINCREMENT, nome_cliente VARCHAR(150), cpf VARCHAR(20), telefone VARCHAR(20), endereco_id INTEGER NOT NULL, FOREIGN KEY (endereco_id) REFERENCES endereco(id) ON DELETE CASCADE)');
    C.ExecSQL('CREATE TABLE produto (id INTEGER PRIMARY KEY AUTOINCREMENT, descricao VARCHAR(150) NOT NULL, peso_gramas REAL DEFAULT 0, margem_lucro REAL DEFAULT 0, tempo_horas REAL DEFAULT 0, tipo_filamento VARCHAR(30), observacao TEXT, ativo INTEGER DEFAULT 1)');
    C.ExecSQL('CREATE TABLE pedido (id INTEGER PRIMARY KEY AUTOINCREMENT, cliente_id INTEGER NOT NULL, data DATETIME DEFAULT CURRENT_TIMESTAMP, valor_total REAL DEFAULT 0, observacao VARCHAR(300), status VARCHAR(20), FOREIGN KEY (cliente_id) REFERENCES cliente(id) ON DELETE RESTRICT)');
    C.ExecSQL('CREATE TABLE itempedido (id INTEGER PRIMARY KEY AUTOINCREMENT, pedido_id INTEGER NOT NULL, produto_id INTEGER, descricao VARCHAR(150), peso_gramas REAL, tempo_horas REAL, custo_material REAL, custo_energia REAL, custo_hora_maquina REAL, custo_acabamento REAL, custo_embalagem REAL, margem_aplicada REAL, custo_total REAL, preco_venda REAL, quantidade INTEGER DEFAULT 1)');
    C.ExecSQL('CREATE TABLE sistema (id INTEGER PRIMARY KEY AUTOINCREMENT, versao REAL)');
    C.ExecSQL('INSERT INTO sistema (versao) VALUES (0.1)');
    C.ExecSQL('INSERT INTO estado (nome, uf) VALUES (''São Paulo'', ''SP'')');
    C.ExecSQL('INSERT INTO endereco (rua, numero, cidade, estado_id) VALUES (''Rua A'', ''10'', ''Campinas'', 1)');
    C.ExecSQL('INSERT INTO cliente (nome_cliente, cpf, telefone, endereco_id) VALUES (''João Antigo'', ''123'', ''1999'', 1)');
    C.ExecSQL('INSERT INTO produto (descricao, peso_gramas, tempo_horas, margem_lucro) VALUES (''Chaveiro'', 10, 0.5, 80)');
    C.ExecSQL('INSERT INTO configuracao (margem_erro, porcentagem_lucro, custo_kwh, potencia_watts, valor_filamento_kg) VALUES (5, 60, 0.8, 300, 99)');
    C.ExecSQL('INSERT INTO empresa (nome_empresa, cnpj) VALUES (''Loja 3D Antiga'', ''00.000.000/0001-00'')');
    C.ExecSQL('INSERT INTO pedido (cliente_id, status) VALUES (1, ''ABERTO'')');
    C.ExecSQL('INSERT INTO itempedido (pedido_id, descricao, preco_venda, custo_total, quantidade) VALUES (1, ''Chaveiro'', 15, 5, 4)');
  finally
    C.Free;
  end;

  Banco := TBanco.Create;
  try
    Banco.Inicializar(Arq);
    Checar(VStr(Banco.Escalar('SELECT nome || ''|'' || cidade || ''|'' || uf FROM cliente WHERE id = 1')) = 'João Antigo|Campinas|SP',
      'cliente + endereço migrados');
    Checar(Perto(VNum(Banco.Escalar('SELECT margem FROM produto WHERE id = 1')), 80), 'produto migrado');
    Checar(Perto(Banco.Config.MargemPadrao, 60) and Perto(Banco.Config.TaxaFalha, 5), 'configuração migrada');
    Checar(VStr(Banco.Escalar('SELECT nome_fantasia FROM empresa WHERE id = 1')) = 'Loja 3D Antiga', 'empresa migrada');
    Checar(Perto(VNum(Banco.Escalar('SELECT total FROM documento WHERE id = 1')), 60), 'pedido antigo com total');
    Checar(VInt(Banco.Escalar('SELECT COUNT(*) FROM sqlite_master WHERE name IN (''endereco'',''estado'',''pedido'',''itempedido'')')) = 0,
      'tabelas antigas removidas');
    Checar(VInt(Banco.Escalar('SELECT COUNT(*) FROM material')) = 1, 'material criado da config antiga');
  finally
    FreeAndNil(Banco);
  end;
  // Reabrir não deve migrar de novo
  Banco := TBanco.Create;
  try
    Banco.Inicializar(Arq);
    Checar(VInt(Banco.Escalar('SELECT COUNT(*) FROM cliente')) = 1, 'reabertura idempotente');
  finally
    FreeAndNil(Banco);
  end;
end;

var
  Pasta: string;
begin
  FormatSettings := TFormatSettings.Create('pt-BR');
  Pasta := TPath.Combine(TPath.GetTempPath, 'Emissor3DTestes_' + IntToStr(GetTickCount64));
  ForceDirectories(Pasta);
  try
    try
      TestarCalculo;
      TestarBancoNovo(TPath.Combine(Pasta, 'novo.db'));
      TestarMigracao(TPath.Combine(Pasta, 'antigo.db'));
    except
      on E: Exception do
      begin
        Inc(Falhas);
        Writeln('EXCEÇÃO: ', E.ClassName, ': ', E.Message);
      end;
    end;
  finally
    TDirectory.Delete(Pasta, True);
  end;
  Writeln;
  Writeln(Format('%d testes, %d falhas', [Total, Falhas]));
  if Falhas > 0 then
    ExitCode := 1;
end.
