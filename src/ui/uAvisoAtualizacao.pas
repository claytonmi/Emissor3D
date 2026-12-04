unit uAvisoAtualizacao;

{ Aviso discreto no canto inferior direito: nova versão disponível,
  progresso do download e botão para instalar. }

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Math, Vcl.Controls,
  Vcl.Forms, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.Graphics, uTema, uComponentes, uAtualizacao;

type
  TEstadoAviso = (eaDisponivel, eaBaixando, eaPronto, eaErro);

  TAvisoAtualizacao = class(TCard)
  private
    FInfo: TInfoVersao;
    FEstado: TEstadoAviso;
    FArquivo: string;
    FProgresso: Double;
    FIcone: TIconeCirculo;
    FTitulo: TLabel;
    FTexto: TLabel;
    FBarra: TPaintBox;
    FBtPrincipal: TBotao;
    FBtSecundario: TBotao;
    FBtFechar: TBotao;
    procedure DefinirEstado(AEstado: TEstadoAviso; const Msg: string = '');
    function AlturaTexto(const Txt: string): Integer;
    procedure BarraPaint(Sender: TObject);
    procedure BtPrincipalClick(Sender: TObject);
    procedure BtFecharClick(Sender: TObject);
    procedure IniciarDownload;
    procedure Instalar;
    procedure Posicionar;
  protected
    procedure Resize; override;
  public
    constructor Create(AOwner: TComponent); override;
    { Mostra o aviso dentro de AParent, ancorado no canto inferior direito }
    class function Mostrar(AParent: TWinControl; const AInfo: TInfoVersao): TAvisoAtualizacao;
    procedure Reposicionar;
  end;

implementation

uses
  uUtil;

function FmtMB(Bytes: Int64): string;
begin
  Result := FormatFloat('0.0', Bytes / 1024 / 1024) + ' MB';
end;

constructor TAvisoAtualizacao.Create(AOwner: TComponent);
begin
  inherited;
  Width := S(380);
  Height := S(156);
  CorBorda := COR_PRIMARIA_MEDIA;
  Anchors := [akRight, akBottom];

  FIcone := TIconeCirculo.Create(Self);
  FIcone.Parent := Self;
  FIcone.SetBounds(S(18), S(18), S(40), S(40));
  FIcone.Glifo := ICO_BACKUP;
  FIcone.CorFundo := COR_PRIMARIA_SUAVE;
  FIcone.CorIcone := COR_PRIMARIA;

  FTitulo := NovoRotulo(Self, 72, 18, '', 10, COR_TEXTO, True);
  FTexto := NovoRotulo(Self, 72, 42, '', 9, COR_TEXTO_SUAVE);
  FTexto.AutoSize := False;
  FTexto.WordWrap := True;
  FTexto.SetBounds(S(72), S(42), S(284), S(52));

  FBarra := TPaintBox.Create(Self);
  FBarra.Parent := Self;
  FBarra.SetBounds(S(72), S(104), S(284), S(8));
  FBarra.OnPaint := BarraPaint;
  FBarra.Visible := False;

  FBtPrincipal := NovoBotao(Self, 'Atualizar agora', ICO_BACKUP, ebPrimario, BtPrincipalClick);
  FBtPrincipal.SetBounds(S(72), S(102), FBtPrincipal.Width, S(36));
  FBtSecundario := NovoBotao(Self, 'Depois', '', ebFantasma, BtFecharClick);
  FBtSecundario.SetBounds(FBtPrincipal.Left + FBtPrincipal.Width + S(8), S(102), FBtSecundario.Width, S(36));

  FBtFechar := NovoBotao(Self, '', ICO_FECHAR, ebFantasma, BtFecharClick);
  FBtFechar.SetBounds(S(340), S(10), S(30), S(30));
  FBtFechar.Hint := 'Fechar';
  FBtFechar.ShowHint := True;
end;

