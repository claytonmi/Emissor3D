unit uCadastroDeClientes;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.ExtCtrls, Vcl.StdCtrls, Vcl.Buttons, UDataModule, uPesquisaClientes;

type
  TuCadastroCliente = class(TForm)
    Panel1: TPanel;
    Panel2: TPanel;
    BtSalvar: TBitBtn;
    BtEditar: TBitBtn;
    BtSair: TBitBtn;
    EdNomeCliente: TEdit;
    Label1: TLabel;
    Label2: TLabel;
    EdCPF: TEdit;
    EdTelefone: TEdit;
    Label3: TLabel;
    GroupBox1: TGroupBox;
    Label4: TLabel;
    EdCidade: TEdit;
    EdCep: TEdit;
    Label5: TLabel;
    Label6: TLabel;
    EdRua: TEdit;
    Label7: TLabel;
    EdNumero: TEdit;
    BtExcluis: TBitBtn;
    ComboBoxEstado: TComboBox;
    Label8: TLabel;
    Label9: TLabel;
    EdBairro: TEdit;
    procedure FormShow(Sender: TObject);
    procedure BtSalvarClick(Sender: TObject);
    procedure BtExcluisClick(Sender: TObject);
    procedure ComboBoxEstadoChange(Sender: TObject);
    procedure BtEditarClick(Sender: TObject);
    procedure CarregarCliente(AId: Integer);
    procedure BtSairClick(Sender: TObject);
  private
    FClienteId: Integer;
    procedure CarregarEstados;
    procedure LimparCampos;
    procedure SalvarCliente;
    { Private declarations }
  public
    { Public declarations }
  end;

var
  uCadastroCliente: TuCadastroCliente;

implementation

{$R *.dfm}

procedure TuCadastroCliente.BtEditarClick(Sender: TObject);
var
  FrmPesquisa: TuPesquisaCliente;
begin
  FrmPesquisa := TuPesquisaCliente.Create(nil);
  try
    if FrmPesquisa.ShowModal = mrOk then
    begin
      FClienteId := FrmPesquisa.ClienteSelecionadoId;
      CarregarCliente(FClienteId);
    end;
  finally
    FrmPesquisa.Free;
  end;
end;

procedure TuCadastroCliente.BtExcluisClick(Sender: TObject);
begin
  if FClienteId = 0 then
  begin
    ShowMessage('Selecione um cliente para excluir.');
    Exit;
  end;

  if MessageDlg('Deseja excluir este cliente?',
    mtConfirmation, [mbYes, mbNo], 0) = mrYes then
  begin
    DataModulePrincipal.FDConnectionPrincipal.ExecSQL(
      'DELETE FROM cliente WHERE id = :id',
      [FClienteId]
    );

    ShowMessage('Cliente excluído.');
    LimparCampos;
  end;
end;

procedure TuCadastroCliente.BtSairClick(Sender: TObject);
begin
  close;
end;

procedure TuCadastroCliente.BtSalvarClick(Sender: TObject);
begin
  SalvarCliente;
end;

procedure TuCadastroCliente.CarregarEstados;
begin
  ComboBoxEstado.Items.Clear;

  DataModulePrincipal.FDConnectionPrincipal.ExecSQL('PRAGMA foreign_keys = ON;');

  with DataModulePrincipal.FDQueryEmpresa do
  begin
    Close;
    SQL.Text := 'SELECT id, nome FROM estado ORDER BY nome';
    Open;

    while not Eof do
    begin
      ComboBoxEstado.Items.AddObject(
        FieldByName('nome').AsString,
        TObject(FieldByName('id').AsInteger)
      );
      Next;
    end;
  end;
end;

procedure TuCadastroCliente.ComboBoxEstadoChange(Sender: TObject);
var
  EstadoId: Integer;
begin
  if ComboBoxEstado.ItemIndex = -1 then Exit;

  EstadoId :=
    Integer(ComboBoxEstado.Items.Objects[ComboBoxEstado.ItemIndex]);

end;

