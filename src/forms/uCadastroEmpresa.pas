unit uCadastroEmpresa;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.ExtCtrls, UDataModule, Vcl.StdCtrls,
  Vcl.Buttons, Vcl.Imaging.pngimage;

type
  TFCadastroEmpresa = class(TForm)
    PanelInformacoes: TPanel;
    PanelBotoes: TPanel;
    EdNome: TEdit;
    EdRazao: TEdit;
    EdCNPJ: TEdit;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    EdRua: TEdit;
    EdNumero: TEdit;
    Label4: TLabel;
    Label5: TLabel;
    GroupBox1: TGroupBox;
    EdCidade: TEdit;
    Label6: TLabel;
    EdTelefone: TEdit;
    Label7: TLabel;
    BtSalvar: TBitBtn;
    BtSair: TBitBtn;
    OpenDialogLogo: TOpenDialog;
    GroupBox2: TGroupBox;
    BtPesquisa: TBitBtn;
    ImageLogo: TImage;
    procedure FormShow(Sender: TObject);
    procedure BtSalvarClick(Sender: TObject);
    procedure BtPesquisaClick(Sender: TObject);
    procedure ApenasNumeros(Sender: TObject; var Key: Char);
    procedure BtSairClick(Sender: TObject);
  private
    FCaminhoLogo: string;
    procedure CarregarEmpresa;
    procedure SalvarEmpresa;

    { Private declarations }
  public
    { Public declarations }
  end;

var
  FCadastroEmpresa: TFCadastroEmpresa;

implementation

{$R *.dfm}

procedure TFCadastroEmpresa.FormShow(Sender: TObject);
begin
   CarregarEmpresa;
end;

procedure TFCadastroEmpresa.BtPesquisaClick(Sender: TObject);
begin
  OpenDialogLogo.Filter :=
    'Imagens (*.png;*.jpg;*.jpeg)|*.png;*.jpg;*.jpeg';

  if OpenDialogLogo.Execute then
  begin
    FCaminhoLogo := OpenDialogLogo.FileName;

    ImageLogo.Picture.LoadFromFile(FCaminhoLogo);
  end;
end;

procedure TFCadastroEmpresa.BtSairClick(Sender: TObject);
begin
  Close;
end;

procedure TFCadastroEmpresa.BtSalvarClick(Sender: TObject);
begin
  SalvarEmpresa;
  ShowMessage('Empresa salva com sucesso!');
  Close;
end;

procedure TFCadastroEmpresa.CarregarEmpresa;
begin
  DataModulePrincipal.FDQueryEmpresa.Close;
  DataModulePrincipal.FDQueryEmpresa.SQL.Text :=
    'SELECT * FROM empresa LIMIT 1';
  DataModulePrincipal.FDQueryEmpresa.Open;

  if not DataModulePrincipal.FDQueryEmpresa.IsEmpty then
  begin
    EdNome.Text :=
      DataModulePrincipal.FDQueryEmpresa.FieldByName('nome_empresa').AsString;

    EdRazao.Text :=
      DataModulePrincipal.FDQueryEmpresa.FieldByName('nome_razao').AsString;

    EdCNPJ.Text :=
      DataModulePrincipal.FDQueryEmpresa.FieldByName('cnpj').AsString;

    EdCidade.Text :=
      DataModulePrincipal.FDQueryEmpresa.FieldByName('cidade').AsString;

    EdRua.Text :=
      DataModulePrincipal.FDQueryEmpresa.FieldByName('rua').AsString;

    EdNumero.Text :=
      DataModulePrincipal.FDQueryEmpresa.FieldByName('numero').AsString;

    EdTelefone.Text :=
      DataModulePrincipal.FDQueryEmpresa.FieldByName('telefone').AsString;

    FCaminhoLogo :=
      DataModulePrincipal.FDQueryEmpresa.FieldByName('logo').AsString;

    if FileExists(FCaminhoLogo) then
      ImageLogo.Picture.LoadFromFile(FCaminhoLogo)
    else
      ImageLogo.Picture := nil;
  end;
end;

procedure TFCadastroEmpresa.SalvarEmpresa;
begin
  DataModulePrincipal.FDQueryEmpresa.Close;

  DataModulePrincipal.FDConnectionPrincipal.ExecSQL(
    'DELETE FROM empresa'
  );

  DataModulePrincipal.FDConnectionPrincipal.ExecSQL(
    'INSERT INTO empresa ' +
    '(nome_empresa, nome_razao, cnpj, cidade, rua, numero, telefone, logo) ' +
    'VALUES (:n, :r, :c, :ci, :ru, :nu, :t, :l)',
    [
      EdNome.Text,
      EdRazao.Text,
      EdCNPJ.Text,
      EdCidade.Text,
      EdRua.Text,
      EdNumero.Text,
      EdTelefone.Text,
      FCaminhoLogo
    ]
  );
end;

procedure TFCadastroEmpresa.ApenasNumeros(Sender: TObject; var Key: Char);
begin
  // Permite apenas números e Backspace
  if not (Key in ['0'..'9', #8]) then
    Key := #0;
end;



end.