class function TAvisoAtualizacao.Mostrar(AParent: TWinControl; const AInfo: TInfoVersao): TAvisoAtualizacao;
begin
  Result := TAvisoAtualizacao.Create(AParent);
  Result.FInfo := AInfo;
  Result.Parent := AParent;
  Result.DefinirEstado(eaDisponivel);
  Result.Reposicionar;
end;

procedure TAvisoAtualizacao.Posicionar;
begin
  if Parent = nil then
    Exit;
  SetBounds(Parent.ClientWidth - Width - S(24), Parent.ClientHeight - Height - S(24), Width, Height);
end;

procedure TAvisoAtualizacao.Reposicionar;
begin
  Posicionar;
  BringToFront;
end;

procedure TAvisoAtualizacao.Resize;
begin
  inherited;
  if FBtFechar <> nil then
    FBtFechar.Left := Width - FBtFechar.Width - S(10);
end;

function TAvisoAtualizacao.AlturaTexto(const Txt: string): Integer;
var
  Bmp: TBitmap;
  R: TRect;
begin
  // Altura que o texto ocupa no rótulo, com a mesma fonte e quebra de linha
  Bmp := TBitmap.Create;
  try
    Bmp.Canvas.Font.Assign(FTexto.Font);
    R := Rect(0, 0, FTexto.Width, 0);
    DrawText(Bmp.Canvas.Handle, PChar(Txt), Length(Txt), R, DT_CALCRECT or DT_WORDBREAK or DT_NOPREFIX);
    Result := R.Height;
  finally
    Bmp.Free;
  end;
end;

procedure TAvisoAtualizacao.DefinirEstado(AEstado: TEstadoAviso; const Msg: string);
var
  Txt, Prox, Resto: string;
  I: Integer;
begin
  FEstado := AEstado;
  FBarra.Visible := AEstado = eaBaixando;
  FBtPrincipal.Visible := AEstado <> eaBaixando;
  FBtSecundario.Visible := AEstado in [eaDisponivel, eaErro];
  FBtFechar.Visible := AEstado <> eaBaixando;
  case AEstado of
    eaDisponivel:
      begin
        FIcone.Glifo := ICO_BACKUP;
        FIcone.CorFundo := COR_PRIMARIA_SUAVE;
        FIcone.CorIcone := COR_PRIMARIA;
        FTitulo.Caption := 'Nova versão ' + FInfo.Versao + ' disponível';
        // Mostra as novidades que cabem inteiras no espaço do texto
        Txt := '';
        for I := 0 to High(FInfo.Novidades) do
        begin
          Prox := Txt;
          if Prox <> '' then
            Prox := Prox + sLineBreak;
          Prox := Prox + '• ' + FInfo.Novidades[I];
          if I < High(FInfo.Novidades) then
            Resto := sLineBreak + Format('• e mais %d', [High(FInfo.Novidades) - I])
          else
            Resto := '';
          if (Txt <> '') and (AlturaTexto(Prox + Resto) > FTexto.Height) then
          begin
            Txt := Txt + sLineBreak + Format('• e mais %d', [Length(FInfo.Novidades) - I]);
            Break;
          end;
          Txt := Prox;
        end;
        if Txt = '' then
          Txt := 'Você está usando a versão ' + VersaoAtual + '.';
        FTexto.Caption := Txt;
        FBtPrincipal.Caption := 'Atualizar agora';
        FBtPrincipal.Icone := ICO_BACKUP;
        FBtPrincipal.Estilo := ebPrimario;
      end;
    eaBaixando:
      begin
        FTitulo.Caption := 'Baixando a versão ' + FInfo.Versao + '...';
        FTexto.Caption := 'Você pode continuar usando o sistema normalmente.';
        FProgresso := 0;
      end;
    eaPronto:
      begin
        FIcone.Glifo := ICO_CHECK;
        FIcone.CorFundo := COR_SUCESSO_SUAVE;
        FIcone.CorIcone := COR_SUCESSO;
        FTitulo.Caption := 'Atualização pronta para instalar';
        FTexto.Caption := 'O Emissor3D vai fechar, instalar a versão ' + FInfo.Versao +
          ' e abrir sozinho em seguida. Leva poucos segundos.';
        FBtPrincipal.Caption := 'Instalar agora';
        FBtPrincipal.Icone := ICO_CHECK;
        FBtPrincipal.Estilo := ebSucesso;
      end;
    eaErro:
      begin
        FIcone.Glifo := ICO_INFO;
        FIcone.CorFundo := COR_PERIGO_SUAVE;
        FIcone.CorIcone := COR_PERIGO;
        FTitulo.Caption := 'Não foi possível baixar a atualização';
        FTexto.Caption := Msg;
        FBtPrincipal.Caption := 'Tentar de novo';
        FBtPrincipal.Icone := ICO_ATUALIZAR;
        FBtPrincipal.Estilo := ebSecundario;
      end;
  end;
  FBtPrincipal.AjustarLargura;
  FBtSecundario.Left := FBtPrincipal.Left + FBtPrincipal.Width + S(8);
  FIcone.Invalidate;
  Invalidate;
