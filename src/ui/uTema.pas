unit uTema;

{ Paleta, tipografia, ícones (Segoe Fluent Icons / MDL2) e primitivas
  de desenho antisserrilhado (GDI+) usadas pela interface. }

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Types, System.UITypes,
  Vcl.Graphics, Vcl.Forms, Winapi.GDIPAPI, Winapi.GDIPOBJ;

const
  // Cores no formato TColor ($00BBGGRR)
  COR_FUNDO          = TColor($00FAF6F4); // #F4F6FA
  COR_CARD           = TColor($00FFFFFF);
  COR_BORDA          = TColor($00ECE7E4); // #E4E7EC
  COR_BORDA_FORTE    = TColor($00DBD5D0); // #D0D5DB
  COR_TEXTO          = TColor($00281810); // #101828
  COR_TEXTO_SUAVE    = TColor($00857066); // #667085
  COR_TEXTO_FRACO    = TColor($00B3A298); // #98A2B3
  COR_CABECALHO      = TColor($00FBFAF9); // #F9FAFB
  COR_HOVER          = TColor($00FCFAF8); // #F8FAFC

  COR_SIDEBAR        = TColor($002A170F); // #0F172A
  COR_SIDEBAR_HOVER  = TColor($003B291E); // #1E293B
  COR_SIDEBAR_TEXTO  = TColor($00B8A394); // #94A3B8
  COR_SIDEBAR_TITULO = TColor($008B7464); // #64748B

  COR_PRIMARIA       = TColor($00E5464F); // #4F46E5
  COR_PRIMARIA_HOVER = TColor($00CA3843); // #4338CA
  COR_PRIMARIA_SUAVE = TColor($00FFF2EE); // #EEF2FF
  COR_PRIMARIA_MEDIA = TColor($00FCE0D9); // #D9E0FC

  COR_SUCESSO        = TColor($004E9A03); // #039A4E -> verde
  COR_SUCESSO_SUAVE  = TColor($00F3FDEC); // #ECFDF3
  COR_ALERTA         = TColor($000C6CDC); // #DC6C0C -> laranja escuro
  COR_ALERTA_SUAVE   = TColor($00EBFAFF); // #FFFAEB
  COR_PERIGO         = TColor($002D2DD9); // #D92D2D
  COR_PERIGO_SUAVE   = TColor($00F2F3FE); // #FEF3F2
  COR_INFO           = TColor($00D46F17); // #176FD4
  COR_INFO_SUAVE     = TColor($00FFF8EF); // #EFF8FF
  COR_ROXO           = TColor($00D9416B); // #6B41D9
  COR_ROXO_SUAVE     = TColor($00FFF3F4); // #F4F3FF
  COR_NEUTRO         = TColor($00685B4F); // #4F5B68
  COR_NEUTRO_SUAVE   = TColor($00F7F4F2); // #F2F4F7
  COR_LARANJA        = TColor($001673F9); // #F97316
  COR_LARANJA_SUAVE  = TColor($00EDF7FF); // #FFF7ED
  COR_TEAL           = TColor($00888D0D); // #0D8D88
  COR_TEAL_SUAVE     = TColor($00FAFDF0); // #F0FDFA

  FONTE = 'Segoe UI';

  // Glifos (Segoe Fluent Icons / Segoe MDL2 Assets)
  ICO_HOME        = #$E80F;
  ICO_CALCULADORA = #$E8EF;
  ICO_DOCUMENTO   = #$E8A5;
  ICO_CARRINHO    = #$E7BF;
  ICO_PESSOAS     = #$E716;
  ICO_PESSOA      = #$E77B;
  ICO_PACOTE      = #$E7B8;
  ICO_IMPRESSORA  = #$E749;
  ICO_CONFIG      = #$E713;
  ICO_ADICIONAR   = #$E710;
  ICO_EDITAR      = #$E70F;
  ICO_EXCLUIR     = #$E74D;
  ICO_BUSCAR      = #$E721;
  ICO_SALVAR      = #$E74E;
  ICO_FECHAR      = #$E711;
  ICO_CHECK       = #$E73E;
  ICO_COPIAR      = #$E8C8;
  ICO_ATUALIZAR   = #$E72C;
  ICO_SETA        = #$E72A;
  ICO_CALENDARIO  = #$E787;
  ICO_RELOGIO     = #$E823;
  ICO_DINHEIRO    = #$E8C7;
  ICO_PALETA      = #$E790;
  ICO_FERRAMENTA  = #$E90F;
  ICO_CHAT        = #$E8BD;
  ICO_PASTA       = #$E8B7;
  ICO_EMPRESA     = #$E825;
  ICO_INFO        = #$E946;
  ICO_GRAFICO     = #$E9D2;
  ICO_TAG         = #$E8EC;
  ICO_ENVIAR      = #$E724;
  ICO_BACKUP      = #$E896;
  ICO_QRCODE      = #$ED14;
  ICO_CARTAO      = #$E8C7;
  ICO_BANCO       = #$E825;
  ICO_BOLETO      = #$E8A5;