procedure TuCadastroCliente.FormShow(Sender: TObject);
begin
  FClienteId := 0;
  CarregarEstados;
  BtSalvar.Caption := 'Salvar';
end;

procedure TuCadastroCliente.LimparCampos;
begin
  EdNomeCliente.Clear;
  EdCPF.Clear;
  EdTelefone.Clear;
  EdCidade.Clear;
  EdCep.Clear;
  EdBairro.Clear;
  EdRua.Clear;
  EdNumero.Clear;
  ComboBoxEstado.ItemIndex := -1;

  FClienteId := 0;
  EdNomeCliente.SetFocus;
end;

procedure TuCadastroCliente.SalvarCliente;
var
  EstadoId, EnderecoId: Integer;
begin
  if ComboBoxEstado.ItemIndex = -1 then
  begin
    ShowMessage('Selecione um estado.');
    Exit;
  end;

  if Trim(EdCidade.Text) = '' then
  begin
    ShowMessage('Informe a cidade.');
    Exit;
  end;

  if Trim(EdNomeCliente.Text) = '' then
  begin
    ShowMessage('Informe o nome do cliente.');
    Exit;
  end;

  EstadoId :=
    Integer(ComboBoxEstado.Items.Objects[ComboBoxEstado.ItemIndex]);

  DataModulePrincipal.FDConnectionPrincipal.StartTransaction;
  try

    { ============================= }
    { 🔹 NOVO CLIENTE }
    { ============================= }

    if FClienteId = 0 then
    begin
      // Inserir endereço
      DataModulePrincipal.FDQueryEndereco.SQL.Text :=
        'INSERT INTO endereco ' +
        '(rua, numero, bairro, cep, cidade, estado_id) ' +
        'VALUES (:r, :nu, :b, :cep, :cid, :est)';

      DataModulePrincipal.FDQueryEndereco.ParamByName('r').AsString := Trim(EdRua.Text);
      DataModulePrincipal.FDQueryEndereco.ParamByName('nu').AsString := Trim(EdNumero.Text);
      DataModulePrincipal.FDQueryEndereco.ParamByName('b').AsString := Trim(EdBairro.Text);
      DataModulePrincipal.FDQueryEndereco.ParamByName('cep').AsString := Trim(EdCep.Text);
      DataModulePrincipal.FDQueryEndereco.ParamByName('cid').AsString := Trim(EdCidade.Text);
      DataModulePrincipal.FDQueryEndereco.ParamByName('est').AsInteger := EstadoId;
      DataModulePrincipal.FDQueryEndereco.ExecSQL;

      EnderecoId :=
        DataModulePrincipal.FDConnectionPrincipal.ExecSQLScalar(
          'SELECT last_insert_rowid()'
        );

      // Inserir cliente
      DataModulePrincipal.FDQueryCliente.SQL.Text :=
        'INSERT INTO cliente ' +
        '(nome_cliente, cpf, telefone, endereco_id) ' +
        'VALUES (:n, :cpf, :t, :end)';

      DataModulePrincipal.FDQueryCliente.ParamByName('n').AsString := Trim(EdNomeCliente.Text);
      DataModulePrincipal.FDQueryCliente.ParamByName('cpf').AsString := Trim(EdCPF.Text);
      DataModulePrincipal.FDQueryCliente.ParamByName('t').AsString := Trim(EdTelefone.Text);
      DataModulePrincipal.FDQueryCliente.ParamByName('end').AsInteger := EnderecoId;
      DataModulePrincipal.FDQueryCliente.ExecSQL;
    end
    else
    begin
      { ============================= }
      { 🔹 EDITANDO CLIENTE EXISTENTE }
      { ============================= }

      // Atualizar endereço
      DataModulePrincipal.FDQueryEndereco.SQL.Text :=
        'UPDATE endereco SET ' +
        'rua = :r, numero = :nu, bairro = :b, cep = :cep, ' +
        'cidade = :cid, estado_id = :est ' +
        'WHERE id = (SELECT endereco_id FROM cliente WHERE id = :cli)';

      DataModulePrincipal.FDQueryEndereco.ParamByName('r').AsString := Trim(EdRua.Text);
      DataModulePrincipal.FDQueryEndereco.ParamByName('nu').AsString := Trim(EdNumero.Text);
      DataModulePrincipal.FDQueryEndereco.ParamByName('b').AsString := Trim(EdBairro.Text);
      DataModulePrincipal.FDQueryEndereco.ParamByName('cep').AsString := Trim(EdCep.Text);
      DataModulePrincipal.FDQueryEndereco.ParamByName('cid').AsString := Trim(EdCidade.Text);
      DataModulePrincipal.FDQueryEndereco.ParamByName('est').AsInteger := EstadoId;
      DataModulePrincipal.FDQueryEndereco.ParamByName('cli').AsInteger := FClienteId;
      DataModulePrincipal.FDQueryEndereco.ExecSQL;

      // Atualizar cliente
      DataModulePrincipal.FDQueryCliente.SQL.Text :=
        'UPDATE cliente SET ' +
        'nome_cliente = :n, cpf = :cpf, telefone = :t ' +
        'WHERE id = :id';

      DataModulePrincipal.FDQueryCliente.ParamByName('n').AsString := Trim(EdNomeCliente.Text);
      DataModulePrincipal.FDQueryCliente.ParamByName('cpf').AsString := Trim(EdCPF.Text);
      DataModulePrincipal.FDQueryCliente.ParamByName('t').AsString := Trim(EdTelefone.Text);
      DataModulePrincipal.FDQueryCliente.ParamByName('id').AsInteger := FClienteId;
      DataModulePrincipal.FDQueryCliente.ExecSQL;
    end;

    DataModulePrincipal.FDConnectionPrincipal.Commit;

    ShowMessage('Cliente salvo com sucesso!');
    LimparCampos;
    BtSalvar.Caption := 'Salvar';

  except
    DataModulePrincipal.FDConnectionPrincipal.Rollback;
    ShowMessage('Erro ao salvar cliente.');
    raise;
  end;
