unit uAvisoPagamento;

{ Aviso no canto inferior direito quando a baixa automática confirma um
  pagamento Pix: mostra o documento e o valor, com atalho para abrir. }

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Math, Vcl.Controls,
  Vcl.Forms, Vcl.StdCtrls, Vcl.Graphics, uTema, uComponentes, uCobranca;

type
  TAoAbrirDocumento = reference to procedure(ADocId: Integer);

  TAvisoPagamento = class(TCard)
  private
    FItens: TPagamentosRecebidos;
    FIcone: TIconeCirculo;
    FTitulo: TLabel;
    FTexto: TLabel;
    FBtAbrir: TBotao;
    FBtFechar: TBotao;
    FAoAbrir: TAoAbrirDocumento;
    procedure Atualizar;
    procedure BtAbrirClick(Sender: TObject);
    procedure BtFecharClick(Sender: TObject);
  protected
    procedure Resize; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Adicionar(const Recebidos: TPagamentosRecebidos);
    { Canto inferior direito do pai; acima de Outro quando ele estiver visível }
    procedure Reposicionar(Outro: TControl);
    property AoAbrir: TAoAbrirDocumento read FAoAbrir write FAoAbrir;
  end;

implementation

uses
  uUtil;

constructor TAvisoPagamento.Create(AOwner: TComponent);
begin
  inherited;
  Width := S(380);
  Height := S(140);
  CorBorda := COR_SUCESSO;
  Anchors := [akRight, akBottom];

  FIcone := TIconeCirculo.Create(Self);
  FIcone.Parent := Self;
  FIcone.SetBounds(S(18), S(18), S(40), S(40));
  FIcone.Glifo := ICO_DINHEIRO;
  FIcone.CorFundo := COR_SUCESSO_SUAVE;
  FIcone.CorIcone := COR_SUCESSO;

  FTitulo := NovoRotulo(Self, 72, 18, '', 10, COR_TEXTO, True);
  FTexto := NovoRotulo(Self, 72, 42, '', 9, COR_TEXTO_SUAVE);
  FTexto.AutoSize := False;
  FTexto.WordWrap := True;
  FTexto.SetBounds(S(72), S(42), S(284), S(38));

  FBtAbrir := NovoBotao(Self, 'Abrir', ICO_DOCUMENTO, ebSuave, BtAbrirClick);
  FBtAbrir.SetBounds(S(72), S(88), FBtAbrir.Width, S(36));

  FBtFechar := NovoBotao(Self, '', ICO_FECHAR, ebFantasma, BtFecharClick);
  FBtFechar.SetBounds(S(340), S(10), S(30), S(30));
  FBtFechar.Hint := 'Fechar';
  FBtFechar.ShowHint := True;
end;

procedure TAvisoPagamento.Resize;
begin
  inherited;
  if FBtFechar <> nil then
    FBtFechar.Left := Width - FBtFechar.Width - S(10);
end;

procedure TAvisoPagamento.Adicionar(const Recebidos: TPagamentosRecebidos);
begin
  if not Visible then
    FItens := [];
  FItens := FItens + Recebidos;
  Atualizar;
  Visible := True;
end;

procedure TAvisoPagamento.Atualizar;
var
  Total: Double;
  I: Integer;
  Codigos: string;
begin
  if Length(FItens) = 0 then
    Exit;
  if Length(FItens) = 1 then
  begin
    FTitulo.Caption := 'Pagamento recebido';
    FTexto.Caption := Format('%s  ·  %s via Pix. O valor já foi lançado.',
      [FItens[0].Codigo, FmtMoeda(FItens[0].Valor)]);
    FBtAbrir.Caption := 'Abrir ' + FItens[0].Codigo;
  end
  else
  begin
    Total := 0;
    Codigos := '';
    for I := 0 to High(FItens) do
    begin
      Total := Total + FItens[I].Valor;
      if I < 4 then
        Codigos := Codigos + IfThenStr(Codigos <> '', ', ', '') + FItens[I].Codigo;
    end;
    if Length(FItens) > 4 then
      Codigos := Codigos + '...';
    FTitulo.Caption := Format('%d pagamentos recebidos', [Length(FItens)]);
    FTexto.Caption := Format('%s via Pix (%s). Os valores já foram lançados.', [FmtMoeda(Total), Codigos]);
    FBtAbrir.Caption := 'Abrir o último';
  end;
  FBtAbrir.AjustarLargura;
end;

procedure TAvisoPagamento.Reposicionar(Outro: TControl);
var
  Base: Integer;
begin
  if Parent = nil then
    Exit;
  Base := Parent.ClientHeight - S(24);
  if (Outro <> nil) and Outro.Visible then
    Base := Outro.Top - S(12);
  SetBounds(Parent.ClientWidth - Width - S(24), Base - Height, Width, Height);
  BringToFront;
end;

procedure TAvisoPagamento.BtAbrirClick(Sender: TObject);
var
  Id: Integer;
begin
  if Length(FItens) = 0 then
    Exit;
  Id := FItens[High(FItens)].DocumentoId;
  Visible := False;
  if Assigned(FAoAbrir) then
    FAoAbrir(Id);
end;

procedure TAvisoPagamento.BtFecharClick(Sender: TObject);
begin
  Visible := False;
end;

end.