function S(Valor: Integer): Integer;
function FonteIcones: string;
function GPCor(C: TColor; Alfa: Byte = 255): TGPColor;
function Misturar(C1, C2: TColor; Peso2: Double): TColor;

procedure DesenharRetArredondado(ACanvas: TCanvas; const R: TRect; ARaio: Integer;
  AFundo, ABorda: TColor; AEspessura: Single = 1);
procedure DesenharCirculo(ACanvas: TCanvas; const R: TRect; AFundo: TColor);
procedure DesenharTexto(ACanvas: TCanvas; const R: TRect; const Texto: string;
  Formato: Cardinal = DT_LEFT or DT_VCENTER or DT_SINGLELINE or DT_END_ELLIPSIS);
procedure DesenharIcone(ACanvas: TCanvas; const R: TRect; const Glifo: string;
  ACor: TColor; ATamanho: Integer);
procedure DesenharLogo(ACanvas: TCanvas; X, Y, Tam: Integer);
procedure CoresStatus(const Status: string; out Fundo, Texto: TColor);
procedure DesenharPilula(ACanvas: TCanvas; X: Integer; const R: TRect; const Texto: string;
  Centralizar: Boolean = False);
procedure AjustarFonte(F: TFont; Tamanho: Integer; Cor: TColor; Negrito: Boolean = False);

implementation

var
  FFonteIcones: string = '';

function S(Valor: Integer): Integer;
begin
  Result := MulDiv(Valor, Screen.PixelsPerInch, 96);
end;

function FonteIcones: string;
begin
  if FFonteIcones = '' then
  begin
    if Screen.Fonts.IndexOf('Segoe Fluent Icons') >= 0 then
      FFonteIcones := 'Segoe Fluent Icons'
    else
      FFonteIcones := 'Segoe MDL2 Assets';
  end;
  Result := FFonteIcones;
end;

function GPCor(C: TColor; Alfa: Byte): TGPColor;
var
  RGB: Cardinal;
begin
  RGB := ColorToRGB(C);
  Result := MakeColor(Alfa, GetRValue(RGB), GetGValue(RGB), GetBValue(RGB));
end;

function Misturar(C1, C2: TColor; Peso2: Double): TColor;
var
  A, B: Cardinal;
begin
  A := ColorToRGB(C1);
  B := ColorToRGB(C2);
  Result := RGB(
    Round(GetRValue(A) * (1 - Peso2) + GetRValue(B) * Peso2),
    Round(GetGValue(A) * (1 - Peso2) + GetGValue(B) * Peso2),
    Round(GetBValue(A) * (1 - Peso2) + GetBValue(B) * Peso2));
end;

procedure CaminhoArredondado(P: TGPGraphicsPath; X, Y, W, H, Raio: Single);
var
  D: Single;
begin
  if Raio <= 0 then
  begin
    P.AddRectangle(MakeRect(X, Y, W, H));
    Exit;
  end;
  if Raio * 2 > W then Raio := W / 2;
  if Raio * 2 > H then Raio := H / 2;
  D := Raio * 2;
  P.AddArc(X, Y, D, D, 180, 90);
  P.AddArc(X + W - D, Y, D, D, 270, 90);
  P.AddArc(X + W - D, Y + H - D, D, D, 0, 90);
  P.AddArc(X, Y + H - D, D, D, 90, 90);
  P.CloseFigure;