end;



procedure TuCadastroCliente.CarregarCliente(AId: Integer);
begin
  DataModulePrincipal.FDQueryPesquisaCliente.Close;
  DataModulePrincipal.FDQueryPesquisaCliente.SQL.Text :=
    'SELECT c.*, e.rua, e.numero, e.bairro, e.cep, e.cidade, e.estado_id ' +
    'FROM cliente c ' +
    'JOIN endereco e ON c.endereco_id = e.id ' +
    'WHERE c.id = :id';

  DataModulePrincipal.FDQueryPesquisaCliente.ParamByName('id').AsInteger := AId;
  DataModulePrincipal.FDQueryPesquisaCliente.Open;

  if not DataModulePrincipal.FDQueryPesquisaCliente.IsEmpty then
  begin
    EdNomeCliente.Text :=
      DataModulePrincipal.FDQueryPesquisaCliente.FieldByName('nome_cliente').AsString;

    EdCPF.Text :=
      DataModulePrincipal.FDQueryPesquisaCliente.FieldByName('cpf').AsString;

    EdTelefone.Text :=
      DataModulePrincipal.FDQueryPesquisaCliente.FieldByName('telefone').AsString;

    EdRua.Text :=
      DataModulePrincipal.FDQueryPesquisaCliente.FieldByName('rua').AsString;

    EdNumero.Text :=
      DataModulePrincipal.FDQueryPesquisaCliente.FieldByName('numero').AsString;

    EdBairro.Text :=
      DataModulePrincipal.FDQueryPesquisaCliente.FieldByName('bairro').AsString;

    EdCep.Text :=
      DataModulePrincipal.FDQueryPesquisaCliente.FieldByName('cep').AsString;

    EdCidade.Text :=
      DataModulePrincipal.FDQueryPesquisaCliente.FieldByName('cidade').AsString;

    ComboBoxEstado.ItemIndex :=
      ComboBoxEstado.Items.IndexOfObject(
        TObject(DataModulePrincipal.FDQueryPesquisaCliente.FieldByName('estado_id').AsInteger)
      );

      BtSalvar.Caption := 'Atualizar';
  end;
end;


end.
