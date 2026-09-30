unit uPesquisaProdutos;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.ExtCtrls, Vcl.StdCtrls, Vcl.Buttons,
  Data.DB, Vcl.Grids, Vcl.DBGrids, UDataModule;

type
  TuPesquisaProduto = class(TForm)
    Panel1: TPanel;
    EdPesquisa: TEdit;
    BtPesquisar: TBitBtn;
    Label1: TLabel;
    DBGridListaProdutos: TDBGrid;
    BtSelecionar: TBitBtn;
    BtSair: TBitBtn;
    procedure BtSelecionarClick(Sender: TObject);
    procedure DBGridListaProdutosDblClick(Sender: TObject);
    procedure BtSairClick(Sender: TObject);
    procedure CarregarProdutos(const APesquisa: string);
    procedure FormShow(Sender: TObject);
    procedure BtPesquisarClick(Sender: TObject);
  private
    FProdutoSelecionadoId: Integer;
    { Private declarations }
  public
    property ProdutoSelecionadoId: Integer read FProdutoSelecionadoId;
    { Public declarations }
  end;

var
  uPesquisaProduto: TuPesquisaProduto;

implementation

{$R *.dfm}


procedure TuPesquisaProduto.BtPesquisarClick(Sender: TObject);
begin
  CarregarProdutos(EdPesquisa.Text);
end;

procedure TuPesquisaProduto.BtSairClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TuPesquisaProduto.BtSelecionarClick(Sender: TObject);
begin
    if not DataModulePrincipal.FDQueryPesquisaProduto.IsEmpty then
  begin
    FProdutoSelecionadoId :=
      DataModulePrincipal.FDQueryPesquisaProduto.FieldByName('id').AsInteger;

    ModalResult := mrOk;
  end
  else
    ShowMessage('Selecione um produto.');
end;

procedure TuPesquisaProduto.DBGridListaProdutosDblClick(Sender: TObject);
begin
  BtSelecionarClick(Sender);
end;

procedure TuPesquisaProduto.FormShow(Sender: TObject);
begin
  CarregarProdutos('');
end;

procedure TuPesquisaProduto.CarregarProdutos(const APesquisa: string);
begin
  DataModulePrincipal.FDQueryPesquisaProduto.Close;

  if Trim(APesquisa) = '' then
  begin
    DataModulePrincipal.FDQueryPesquisaProduto.SQL.Text :=
      'SELECT id, descricao, peso_gramas, tipo_filamento, peso_gramas ' +
      'FROM produto ' +
      'ORDER BY id';
  end
  else
  begin
    DataModulePrincipal.FDQueryPesquisaProduto.SQL.Text :=
      'SELECT id, descricao, peso_gramas, tipo_filamento, peso_gramas ' +
      'FROM produto ' +
      'WHERE descricao LIKE :p ' +
      'ORDER BY id';

    DataModulePrincipal.FDQueryPesquisaProduto.ParamByName('p').AsString :=
      '%' + Trim(APesquisa) + '%';
  end;

  DataModulePrincipal.FDQueryPesquisaProduto.Open;
end;


end.