end;

procedure DesenharRetArredondado(ACanvas: TCanvas; const R: TRect; ARaio: Integer;
  AFundo, ABorda: TColor; AEspessura: Single);
var
  G: TGPGraphics;
  P: TGPGraphicsPath;
  B: TGPSolidBrush;
  Pn: TGPPen;
  Meio: Single;
begin
  G := TGPGraphics.Create(ACanvas.Handle);
  try
    G.SetSmoothingMode(SmoothingModeAntiAlias);
    P := TGPGraphicsPath.Create;
    try
      if ABorda <> clNone then
        Meio := AEspessura / 2
      else
        Meio := 0;
      CaminhoArredondado(P, R.Left + Meio, R.Top + Meio,
        R.Width - Meio * 2, R.Height - Meio * 2, ARaio);
      if AFundo <> clNone then
      begin
        B := TGPSolidBrush.Create(GPCor(AFundo));
        try
          G.FillPath(B, P);
        finally
          B.Free;
        end;
      end;
      if ABorda <> clNone then
      begin
        Pn := TGPPen.Create(GPCor(ABorda), AEspessura);
        try
          G.DrawPath(Pn, P);
        finally
          Pn.Free;
        end;
      end;
    finally
      P.Free;
    end;
  finally
    G.Free;
  end;
end;

procedure DesenharCirculo(ACanvas: TCanvas; const R: TRect; AFundo: TColor);
var
  G: TGPGraphics;
  B: TGPSolidBrush;
begin
  G := TGPGraphics.Create(ACanvas.Handle);
  try
    G.SetSmoothingMode(SmoothingModeAntiAlias);
    B := TGPSolidBrush.Create(GPCor(AFundo));
    try
      G.FillEllipse(B, MakeRect(R.Left + 0.0, R.Top + 0.0, R.Width - 1.0, R.Height - 1.0));
    finally
      B.Free;
    end;
  finally
    G.Free;
  end;
end;

procedure DesenharTexto(ACanvas: TCanvas; const R: TRect; const Texto: string; Formato: Cardinal);
var
  RR: TRect;
begin
  RR := R;
  SetBkMode(ACanvas.Handle, TRANSPARENT);
  DrawText(ACanvas.Handle, PChar(Texto), Length(Texto), RR, Formato or DT_NOPREFIX);
end;

procedure DesenharIcone(ACanvas: TCanvas; const R: TRect; const Glifo: string;
  ACor: TColor; ATamanho: Integer);
var
  NomeAnt: string;
  TamAnt: Integer;
  CorAnt: TColor;
  EstiloAnt: TFontStyles;
