unit uCadastroProdutos;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.ExtCtrls, Vcl.StdCtrls, Vcl.Buttons, UDataModule, uPesquisaProdutos;

type
  TuCadastroProduto = class(TForm)
    Panel1: TPanel;
    Panel2: TPanel;
    EdDescricao: TEdit;
    EdPesoEmGramas: TEdit;
    EdTempoHoras: TEdit;
    CheckBoxAtivo: TCheckBox;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    BtSalvar: TBitBtn;
    BtAlterar: TBitBtn;
    BitBtn5: TBitBtn;
    Label4: TLabel;
    EdMargemLucro: TEdit;
    Label5: TLabel;
    Label6: TLabel;
    MemoOBS: TMemo;
    ComboTipoFilamento: TComboBox;
    procedure BtSalvarClick(Sender: TObject);
    procedure SalvarProduto;
    procedure LimparCampos;
    procedure EdPesoEmGramasKeyPress(Sender: TObject; var Key: Char);
    procedure EdPesoEmGramasExit(Sender: TObject);
    procedure EdTempoHorasKeyPress(Sender: TObject; var Key: Char);
    procedure EdTempoHorasExit(Sender: TObject);
    procedure EdMargemLucroKeyPress(Sender: TObject; var Key: Char);
    procedure EdMargemLucroExit(Sender: TObject);
    procedure CarregarTiposFilamento;
    procedure BtAlterarClick(Sender: TObject);
    procedure CarregarProduto(AId: Integer);
    procedure EdDescricaoExit(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure EdDescricaoChange(Sender: TObject);
    procedure BitBtn5Click(Sender: TObject);
  private
    FProdutoId: Integer;
    { Private declarations }
  public
    { Public declarations }
  end;

var
  uCadastroProduto: TuCadastroProduto;

implementation

{$R *.dfm}

procedure TuCadastroProduto.BitBtn5Click(Sender: TObject);
begin
  close;
end;

procedure TuCadastroProduto.BtAlterarClick(Sender: TObject);
var
  FrmPesquisa: TuPesquisaProduto;
begin
  FrmPesquisa := TuPesquisaProduto.Create(nil);
  try
    if FrmPesquisa.ShowModal = mrOk then
    begin
      FProdutoId := FrmPesquisa.ProdutoSelecionadoId;

      CarregarProduto(FProdutoId);

      BtSalvar.Caption := 'Atualizar';
    end;
  finally
    FrmPesquisa.Free;
  end;
end;

procedure TuCadastroProduto.CarregarProduto(AId: Integer);
begin
  DataModulePrincipal.FDQueryProduto.Close;
  DataModulePrincipal.FDQueryProduto.SQL.Text :=
    'SELECT * FROM produto WHERE id = :id';

  DataModulePrincipal.FDQueryProduto.ParamByName('id').AsInteger := AId;
  DataModulePrincipal.FDQueryProduto.Open;

  if not DataModulePrincipal.FDQueryProduto.IsEmpty then
  begin
    EdDescricao.Text :=
      DataModulePrincipal.FDQueryProduto.FieldByName('descricao').AsString;

    EdPesoEmGramas.Text :=
      DataModulePrincipal.FDQueryProduto.FieldByName('peso_gramas').AsString;

    EdTempoHoras.Text :=
      DataModulePrincipal.FDQueryProduto.FieldByName('tempo_horas').AsString;

    EdMargemLucro.Text :=
      DataModulePrincipal.FDQueryProduto.FieldByName('margem_lucro').AsString;

    ComboTipoFilamento.ItemIndex :=
      ComboTipoFilamento.Items.IndexOf(
        DataModulePrincipal.FDQueryProduto.FieldByName('tipo_filamento').AsString
      );

    MemoObs.Text :=
      DataModulePrincipal.FDQueryProduto.FieldByName('observacao').AsString;

    CheckBoxAtivo.Checked :=
      DataModulePrincipal.FDQueryProduto.FieldByName('ativo').AsInteger = 1;
  end;
end;

procedure TuCadastroProduto.BtSalvarClick(Sender: TObject);
begin
  SalvarProduto;
end;

procedure TuCadastroProduto.EdDescricaoChange(Sender: TObject);
begin
  if Trim(EdDescricao.Text) <> '' then
  begin
    if ComboTipoFilamento.Items.Count = 0 then
      CarregarTiposFilamento;

    ComboTipoFilamento.Enabled := True;
  end
  else
  begin
    ComboTipoFilamento.Items.Clear;
    ComboTipoFilamento.Enabled := False;
  end;
end;

procedure TuCadastroProduto.EdDescricaoExit(Sender: TObject);
begin
  if Trim(EdDescricao.Text) <> '' then
    begin
      if ComboTipoFilamento.Items.Count = 0 then
        CarregarTiposFilamento;

      ComboTipoFilamento.Enabled := True;
    end
    else
    begin
      ComboTipoFilamento.Items.Clear;
      ComboTipoFilamento.Enabled := False;
    end;
end;

procedure TuCadastroProduto.EdMargemLucroExit(Sender: TObject);
var
  Margem: Double;
begin
  if Trim(EdMargemLucro.Text) = '' then Exit;

  if not TryStrToFloat(EdMargemLucro.Text, Margem) then
  begin
    ShowMessage('Margem inválida.');
    EdMargemLucro.SetFocus;
    Exit;
  end;

  if (Margem < 0) or (Margem > 500) then
  begin
    ShowMessage('Margem deve estar entre 0 e 500%.');
    EdMargemLucro.SetFocus;
    Exit;
  end;

  EdMargemLucro.Text := FormatFloat('0.00', Margem);
end;

procedure TuCadastroProduto.EdMargemLucroKeyPress(Sender: TObject;
  var Key: Char);
begin
  if not (Key in ['0'..'9', ',', #8]) then
    Key := #0;

  if (Key = ',') and (Pos(',', EdMargemLucro.Text) > 0) then
    Key := #0;
end;

procedure TuCadastroProduto.EdPesoEmGramasExit(Sender: TObject);
var
  Peso: Double;
begin
  if Trim(EdPesoEmGramas.Text) = '' then Exit;

  if not TryStrToFloat(EdPesoEmGramas.Text, Peso) then
  begin
    ShowMessage('Peso inválido.');
    EdPesoEmGramas.SetFocus;
    Exit;
  end;

  if (Peso < 0.01) or (Peso > 10000) then
  begin
    ShowMessage('Peso deve estar entre 0.01 e 10000 gramas.');
    EdPesoEmGramas.SetFocus;
  end;
end;

procedure TuCadastroProduto.EdPesoEmGramasKeyPress(Sender: TObject;
  var Key: Char);
begin
  // Permite números, vírgula e backspace
  if not (Key in ['0'..'9', ',', #8]) then
    Key := #0;

  // Impede mais de uma vírgula
  if (Key = ',') and (Pos(',', EdPesoEmGramas.Text) > 0) then
    Key := #0;
end;

procedure TuCadastroProduto.EdTempoHorasExit(Sender: TObject);
var
  Tempo: Double;
begin
  if Trim(EdTempoHoras.Text) = '' then Exit;

  if not TryStrToFloat(EdTempoHoras.Text, Tempo) then
  begin
    ShowMessage('Tempo inválido.');
    EdTempoHoras.SetFocus;
    Exit;
  end;

  if (Tempo < 0.01) or (Tempo > 200) then
  begin
    ShowMessage('Tempo deve estar entre 0.01 e 200 horas.');
    EdTempoHoras.SetFocus;
    Exit;
  end;

  // Formata para 2 casas decimais
  EdTempoHoras.Text := FormatFloat('0.00', Tempo);
end;

procedure TuCadastroProduto.EdTempoHorasKeyPress(Sender: TObject;
  var Key: Char);
begin
  // Permite números, vírgula e backspace
  if not (Key in ['0'..'9', ',', #8]) then
    Key := #0;

  // Impede mais de uma vírgula
  if (Key = ',') and (Pos(',', EdTempoHoras.Text) > 0) then
    Key := #0;
end;

procedure TuCadastroProduto.FormShow(Sender: TObject);
begin
ComboTipoFilamento.Enabled := False;
ComboTipoFilamento.Items.Clear;
end;

procedure TuCadastroProduto.LimparCampos;
begin
  EdDescricao.Clear;
  EdPesoEmGramas.Clear;
  EdTempoHoras.Clear;
  EdMargemLucro.Clear;
  ComboTipoFilamento.Items.Clear;
  MemoObs.Clear;
  CheckBoxAtivo.Checked := True;

  FProdutoId := 0;
  BtSalvar.Caption := 'Salvar';

  EdDescricao.SetFocus;
end;

procedure TuCadastroProduto.SalvarProduto;
var
  Peso, Tempo, Margem: Double;
begin
  { ============================= }
  { 🔹 VALIDAÇÕES }
  { ============================= }

  if Trim(EdDescricao.Text) = '' then
  begin
    ShowMessage('Informe a descrição do produto.');
    EdDescricao.SetFocus;
    Exit;
  end;

  if not TryStrToFloat(EdPesoEmGramas.Text, Peso) then
  begin
    ShowMessage('Peso inválido.');
    EdPesoEmGramas.SetFocus;
    Exit;
  end;

  if not TryStrToFloat(EdTempoHoras.Text, Tempo) then
  begin
    ShowMessage('Tempo inválido.');
    EdTempoHoras.SetFocus;
    Exit;
  end;

  if Trim(EdMargemLucro.Text) <> '' then
  begin
    if not TryStrToFloat(EdMargemLucro.Text, Margem) then
    begin
      ShowMessage('Margem inválida.');
      EdMargemLucro.SetFocus;
      Exit;
    end;
  end
  else
    Margem := 0; // ou NULL dependendo da sua regra

  { ============================= }
  { 🔹 INSERT OU UPDATE }
  { ============================= }

  if FProdutoId = 0 then
  begin
    // 🔹 NOVO PRODUTO
    DataModulePrincipal.FDQueryProduto.Close;
    DataModulePrincipal.FDQueryProduto.SQL.Text :=
      'INSERT INTO produto ' +
      '(descricao, peso_gramas, tempo_horas, margem_lucro, tipo_filamento, observacao, ativo) ' +
      'VALUES (:d, :p, :t, :m, :f, :o, :a)';

    ShowMessage('Produto cadastrado com sucesso!');
  end
  else
  begin
    // 🔹 UPDATE
    DataModulePrincipal.FDQueryProduto.Close;
    DataModulePrincipal.FDQueryProduto.SQL.Text :=
      'UPDATE produto SET ' +
      'descricao = :d, ' +
      'peso_gramas = :p, ' +
      'tempo_horas = :t, ' +
      'margem_lucro = :m, ' +
      'tipo_filamento = :f, ' +
      'observacao = :o, ' +
      'ativo = :a ' +
      'WHERE id = :id';

    DataModulePrincipal.FDQueryProduto.ParamByName('id').AsInteger := FProdutoId;

    ShowMessage('Produto atualizado com sucesso!');
  end;

  { ============================= }
  { 🔹 PARAMETROS }
  { ============================= }

  DataModulePrincipal.FDQueryProduto.ParamByName('d').AsString :=
    Trim(EdDescricao.Text);

  DataModulePrincipal.FDQueryProduto.ParamByName('p').AsFloat := Peso;
  DataModulePrincipal.FDQueryProduto.ParamByName('t').AsFloat := Tempo;
  DataModulePrincipal.FDQueryProduto.ParamByName('m').AsFloat := Margem;
  DataModulePrincipal.FDQueryProduto.ParamByName('f').AsString :=
    ComboTipoFilamento.Text;
  DataModulePrincipal.FDQueryProduto.ParamByName('o').AsString :=
    Trim(MemoObs.Text);
  DataModulePrincipal.FDQueryProduto.ParamByName('a').AsInteger :=
    Ord(CheckBoxAtivo.Checked);

  DataModulePrincipal.FDQueryProduto.ExecSQL;

  { ============================= }
  { 🔹 LIMPAR E RESETAR }
  { ============================= }

  LimparCampos;
end;


procedure TuCadastroProduto.CarregarTiposFilamento;
begin
  ComboTipoFilamento.Items.Clear;

  ComboTipoFilamento.Items.Add('PLA');
  ComboTipoFilamento.Items.Add('PLA+');
  ComboTipoFilamento.Items.Add('ABS');
  ComboTipoFilamento.Items.Add('PETG');
  ComboTipoFilamento.Items.Add('TPU');
  ComboTipoFilamento.Items.Add('Nylon');
  ComboTipoFilamento.Items.Add('ASA');
  ComboTipoFilamento.Items.Add('PC (Policarbonato)');
  ComboTipoFilamento.Items.Add('HIPS');
  ComboTipoFilamento.Items.Add('PVA');
  ComboTipoFilamento.Items.Add('Carbon Fiber (CF)');
  ComboTipoFilamento.Items.Add('PLA Silk');
  ComboTipoFilamento.Items.Add('PLA Wood');
  ComboTipoFilamento.Items.Add('PLA Glow');
  ComboTipoFilamento.Items.Add('Flexible');
  ComboTipoFilamento.Items.Add('Resina UV');
  ComboTipoFilamento.Items.Add('Outro');

  ComboTipoFilamento.ItemIndex := 0; // opcional
end;


end.