end;

procedure TAvisoAtualizacao.BarraPaint(Sender: TObject);
var
  R: TRect;
  W: Integer;
begin
  R := FBarra.ClientRect;
  FBarra.Canvas.Brush.Color := COR_CARD;
  FBarra.Canvas.FillRect(R);
  DesenharRetArredondado(FBarra.Canvas, R, R.Height div 2, COR_PRIMARIA_SUAVE, COR_PRIMARIA_SUAVE);
  W := Round(R.Width * EnsureRange(FProgresso, 0, 1));
  if W >= R.Height then
    DesenharRetArredondado(FBarra.Canvas, Rect(R.Left, R.Top, R.Left + W, R.Bottom), R.Height div 2,
      COR_PRIMARIA, COR_PRIMARIA);
end;

procedure TAvisoAtualizacao.BtPrincipalClick(Sender: TObject);
begin
  case FEstado of
    eaDisponivel, eaErro: IniciarDownload;
    eaPronto: Instalar;
  end;
end;

procedure TAvisoAtualizacao.BtFecharClick(Sender: TObject);
begin
  Visible := False;
end;

procedure TAvisoAtualizacao.IniciarDownload;
var
  Eu: TAvisoAtualizacao;
begin
  DefinirEstado(eaBaixando);
  Eu := Self;
  BaixarAtualizacao(FInfo,
    procedure(Baixado, Total: Int64)
    begin
      if Total <= 0 then
        Total := Eu.FInfo.Tamanho;
      if Total > 0 then
      begin
        Eu.FProgresso := Baixado / Total;
        Eu.FTexto.Caption := Format('%d%%  ·  %s de %s', [Round(Eu.FProgresso * 100), FmtMB(Baixado), FmtMB(Total)]);
      end
      else
        Eu.FTexto.Caption := FmtMB(Baixado) + ' baixados';
      Eu.FBarra.Invalidate;
    end,
    procedure(Ok: Boolean; const Arquivo, Erro: string)
    begin
      if Ok then
      begin
        Eu.FArquivo := Arquivo;
        Eu.DefinirEstado(eaPronto);
      end
      else
        Eu.DefinirEstado(eaErro, 'Verifique sua internet e tente de novo.' + sLineBreak + Erro);
      Eu.Visible := True;
      Eu.Reposicionar;
    end);
end;

procedure TAvisoAtualizacao.Instalar;
begin
  if not Confirmar('O Emissor3D vai fechar agora para instalar a versão ' + FInfo.Versao +
    ' e abrirá novamente quando terminar.' + sLineBreak + sLineBreak +
    'Seus dados (clientes, pedidos e configurações) são mantidos.' + sLineBreak + sLineBreak +
    'Deseja instalar agora?') then
    Exit;
  if not ExecutarInstalador(FArquivo) then
  begin
    MsgErro('Não foi possível iniciar o instalador.' + sLineBreak +
      'Baixe a nova versão em ' + URL_SITE);
    Exit;
  end;
  Application.MainForm.Close;
end;

end.
