unit uPesquisaClientes;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, UDataModule, Vcl.StdCtrls, Vcl.Buttons,
  Data.DB, Vcl.ExtCtrls, Vcl.Grids, Vcl.DBGrids;

type
  TuPesquisaCliente = class(TForm)
    EdPesquisar: TEdit;
    BtSelecionar: TBitBtn;
    Panel1: TPanel;
    Label1: TLabel;
    BtPesquisar: TBitBtn;
    DBGridListaClientes: TDBGrid;
    BtSair: TBitBtn;
    procedure DBGridListaClienteDblClick(Sender: TObject);
    procedure BtSelecionarClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure BtPesquisarClick(Sender: TObject);
    procedure BtSairClick(Sender: TObject);
  private
    { Private declarations }
  public
    ClienteSelecionadoId: Integer;
    { Public declarations }
  end;

var
  uPesquisaCliente: TuPesquisaCliente;

implementation

{$R *.dfm}


procedure TuPesquisaCliente.BtSairClick(Sender: TObject);
begin
ModalResult := mrCancel;
end;

procedure TuPesquisaCliente.BtPesquisarClick(Sender: TObject);
begin
  DataModulePrincipal.FDQueryPesquisaCliente.Close;
  DataModulePrincipal.FDQueryPesquisaCliente.SQL.Text :=
    'SELECT c.id, c.nome_cliente, c.cpf, c.telefone ' +
    'FROM cliente c ' +
    'WHERE c.nome_cliente LIKE :nome ' +
    'ORDER BY c.nome_cliente';

  DataModulePrincipal.FDQueryPesquisaCliente.ParamByName('nome').AsString :=
    '%' + EdPesquisar.Text + '%';

  DataModulePrincipal.FDQueryPesquisaCliente.Open;
end;

procedure TuPesquisaCliente.BtSelecionarClick(Sender: TObject);
begin
  if not DataModulePrincipal.FDQueryPesquisaCliente.IsEmpty then
  begin
    ClienteSelecionadoId :=
      DataModulePrincipal.FDQueryPesquisaCliente.FieldByName('id').AsInteger;

    ModalResult := mrOk;
  end;
end;

procedure TuPesquisaCliente.DBGridListaClienteDblClick(Sender: TObject);
begin
  BtSelecionarClick(Sender);
end;



procedure TuPesquisaCliente.FormShow(Sender: TObject);
begin
  DataModulePrincipal.FDQueryPesquisaCliente.Close;
  DataModulePrincipal.FDQueryPesquisaCliente.SQL.Text :=
    'SELECT id, nome_cliente, cpf, telefone ' +
    'FROM cliente ' +
    'ORDER BY nome_cliente';
  DataModulePrincipal.FDQueryPesquisaCliente.Open;
end;

end.