begin
  if Glifo = '' then
    Exit;
  NomeAnt := ACanvas.Font.Name;
  TamAnt := ACanvas.Font.Size;
  CorAnt := ACanvas.Font.Color;
  EstiloAnt := ACanvas.Font.Style;
  try
    ACanvas.Font.Name := FonteIcones;
    ACanvas.Font.Size := ATamanho;
    ACanvas.Font.Style := [];
    ACanvas.Font.Color := ACor;
    DesenharTexto(ACanvas, R, Glifo, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
  finally
    ACanvas.Font.Name := NomeAnt;
    ACanvas.Font.Size := TamAnt;
    ACanvas.Font.Color := CorAnt;
    ACanvas.Font.Style := EstiloAnt;
  end;
end;

procedure DesenharLogo(ACanvas: TCanvas; X, Y, Tam: Integer);
var
  G: TGPGraphics;
  B: TGPSolidBrush;
  Pts: array[0..3] of TGPPointF;
  H, W, CX: Single;
begin
  // Cubo isométrico em três tons (identidade "impressão 3D")
  G := TGPGraphics.Create(ACanvas.Handle);
  try
    G.SetSmoothingMode(SmoothingModeAntiAlias);
    W := Tam;
    H := Tam;
    CX := X + W / 2;
    // Topo
    Pts[0] := MakePoint(CX, Y + 0.0);
    Pts[1] := MakePoint(X + W, Y + H * 0.25);
    Pts[2] := MakePoint(CX, Y + H * 0.5);
    Pts[3] := MakePoint(X + 0.0, Y + H * 0.25);
    B := TGPSolidBrush.Create(MakeColor(255, 165, 180, 252));
    try
      G.FillPolygon(B, PGPPointF(@Pts[0]), 4);
      // Lado esquerdo
      Pts[0] := MakePoint(X + 0.0, Y + H * 0.25);
      Pts[1] := MakePoint(CX, Y + H * 0.5);
      Pts[2] := MakePoint(CX, Y + H * 1.0);
      Pts[3] := MakePoint(X + 0.0, Y + H * 0.75);
      B.SetColor(MakeColor(255, 99, 102, 241));
      G.FillPolygon(B, PGPPointF(@Pts[0]), 4);
      // Lado direito
      Pts[0] := MakePoint(CX, Y + H * 0.5);
      Pts[1] := MakePoint(X + W, Y + H * 0.25);
      Pts[2] := MakePoint(X + W, Y + H * 0.75);
      Pts[3] := MakePoint(CX, Y + H * 1.0);
      B.SetColor(MakeColor(255, 67, 56, 202));
      G.FillPolygon(B, PGPPointF(@Pts[0]), 4);
    finally
      B.Free;
    end;
  finally
    G.Free;
  end;
end;

procedure CoresStatus(const Status: string; out Fundo, Texto: TColor);
var
  St: string;
begin
  St := AnsiLowerCase(Status);
  if (St = 'enviado') or (St = 'em produção') or (St = 'em producao') then
  begin
    Fundo := COR_INFO_SUAVE; Texto := COR_INFO;
  end
  else if (St = 'aprovado') or (St = 'entregue') or (St = 'pago') or (St = 'ativo') then
  begin
    Fundo := COR_SUCESSO_SUAVE; Texto := COR_SUCESSO;
  end
  else if (St = 'pronto') then
  begin
    Fundo := COR_TEAL_SUAVE; Texto := COR_TEAL;
  end
  else if (St = 'recusado') or (St = 'cancelado') or (St = 'atrasado') then
  begin
    Fundo := COR_PERIGO_SUAVE; Texto := COR_PERIGO;
  end
  else if (St = 'expirado') or (St = 'aguardando') or (St = 'parcial') or (St = 'vence hoje') then
  begin
    Fundo := COR_ALERTA_SUAVE; Texto := COR_ALERTA;
  end
  else if (St = 'convertido') or (St = 'pós-processamento') then
  begin
    Fundo := COR_ROXO_SUAVE; Texto := COR_ROXO;
  end
  else
  begin
    Fundo := COR_NEUTRO_SUAVE; Texto := COR_NEUTRO;
  end;
end;

procedure DesenharPilula(ACanvas: TCanvas; X: Integer; const R: TRect; const Texto: string;
  Centralizar: Boolean);
var
  Fundo, CorTexto: TColor;
  W, H: Integer;
  P: TRect;
begin
  if Texto = '' then
    Exit;
  CoresStatus(Texto, Fundo, CorTexto);
  ACanvas.Font.Name := FONTE;
  ACanvas.Font.Size := 8;
  ACanvas.Font.Style := [fsBold];
  W := ACanvas.TextWidth(Texto) + S(30);
  H := S(22);
  if Centralizar then
    X := R.Left + (R.Width - W) div 2;
  P := Rect(X, R.Top + (R.Height - H) div 2, X + W, R.Top + (R.Height - H) div 2 + H);
  DesenharRetArredondado(ACanvas, P, H div 2, Fundo, clNone);
  // Ponto indicador
  DesenharCirculo(ACanvas, Rect(P.Left + S(8), P.Top + H div 2 - S(3), P.Left + S(14), P.Top + H div 2 + S(3)), CorTexto);
  ACanvas.Font.Color := CorTexto;
  P.Left := P.Left + S(20);
  DesenharTexto(ACanvas, P, Texto, DT_LEFT or DT_VCENTER or DT_SINGLELINE);
end;

procedure AjustarFonte(F: TFont; Tamanho: Integer; Cor: TColor; Negrito: Boolean);
begin
  F.Name := FONTE;
  F.Size := Tamanho;
  F.Color := Cor;
  if Negrito then
    F.Style := [fsBold]
  else
    F.Style := [];
end;

end.
