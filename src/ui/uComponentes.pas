unit uComponentes;

{ Componentes visuais desenhados sob medida (sem dependência de VCL Styles):
  cards, botões, itens de menu, campos com borda arredondada, grade de dados,
  gráfico de barras e barra de composição de custos. }

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes, System.Types,
  System.UITypes, System.Math, System.Variants, Vcl.Graphics, Vcl.Controls,
  Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.ComCtrls, Vcl.Grids, Vcl.Forms, Data.DB,
  Winapi.GDIPAPI, Winapi.GDIPOBJ, uTema;

type
  { Painel com cantos arredondados e borda suave }
  TCard = class(TCustomControl)
  private
    FCorFundo: TColor;
    FCorBorda: TColor;
    FRaio: Integer;
    procedure SetCorFundo(const Value: TColor);
  protected
    procedure Paint; override;
    procedure WMEraseBkgnd(var Message: TWMEraseBkgnd); message WM_ERASEBKGND;
  public
    constructor Create(AOwner: TComponent); override;
    property CorFundo: TColor read FCorFundo write SetCorFundo;
    property CorBorda: TColor read FCorBorda write FCorBorda;
    property Raio: Integer read FRaio write FRaio;
  end;

  TEstiloBotao = (ebPrimario, ebSecundario, ebPerigo, ebSucesso, ebFantasma, ebSuave);

  TBotao = class(TCustomControl)
  private
    FIcone: string;
    FEstilo: TEstiloBotao;
    FHover: Boolean;
    FPressionado: Boolean;
    procedure CMMouseEnter(var Message: TMessage); message CM_MOUSEENTER;
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
    procedure CMEnabledChanged(var Message: TMessage); message CM_ENABLEDCHANGED;
    procedure CMTextChanged(var Message: TMessage); message CM_TEXTCHANGED;
    procedure SetEstilo(const Value: TEstiloBotao);
    procedure SetIcone(const Value: string);
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure WMEraseBkgnd(var Message: TWMEraseBkgnd); message WM_ERASEBKGND;
  public
    constructor Create(AOwner: TComponent); override;
    procedure AjustarLargura;
    property Icone: string read FIcone write SetIcone;
    property Estilo: TEstiloBotao read FEstilo write SetEstilo;
    property Caption;
    property OnClick;
  end;

  TItemMenu = class(TCustomControl)
  private
    FIcone: string;
    FAtivo: Boolean;
    FHover: Boolean;
    FContador: Integer;
    procedure CMMouseEnter(var Message: TMessage); message CM_MOUSEENTER;
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
    procedure SetAtivo(const Value: Boolean);
    procedure SetContador(const Value: Integer);
  protected
    procedure Paint; override;
    procedure WMEraseBkgnd(var Message: TWMEraseBkgnd); message WM_ERASEBKGND;
  public
    constructor Create(AOwner: TComponent); override;
    property Icone: string read FIcone write FIcone;
    property Ativo: Boolean read FAtivo write SetAtivo;
    property Contador: Integer read FContador write SetContador;
    property Caption;
    property OnClick;
  end;

  { Moldura arredondada para campos de entrada (TEdit/TMemo sem borda) }
  TCaixa = class(TCustomControl)
  private
    FFoco: Boolean;
    FPrefixo: string;
    FSufixo: string;
    FSomenteLeitura: Boolean;
    procedure CMFocusChanged(var Message: TCMFocusChanged); message CM_FOCUSCHANGED;
    procedure SetSomenteLeitura(const Value: Boolean);
  protected
    procedure Paint; override;
    procedure Resize; override;
    procedure WMEraseBkgnd(var Message: TWMEraseBkgnd); message WM_ERASEBKGND;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Posicionar;
    property Prefixo: string read FPrefixo write FPrefixo;
    property Sufixo: string read FSufixo write FSufixo;
    property SomenteLeitura: Boolean read FSomenteLeitura write SetSomenteLeitura;
  end;

  TEditModerno = class(TEdit)
  private
    FNumerico: Boolean;
    FCasas: Integer;
    FSelecionarNoClique: Boolean;
    function GetValor: Double;
    procedure SetValor(const Value: Double);
    function GetCaixa: TCaixa;
  protected
    procedure KeyPress(var Key: Char); override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure CreateWnd; override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    property Numerico: Boolean read FNumerico write FNumerico;
    property Casas: Integer read FCasas write FCasas;
    property Valor: Double read GetValor write SetValor;
    property Caixa: TCaixa read GetCaixa;
  end;

  TComboModerno = class(TComboBox)
  protected
    procedure DrawItem(Index: Integer; Rect: TRect; State: TOwnerDrawState); override;
  public
    constructor Create(AOwner: TComponent); override;
    function IdSelecionado: Integer;
    procedure SelecionarId(AId: Integer);
    procedure SelecionarTexto(const ATexto: string);
    procedure AdicionarId(const ATexto: string; AId: Integer);
  end;

  TTipoColuna = (tcTexto, tcForte, tcSuave, tcMoeda, tcMoedaForte, tcData, tcNumero,
    tcInteiro, tcStatus, tcPercent);

  TColunaGrade = record
    Titulo: string;
    Campo: string;
    Tipo: TTipoColuna;
    Peso: Integer;
    Alinhamento: TAlignment;
  end;

  TGrade = class(TDrawGrid)
  private
    FColunas: TArray<TColunaGrade>;
    FLinhas: TArray<TArray<Variant>>;
    FIds: TArray<Integer>;
    FHover: Integer;
    FTextoVazio: string;
    procedure AjustarColunas;
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
    function FormatarValor(const V: Variant; Tipo: TTipoColuna): string;
  protected
    procedure DrawCell(ACol, ARow: Longint; ARect: TRect; AState: TGridDrawState); override;
    procedure Resize; override;
    procedure Paint; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure AddColuna(const Titulo, Campo: string; Tipo: TTipoColuna = tcTexto;
      Peso: Integer = 10; Alin: TAlignment = taLeftJustify);
    procedure Limpar;
    procedure AddLinha(AId: Integer; const Valores: array of Variant);
    procedure CarregarDataSet(DS: TDataSet);
    procedure Finalizar;
    function Quantidade: Integer;
    function LinhaSelecionada: Integer;
    function IdSelecionado: Integer;
    procedure SelecionarId(AId: Integer);
    procedure SelecionarLinha(AIndice: Integer);
    function Valor(ALinha, ACol: Integer): Variant;
    procedure Rolar(ADelta: Integer);
    property TextoVazio: string read FTextoVazio write FTextoVazio;
  end;

  TIconeCirculo = class(TGraphicControl)
  private
    FGlifo: string;
    FCorFundo: TColor;
    FCorIcone: TColor;
  protected
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    property Glifo: string read FGlifo write FGlifo;
    property CorFundo: TColor read FCorFundo write FCorFundo;
    property CorIcone: TColor read FCorIcone write FCorIcone;
  end;

  TGraficoBarras = class(TGraphicControl)
  private
    FRotulos: TArray<string>;
    FValores: TArray<Double>;
  protected
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Definir(const ARotulos: TArray<string>; const AValores: TArray<Double>);
  end;

  TSegmento = record
    Valor: Double;
    Cor: TColor;
  end;

  TBarraComposicao = class(TGraphicControl)
  private
    FSegmentos: TArray<TSegmento>;
  protected
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Definir(const ASegmentos: TArray<TSegmento>);
  end;

{ Construtores de interface (coordenadas lógicas a 96 DPI) }
function CorDoPai(C: TControl): TColor;
function LarguraTexto(F: TFont; const Texto: string): Integer;
function NovoPainel(AParent: TWinControl; AAlign: TAlign; ACor: TColor; ATam: Integer = 0): TPanel;
function NovoCard(AParent: TWinControl; X, Y, W, H: Integer): TCard;
function NovoRotulo(AParent: TWinControl; X, Y: Integer; const Texto: string;
  Tam: Integer = 9; Cor: TColor = COR_TEXTO_SUAVE; Negrito: Boolean = False): TLabel;
function NovoBotao(AParent: TWinControl; const ACaption, AIcone: string; AEstilo: TEstiloBotao;
  AOnClick: TNotifyEvent): TBotao;
function NovoEdit(AParent: TWinControl; X, Y, W: Integer; const Rotulo: string;
  Numerico: Boolean = False; const Sufixo: string = ''; const Prefixo: string = ''): TEditModerno;
function NovoCombo(AParent: TWinControl; X, Y, W: Integer; const Rotulo: string): TComboModerno;
function NovaData(AParent: TWinControl; X, Y, W: Integer; const Rotulo: string): TDateTimePicker;
function NovoMemo(AParent: TWinControl; X, Y, W, H: Integer; const Rotulo: string): TMemo;
function NovaCheck(AParent: TWinControl; X, Y, W: Integer; const Texto: string): TCheckBox;
procedure DefinirSomenteLeitura(E: TEditModerno; Valor: Boolean);

implementation

uses
  uUtil;

type
  TWinControlAcesso = class(TWinControl);

var
  BmpMedida: TBitmap = nil;

function CorDoPai(C: TControl): TColor;
begin
  if (C <> nil) and (C.Parent <> nil) then
  begin
    if C.Parent is TCard then
      Result := TCard(C.Parent).CorFundo
    else
      Result := TWinControlAcesso(C.Parent).Color;
  end
  else
    Result := COR_FUNDO;
end;

function LarguraTexto(F: TFont; const Texto: string): Integer;
begin
  if BmpMedida = nil then
    BmpMedida := TBitmap.Create;
  BmpMedida.Canvas.Font.Assign(F);
  Result := BmpMedida.Canvas.TextWidth(Texto);
end;

{ TCard }

constructor TCard.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle + [csAcceptsControls, csOpaque];
  FCorFundo := COR_CARD;
  FCorBorda := COR_BORDA;
  FRaio := S(12);
  DoubleBuffered := True;
  Color := COR_CARD;
end;

procedure TCard.SetCorFundo(const Value: TColor);
begin
  FCorFundo := Value;
  Color := Value;
  Invalidate;
end;

procedure TCard.WMEraseBkgnd(var Message: TWMEraseBkgnd);
begin
  Message.Result := 1;
end;

procedure TCard.Paint;
begin
  Canvas.Brush.Color := CorDoPai(Self);
  Canvas.FillRect(ClientRect);
  DesenharRetArredondado(Canvas, ClientRect, FRaio, FCorFundo, FCorBorda);
end;

{ TBotao }

constructor TBotao.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle + [csOpaque] - [csDoubleClicks];
  Width := S(120);
  Height := S(38);
  Cursor := crHandPoint;
  DoubleBuffered := True;
  Font.Name := FONTE;
  Font.Size := 9;
  Font.Style := [fsBold];
  FEstilo := ebSecundario;
end;

procedure TBotao.AjustarLargura;
var
  W: Integer;
begin
  W := LarguraTexto(Font, Caption) + S(32);
  if FIcone <> '' then
  begin
    if Caption = '' then
      W := Height
    else
      Inc(W, S(24));
  end;
  Width := W;
end;

procedure TBotao.CMEnabledChanged(var Message: TMessage);
begin
  inherited;
  Invalidate;
end;

procedure TBotao.CMMouseEnter(var Message: TMessage);
begin
  inherited;
  FHover := True;
  Invalidate;
end;

procedure TBotao.CMMouseLeave(var Message: TMessage);
begin
  inherited;
  FHover := False;
  FPressionado := False;
  Invalidate;
end;

procedure TBotao.CMTextChanged(var Message: TMessage);
begin
  inherited;
  Invalidate;
end;

procedure TBotao.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited;
  FPressionado := True;
  Invalidate;
end;

procedure TBotao.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  FPressionado := False;
  Invalidate;
  inherited;
end;

procedure TBotao.SetEstilo(const Value: TEstiloBotao);
begin
  FEstilo := Value;
  Invalidate;
end;

procedure TBotao.SetIcone(const Value: string);
begin
  FIcone := Value;
  Invalidate;
end;

procedure TBotao.WMEraseBkgnd(var Message: TWMEraseBkgnd);
begin
  Message.Result := 1;
end;

procedure TBotao.Paint;
var
  Fundo, Borda, Texto, Pai: TColor;
  R, RI, RT: TRect;
  WT, WTotal, X: Integer;
begin
  Pai := CorDoPai(Self);
  case FEstilo of
    ebPrimario:
      begin
        Fundo := IfThen(FHover, COR_PRIMARIA_HOVER, COR_PRIMARIA);
        Borda := clNone;
        Texto := clWhite;
      end;
    ebSucesso:
      begin
        Fundo := IfThen(FHover, Misturar(COR_SUCESSO, clBlack, 0.12), COR_SUCESSO);
        Borda := clNone;
        Texto := clWhite;
      end;
    ebPerigo:
      begin
        Fundo := IfThen(FHover, COR_PERIGO_SUAVE, clWhite);
        Borda := TColor($00CACDFE);
        Texto := COR_PERIGO;
      end;
    ebFantasma:
      begin
        Fundo := IfThen(FHover, COR_PRIMARIA_SUAVE, Pai);
        Borda := clNone;
        Texto := COR_PRIMARIA;
      end;
    ebSuave:
      begin
        Fundo := IfThen(FHover, COR_PRIMARIA_MEDIA, COR_PRIMARIA_SUAVE);
        Borda := clNone;
        Texto := COR_PRIMARIA;
      end;
  else
    Fundo := IfThen(FHover, COR_HOVER, clWhite);
    Borda := COR_BORDA_FORTE;
    Texto := COR_TEXTO;
  end;
  if FPressionado then
    Fundo := Misturar(Fundo, clBlack, 0.06);
  if not Enabled then
  begin
    Fundo := Misturar(Fundo, Pai, 0.55);
    Texto := Misturar(Texto, Pai, 0.55);
    if Borda <> clNone then
      Borda := Misturar(Borda, Pai, 0.5);
  end;

  Canvas.Brush.Color := Pai;
  Canvas.FillRect(ClientRect);
  R := ClientRect;
  DesenharRetArredondado(Canvas, R, S(8), Fundo, Borda);

  Canvas.Font.Assign(Font);
  Canvas.Font.Color := Texto;
  WT := Canvas.TextWidth(Caption);
  WTotal := WT;
  if FIcone <> '' then
  begin
    if Caption <> '' then
      Inc(WTotal, S(24))
    else
      WTotal := S(16);
  end;
  X := (Width - WTotal) div 2;
  if FIcone <> '' then
  begin
    RI := Rect(X, 0, X + S(16), Height);
    DesenharIcone(Canvas, RI, FIcone, Texto, 10);
    Inc(X, S(24));
  end;
  if Caption <> '' then
  begin
    Canvas.Font.Assign(Font);
    Canvas.Font.Color := Texto;
    RT := Rect(X, 0, X + WT + 2, Height);
    DesenharTexto(Canvas, RT, Caption, DT_LEFT or DT_VCENTER or DT_SINGLELINE);
  end;
end;

{ TItemMenu }

constructor TItemMenu.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle + [csOpaque];
  Height := S(42);
  Cursor := crHandPoint;
  DoubleBuffered := True;
end;

procedure TItemMenu.CMMouseEnter(var Message: TMessage);
begin
  inherited;
  FHover := True;
  Invalidate;
end;

procedure TItemMenu.CMMouseLeave(var Message: TMessage);
begin
  inherited;
  FHover := False;
  Invalidate;
end;

procedure TItemMenu.SetAtivo(const Value: Boolean);
begin
  FAtivo := Value;
  Invalidate;
end;

procedure TItemMenu.SetContador(const Value: Integer);
begin
  if FContador <> Value then
  begin
    FContador := Value;
    Invalidate;
  end;
end;

procedure TItemMenu.WMEraseBkgnd(var Message: TWMEraseBkgnd);
begin
  Message.Result := 1;
end;

procedure TItemMenu.Paint;
var
  R, RB: TRect;
  CorTexto, CorIcone: TColor;
  Txt: string;
  W: Integer;
begin
  Canvas.Brush.Color := COR_SIDEBAR;
  Canvas.FillRect(ClientRect);
  R := Rect(S(12), S(3), Width - S(12), Height - S(3));
  if FAtivo then
  begin
    DesenharRetArredondado(Canvas, R, S(8), COR_PRIMARIA, clNone);
    CorTexto := clWhite;
    CorIcone := clWhite;
  end
  else if FHover then
  begin
    DesenharRetArredondado(Canvas, R, S(8), COR_SIDEBAR_HOVER, clNone);
    CorTexto := clWhite;
    CorIcone := clWhite;
  end
  else
  begin
    CorTexto := COR_SIDEBAR_TEXTO;
    CorIcone := COR_SIDEBAR_TEXTO;
  end;
  DesenharIcone(Canvas, Rect(R.Left + S(12), R.Top, R.Left + S(36), R.Bottom), FIcone, CorIcone, 11);
  Canvas.Font.Name := FONTE;
  Canvas.Font.Size := 10;
  Canvas.Font.Style := [];
  if FAtivo then
    Canvas.Font.Style := [fsBold];
  Canvas.Font.Color := CorTexto;
  DesenharTexto(Canvas, Rect(R.Left + S(46), R.Top, R.Right - S(40), R.Bottom), Caption);

  if FContador > 0 then
  begin
    Txt := IntToStr(FContador);
    Canvas.Font.Size := 8;
    Canvas.Font.Style := [fsBold];
    W := Max(Canvas.TextWidth(Txt) + S(12), S(22));
    RB := Rect(R.Right - S(10) - W, R.Top + (R.Height - S(20)) div 2, R.Right - S(10),
      R.Top + (R.Height - S(20)) div 2 + S(20));
    if FAtivo then
      DesenharRetArredondado(Canvas, RB, S(10), COR_PRIMARIA_HOVER, clNone)
    else
      DesenharRetArredondado(Canvas, RB, S(10), COR_LARANJA, clNone);
    Canvas.Font.Color := clWhite;
    DesenharTexto(Canvas, RB, Txt, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
  end;
end;

{ TCaixa }

constructor TCaixa.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle + [csAcceptsControls, csOpaque];
  Height := S(38);
  Width := S(200);
  Color := clWhite;
  DoubleBuffered := True;
  Cursor := crIBeam;
  Font.Name := FONTE;
  Font.Size := 10;
end;

procedure TCaixa.CMFocusChanged(var Message: TCMFocusChanged);
var
  Novo: Boolean;
begin
  inherited;
  Novo := (Message.Sender <> nil) and (Message.Sender.Parent = Self);
  if Novo <> FFoco then
  begin
    FFoco := Novo;
    Invalidate;
  end;
end;

procedure TCaixa.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited;
  if (ControlCount > 0) and (Controls[0] is TWinControl) and TWinControl(Controls[0]).CanFocus then
    TWinControl(Controls[0]).SetFocus;
end;

procedure TCaixa.SetSomenteLeitura(const Value: Boolean);
var
  I: Integer;
begin
  FSomenteLeitura := Value;
  if Value then
    Color := COR_NEUTRO_SUAVE
  else
    Color := clWhite;
  for I := 0 to ControlCount - 1 do
    if Controls[I] is TCustomEdit then
      TWinControlAcesso(Controls[I]).Color := Color;
  Invalidate;
end;

procedure TCaixa.WMEraseBkgnd(var Message: TWMEraseBkgnd);
begin
  Message.Result := 1;
end;

procedure TCaixa.Resize;
begin
  inherited;
  Posicionar;
end;

procedure TCaixa.Posicionar;
var
  C: TControl;
  L, R: Integer;
begin
  if ControlCount = 0 then
    Exit;
  C := Controls[0];
  L := S(12);
  R := S(12);
  if FPrefixo <> '' then
    Inc(L, LarguraTexto(Font, FPrefixo) + S(6));
  if FSufixo <> '' then
    Inc(R, LarguraTexto(Font, FSufixo) + S(6));
  if C is TMemo then
    C.SetBounds(L, S(8), Width - L - R, Height - S(16))
  else
    C.SetBounds(L, (Height - C.Height) div 2, Width - L - R, C.Height);
end;

procedure TCaixa.Paint;
var
  R: TRect;
  Borda: TColor;
begin
  Canvas.Brush.Color := CorDoPai(Self);
  Canvas.FillRect(ClientRect);
  R := ClientRect;
  if FFoco and not FSomenteLeitura then
  begin
    DesenharRetArredondado(Canvas, R, S(9), COR_PRIMARIA_MEDIA, clNone);
    InflateRect(R, -S(2), -S(2));
    Borda := COR_PRIMARIA;
  end
  else
  begin
    InflateRect(R, -S(2), -S(2));
    Borda := COR_BORDA_FORTE;
  end;
  DesenharRetArredondado(Canvas, R, S(7), Color, Borda);
  Canvas.Font.Name := FONTE;
  Canvas.Font.Size := 10;
  Canvas.Font.Style := [];
  Canvas.Font.Color := COR_TEXTO_FRACO;
  if FPrefixo <> '' then
    DesenharTexto(Canvas, Rect(S(12), 0, Width, Height), FPrefixo);
  if FSufixo <> '' then
    DesenharTexto(Canvas, Rect(0, 0, Width - S(12), Height), FSufixo,
      DT_RIGHT or DT_VCENTER or DT_SINGLELINE);
end;

{ TEditModerno }

constructor TEditModerno.Create(AOwner: TComponent);
begin
  inherited;
  BorderStyle := bsNone;
  Font.Name := FONTE;
  Font.Size := 10;
  Font.Color := COR_TEXTO;
  FCasas := -1;
end;

procedure TEditModerno.CreateWnd;
begin
  inherited;
  // A altura final do edit só é conhecida após criar a janela
  if Parent is TCaixa then
    TCaixa(Parent).Posicionar;
end;

function TEditModerno.GetCaixa: TCaixa;
begin
  if Parent is TCaixa then
    Result := TCaixa(Parent)
  else
    Result := nil;
end;

function TEditModerno.GetValor: Double;
begin
  Result := ParseNum(Text, 0);
end;

procedure TEditModerno.SetValor(const Value: Double);
begin
  if FCasas < 0 then
    Text := FormatFloat('0.####', Value)
  else if FCasas = 0 then
    Text := FormatFloat('0', Value)
  else
    Text := FormatFloat('0.' + StringOfChar('0', FCasas), Value);
end;

procedure TEditModerno.KeyPress(var Key: Char);
begin
  if FNumerico and not ReadOnly then
  begin
    if Key = '.' then
      Key := FormatSettings.DecimalSeparator;
    if not CharInSet(Key, ['0'..'9', ',', '-', #8, #1, #3, #22, #24, #26]) then
      Key := #0
    else if (Key = ',') and (Pos(',', Text) > 0) and (Pos(',', SelText) = 0) then
      Key := #0;
  end;
  if Key = #13 then
  begin
    Key := #0;
    if GetParentForm(Self) <> nil then
      GetParentForm(Self).Perform(WM_NEXTDLGCTL, 0, 0);
    Exit;
  end;
  inherited KeyPress(Key);
end;

procedure TEditModerno.DoEnter;
begin
  inherited;
  if FNumerico then
  begin
    SelectAll;
    // O clique que deu o foco desfaz a seleção; refaz no MouseUp
    FSelecionarNoClique := True;
  end;
end;

procedure TEditModerno.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited;
  if FSelecionarNoClique then
  begin
    FSelecionarNoClique := False;
    if SelLength = 0 then
      SelectAll;
  end;
end;

procedure TEditModerno.DoExit;
begin
  FSelecionarNoClique := False;
  if FNumerico and (Trim(Text) <> '') and not ReadOnly then
    Valor := Valor;
  inherited;
end;

procedure DefinirSomenteLeitura(E: TEditModerno; Valor: Boolean);
begin
  E.ReadOnly := Valor;
  E.TabStop := not Valor;
  if E.Caixa <> nil then
    E.Caixa.SomenteLeitura := Valor;
end;

{ TComboModerno }

constructor TComboModerno.Create(AOwner: TComponent);
begin
  inherited;
  Style := csOwnerDrawFixed;
  Font.Name := FONTE;
  Font.Size := 10;
  Font.Color := COR_TEXTO;
  ItemHeight := S(28);
  DropDownCount := 12;
end;

procedure TComboModerno.AdicionarId(const ATexto: string; AId: Integer);
begin
  Items.AddObject(ATexto, TObject(NativeInt(AId)));
end;

function TComboModerno.IdSelecionado: Integer;
begin
  if ItemIndex < 0 then
    Result := 0
  else
    Result := Integer(NativeInt(Items.Objects[ItemIndex]));
end;

procedure TComboModerno.SelecionarId(AId: Integer);
begin
  ItemIndex := Items.IndexOfObject(TObject(NativeInt(AId)));
end;

procedure TComboModerno.SelecionarTexto(const ATexto: string);
var
  I: Integer;
begin
  for I := 0 to Items.Count - 1 do
    if SameText(Items[I], ATexto) then
    begin
      ItemIndex := I;
      Exit;
    end;
  if ATexto <> '' then
    ItemIndex := Items.Add(ATexto)
  else
    ItemIndex := -1;
end;

procedure TComboModerno.DrawItem(Index: Integer; Rect: TRect; State: TOwnerDrawState);
var
  Fundo, Texto: TColor;
  T: string;
  Orig: TRect;
begin
  Orig := Rect;
  if odComboBoxEdit in State then
  begin
    Fundo := clWhite;
    Texto := COR_TEXTO;
  end
  else if odSelected in State then
  begin
    Fundo := COR_PRIMARIA_SUAVE;
    Texto := COR_PRIMARIA;
  end
  else
  begin
    Fundo := clWhite;
    Texto := COR_TEXTO;
  end;
  if not Enabled then
    Texto := COR_TEXTO_FRACO;
  Canvas.Brush.Color := Fundo;
  Canvas.FillRect(Rect);
  if (Index >= 0) and (Index < Items.Count) then
    T := Items[Index]
  else
    T := '';
  Canvas.Font.Assign(Font);
  Canvas.Font.Color := Texto;
  Rect.Left := Rect.Left + S(8);
  DesenharTexto(Canvas, Rect, T);
  if odFocused in State then
    Canvas.DrawFocusRect(Orig); // desfaz o retângulo padrão (XOR)
end;

{ TGrade }

constructor TGrade.Create(AOwner: TComponent);
begin
  inherited;
  DefaultDrawing := False;
  DrawingStyle := gdsClassic;
  BorderStyle := bsNone;
  FixedCols := 0;
  FixedRows := 1;
  ColCount := 1;
  RowCount := 2;
  Options := [goRowSelect, goThumbTracking];
  ScrollBars := ssVertical;
  GridLineWidth := 0;
  DefaultRowHeight := S(44);
  RowHeights[0] := S(38);
  Color := clWhite;
  Font.Name := FONTE;
  Font.Size := 10;
  FHover := -1;
  FTextoVazio := 'Nenhum registro encontrado';
  DoubleBuffered := True;
end;

procedure TGrade.AddColuna(const Titulo, Campo: string; Tipo: TTipoColuna;
  Peso: Integer; Alin: TAlignment);
var
  C: TColunaGrade;
begin
  C.Titulo := Titulo;
  C.Campo := Campo;
  C.Tipo := Tipo;
  C.Peso := Peso;
  C.Alinhamento := Alin;
  FColunas := FColunas + [C];
  ColCount := Length(FColunas);
  AjustarColunas;
end;

procedure TGrade.Limpar;
begin
  FLinhas := nil;
  FIds := nil;
end;

procedure TGrade.AddLinha(AId: Integer; const Valores: array of Variant);
var
  L: TArray<Variant>;
  I: Integer;
begin
  SetLength(L, Length(Valores));
  for I := 0 to High(Valores) do
    L[I] := Valores[I];
  FLinhas := FLinhas + [L];
  FIds := FIds + [AId];
end;

procedure TGrade.CarregarDataSet(DS: TDataSet);
var
  L: TArray<Variant>;
  I: Integer;
  F: TField;
  Id: Integer;
begin
  Limpar;
  DS.First;
  while not DS.Eof do
  begin
    SetLength(L, Length(FColunas));
    for I := 0 to High(FColunas) do
    begin
      F := DS.FindField(FColunas[I].Campo);
      if F <> nil then
        L[I] := F.Value
      else
        L[I] := Null;
    end;
    F := DS.FindField('id');
    if F <> nil then
      Id := F.AsInteger
    else
      Id := 0;
    FLinhas := FLinhas + [L];
    FIds := FIds + [Id];
    DS.Next;
  end;
  Finalizar;
end;

procedure TGrade.Finalizar;
var
  Ant: Integer;
begin
  Ant := Row;
  RowCount := Max(Length(FLinhas), 1) + 1;
  RowHeights[0] := S(38);
  if (Ant >= 1) and (Ant < RowCount) then
    Row := Ant
  else
    Row := 1;
  AjustarColunas;
  Invalidate;
end;

function TGrade.Quantidade: Integer;
begin
  Result := Length(FLinhas);
end;

function TGrade.LinhaSelecionada: Integer;
begin
  Result := Row - 1;
  if (Result < 0) or (Result >= Length(FLinhas)) then
    Result := -1;
end;

function TGrade.IdSelecionado: Integer;
var
  L: Integer;
begin
  L := LinhaSelecionada;
  if L < 0 then
    Result := 0
  else
    Result := FIds[L];
end;

procedure TGrade.SelecionarId(AId: Integer);
var
  I: Integer;
begin
  for I := 0 to High(FIds) do
    if FIds[I] = AId then
    begin
      Row := I + 1;
      Exit;
    end;
end;

procedure TGrade.SelecionarLinha(AIndice: Integer);
begin
  if (AIndice >= 0) and (AIndice < Length(FLinhas)) then
    Row := AIndice + 1;
end;

function TGrade.Valor(ALinha, ACol: Integer): Variant;
begin
  if (ALinha >= 0) and (ALinha < Length(FLinhas)) and (ACol >= 0) and (ACol < Length(FLinhas[ALinha])) then
    Result := FLinhas[ALinha][ACol]
  else
    Result := Null;
end;

procedure TGrade.Rolar(ADelta: Integer);
var
  Novo: Integer;
begin
  Novo := TopRow - Sign(ADelta) * 3;
  Novo := EnsureRange(Novo, FixedRows, Max(FixedRows, RowCount - VisibleRowCount));
  if Novo <> TopRow then
    TopRow := Novo;
end;

procedure TGrade.AjustarColunas;
var
  I, Soma, Disp, Usado: Integer;
begin
  if Length(FColunas) = 0 then
    Exit;
  Soma := 0;
  for I := 0 to High(FColunas) do
    Inc(Soma, FColunas[I].Peso);
  Disp := ClientWidth;
  if Disp <= 0 then
    Exit;
  Usado := 0;
  for I := 0 to High(FColunas) - 1 do
  begin
    ColWidths[I] := Max(S(30), Disp * FColunas[I].Peso div Max(Soma, 1));
    Inc(Usado, ColWidths[I]);
  end;
  ColWidths[High(FColunas)] := Max(S(30), Disp - Usado);
end;

procedure TGrade.Resize;
begin
  inherited;
  AjustarColunas;
end;

procedure TGrade.CMMouseLeave(var Message: TMessage);
begin
  inherited;
  if FHover <> -1 then
  begin
    FHover := -1;
    Invalidate;
  end;
end;

procedure TGrade.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  C, R: Integer;
begin
  inherited;
  MouseToCell(X, Y, C, R);
  if R < 1 then
    R := -1;
  if R <> FHover then
  begin
    FHover := R;
    Invalidate;
  end;
end;

function TGrade.FormatarValor(const V: Variant; Tipo: TTipoColuna): string;
begin
  if VarIsNull(V) or VarIsEmpty(V) then
    Exit('');
  case Tipo of
    tcMoeda, tcMoedaForte: Result := FmtMoeda(VNum(V));
    tcData: Result := FmtData(VData(V));
    tcNumero: Result := FmtNum(VNum(V), 2);
    tcInteiro: Result := FmtNum(VNum(V), 0);
    tcPercent: Result := FmtPct(VNum(V));
  else
    Result := VarToStr(V);
  end;
end;

procedure TGrade.DrawCell(ACol, ARow: Longint; ARect: TRect; AState: TGridDrawState);
var
  Fundo: TColor;
  Col: TColunaGrade;
  Txt: string;
  R: TRect;
  Fmt: Cardinal;
  Linha: Integer;
begin
  if (ACol < 0) or (ACol > High(FColunas)) then
  begin
    Canvas.Brush.Color := clWhite;
    Canvas.FillRect(ARect);
    Exit;
  end;
  Col := FColunas[ACol];

  case Col.Alinhamento of
    taRightJustify: Fmt := DT_RIGHT;
    taCenter: Fmt := DT_CENTER;
  else
    Fmt := DT_LEFT;
  end;
  Fmt := Fmt or DT_VCENTER or DT_SINGLELINE or DT_END_ELLIPSIS;

  R := ARect;
  R.Left := R.Left + S(14);
  R.Right := R.Right - S(14);

  if ARow = 0 then
  begin
    Canvas.Brush.Color := COR_CABECALHO;
    Canvas.FillRect(ARect);
    Canvas.Pen.Color := COR_BORDA;
    Canvas.MoveTo(ARect.Left, ARect.Bottom - 1);
    Canvas.LineTo(ARect.Right, ARect.Bottom - 1);
    AjustarFonte(Canvas.Font, 8, COR_TEXTO_SUAVE, True);
    DesenharTexto(Canvas, R, AnsiUpperCase(Col.Titulo), Fmt);
    Exit;
  end;

  Linha := ARow - 1;
  Fundo := clWhite;
  if Linha < Length(FLinhas) then
  begin
    if ARow = Row then
      Fundo := COR_PRIMARIA_SUAVE
    else if ARow = FHover then
      Fundo := COR_HOVER;
  end;
  Canvas.Brush.Color := Fundo;
  Canvas.FillRect(ARect);
  if Linha >= Length(FLinhas) then
    Exit;

  Canvas.Pen.Color := COR_BORDA;
  Canvas.MoveTo(ARect.Left, ARect.Bottom - 1);
  Canvas.LineTo(ARect.Right, ARect.Bottom - 1);

  if ACol > High(FLinhas[Linha]) then
    Exit;
  Txt := FormatarValor(FLinhas[Linha][ACol], Col.Tipo);

  case Col.Tipo of
    tcStatus:
      begin
        if Col.Alinhamento = taCenter then
          DesenharPilula(Canvas, R.Left, R, Txt, True)
        else
          DesenharPilula(Canvas, R.Left, R, Txt);
        Exit;
      end;
    tcForte, tcMoedaForte: AjustarFonte(Canvas.Font, 10, COR_TEXTO, True);
    tcSuave: AjustarFonte(Canvas.Font, 9, COR_TEXTO_SUAVE);
  else
    AjustarFonte(Canvas.Font, 10, COR_TEXTO);
  end;
  DesenharTexto(Canvas, R, Txt, Fmt);
end;

procedure TGrade.Paint;
var
  R: TRect;
begin
  inherited;
  if Length(FLinhas) = 0 then
  begin
    R := Rect(0, RowHeights[0], ClientWidth, ClientHeight);
    Canvas.Brush.Color := clWhite;
    Canvas.FillRect(R);
    R.Bottom := Min(R.Bottom, R.Top + S(140));
    DesenharIcone(Canvas, Rect(R.Left, R.Top + S(20), R.Right, R.Top + S(70)), ICO_BUSCAR,
      COR_TEXTO_FRACO, 20);
    AjustarFonte(Canvas.Font, 10, COR_TEXTO_SUAVE);
    DesenharTexto(Canvas, Rect(R.Left, R.Top + S(70), R.Right, R.Top + S(100)), FTextoVazio,
      DT_CENTER or DT_VCENTER or DT_SINGLELINE);
  end;
end;

{ TIconeCirculo }

constructor TIconeCirculo.Create(AOwner: TComponent);
begin
  inherited;
  Width := S(44);
  Height := S(44);
  FCorFundo := COR_PRIMARIA_SUAVE;
  FCorIcone := COR_PRIMARIA;
end;

procedure TIconeCirculo.Paint;
begin
  DesenharRetArredondado(Canvas, ClientRect, S(10), FCorFundo, clNone);
  DesenharIcone(Canvas, ClientRect, FGlifo, FCorIcone, 14);
end;

{ TGraficoBarras }

constructor TGraficoBarras.Create(AOwner: TComponent);
begin
  inherited;
  Width := S(400);
  Height := S(220);
end;

procedure TGraficoBarras.Definir(const ARotulos: TArray<string>; const AValores: TArray<Double>);
begin
  FRotulos := ARotulos;
  FValores := AValores;
  Invalidate;
end;

procedure TGraficoBarras.Paint;
var
  I, N, AreaTopo, AreaBase, AreaAlt, Larg, Esp, X, H: Integer;
  MaxV: Double;
  R: TRect;
  Txt: string;
begin
  Canvas.Brush.Color := clWhite;
  Canvas.FillRect(ClientRect);
  N := Length(FValores);
  if N = 0 then
    Exit;
  MaxV := 0;
  for I := 0 to N - 1 do
    MaxV := Max(MaxV, FValores[I]);

  AreaTopo := S(24);
  AreaBase := Height - S(26);
  AreaAlt := AreaBase - AreaTopo;

  // Linhas de grade
  Canvas.Pen.Color := COR_BORDA;
  Canvas.Pen.Style := psDot;
  for I := 0 to 3 do
  begin
    H := AreaTopo + AreaAlt * I div 3;
    Canvas.MoveTo(0, H);
    Canvas.LineTo(Width, H);
  end;
  Canvas.Pen.Style := psSolid;

  Esp := Width div N;
  Larg := Min(S(46), Esp * 55 div 100);
  for I := 0 to N - 1 do
  begin
    X := I * Esp + (Esp - Larg) div 2;
    if MaxV > 0 then
      H := Round(AreaAlt * FValores[I] / MaxV)
    else
      H := 0;
    if (FValores[I] > 0) and (H < S(4)) then
      H := S(4);
    if H > 0 then
    begin
      R := Rect(X, AreaBase - H, X + Larg, AreaBase);
      if I = N - 1 then
        DesenharRetArredondado(Canvas, R, S(6), COR_PRIMARIA, clNone)
      else
        DesenharRetArredondado(Canvas, R, S(6), COR_PRIMARIA_MEDIA, clNone);
    end;
    // valor
    if FValores[I] > 0 then
    begin
      if FValores[I] >= 1000 then
        Txt := FormatFloat('0.0', FValores[I] / 1000) + 'k'
      else
        Txt := FormatFloat('0', FValores[I]);
      AjustarFonte(Canvas.Font, 8, COR_TEXTO, True);
      DesenharTexto(Canvas, Rect(I * Esp, AreaBase - H - S(20), (I + 1) * Esp, AreaBase - H - S(2)),
        Txt, DT_CENTER or DT_BOTTOM or DT_SINGLELINE);
    end;
    // rótulo
    if I < Length(FRotulos) then
    begin
      AjustarFonte(Canvas.Font, 8, COR_TEXTO_SUAVE);
      DesenharTexto(Canvas, Rect(I * Esp, AreaBase + S(4), (I + 1) * Esp, Height),
        FRotulos[I], DT_CENTER or DT_TOP or DT_SINGLELINE);
    end;
  end;
end;

{ TBarraComposicao }

constructor TBarraComposicao.Create(AOwner: TComponent);
begin
  inherited;
  Height := S(12);
  Width := S(200);
end;

procedure TBarraComposicao.Definir(const ASegmentos: TArray<TSegmento>);
begin
  FSegmentos := ASegmentos;
  Invalidate;
end;

procedure TBarraComposicao.Paint;
var
  G: TGPGraphics;
  P: TGPGraphicsPath;
  B: TGPSolidBrush;
  Total, X, W: Double;
  I: Integer;
  D: Single;
begin
  Canvas.Brush.Color := CorDoPai(Self);
  Canvas.FillRect(ClientRect);
  DesenharRetArredondado(Canvas, ClientRect, Height div 2, COR_NEUTRO_SUAVE, clNone);
  Total := 0;
  for I := 0 to High(FSegmentos) do
    Total := Total + Max(FSegmentos[I].Valor, 0);
  if Total <= 0 then
    Exit;
  G := TGPGraphics.Create(Canvas.Handle);
  P := TGPGraphicsPath.Create;
  try
    G.SetSmoothingMode(SmoothingModeAntiAlias);
    D := Height;
    P.AddArc(0.0, 0.0, D, D, 90.0, 180.0);
    P.AddArc(Width - D - 1.0, 0.0, D, D, 270.0, 180.0);
    P.CloseFigure;
    G.SetClip(P);
    X := 0;
    for I := 0 to High(FSegmentos) do
    begin
      W := Width * Max(FSegmentos[I].Valor, 0) / Total;
      if W <= 0 then
        Continue;
      B := TGPSolidBrush.Create(GPCor(FSegmentos[I].Cor));
      try
        G.FillRectangle(B, MakeRect(X, 0.0, W + 0.5, Height + 0.0));
      finally
        B.Free;
      end;
      X := X + W;
    end;
  finally
    P.Free;
    G.Free;
  end;
end;

{ Construtores }

function NovoPainel(AParent: TWinControl; AAlign: TAlign; ACor: TColor; ATam: Integer): TPanel;
begin
  Result := TPanel.Create(AParent);
  Result.Parent := AParent;
  Result.BevelOuter := bvNone;
  Result.ParentBackground := False;
  Result.ParentColor := False;
  Result.Color := ACor;
  Result.Caption := '';
  Result.Align := AAlign;
  if ATam > 0 then
  begin
    if AAlign in [alLeft, alRight] then
      Result.Width := S(ATam)
    else
      Result.Height := S(ATam);
  end;
end;

function NovoCard(AParent: TWinControl; X, Y, W, H: Integer): TCard;
begin
  Result := TCard.Create(AParent);
  Result.Parent := AParent;
  Result.SetBounds(S(X), S(Y), S(W), S(H));
end;

function NovoRotulo(AParent: TWinControl; X, Y: Integer; const Texto: string;
  Tam: Integer; Cor: TColor; Negrito: Boolean): TLabel;
begin
  Result := TLabel.Create(AParent);
  Result.Parent := AParent;
  Result.Transparent := True;
  AjustarFonte(Result.Font, Tam, Cor, Negrito);
  Result.Caption := Texto;
  Result.Left := S(X);
  Result.Top := S(Y);
end;

function NovoBotao(AParent: TWinControl; const ACaption, AIcone: string; AEstilo: TEstiloBotao;
  AOnClick: TNotifyEvent): TBotao;
begin
  Result := TBotao.Create(AParent);
  Result.Parent := AParent;
  Result.Caption := ACaption;
  Result.Icone := AIcone;
  Result.Estilo := AEstilo;
  Result.OnClick := AOnClick;
  Result.AjustarLargura;
end;

function NovaCaixa(AParent: TWinControl; X, Y, W, H: Integer): TCaixa;
begin
  Result := TCaixa.Create(AParent);
  Result.Parent := AParent;
  Result.SetBounds(S(X), S(Y), S(W), S(H));
end;

function NovoEdit(AParent: TWinControl; X, Y, W: Integer; const Rotulo: string;
  Numerico: Boolean; const Sufixo, Prefixo: string): TEditModerno;
var
  Cx: TCaixa;
  Y2: Integer;
begin
  Y2 := Y;
  if Rotulo <> '' then
  begin
    NovoRotulo(AParent, X, Y, Rotulo, 9, COR_TEXTO_SUAVE, True);
    Y2 := Y + 22;
  end;
  Cx := NovaCaixa(AParent, X, Y2, W, 40);
  Cx.Sufixo := Sufixo;
  Cx.Prefixo := Prefixo;
  Result := TEditModerno.Create(Cx);
  Result.Parent := Cx;
  Result.Numerico := Numerico;
  if Numerico then
    Result.Alignment := taRightJustify;
  Cx.Posicionar;
end;

function NovoCombo(AParent: TWinControl; X, Y, W: Integer; const Rotulo: string): TComboModerno;
begin
  if Rotulo <> '' then
    NovoRotulo(AParent, X, Y, Rotulo, 9, COR_TEXTO_SUAVE, True);
  Result := TComboModerno.Create(AParent);
  Result.Parent := AParent;
  Result.SetBounds(S(X), S(Y + 22 + 2), S(W), S(36));
end;

function NovaData(AParent: TWinControl; X, Y, W: Integer; const Rotulo: string): TDateTimePicker;
begin
  if Rotulo <> '' then
    NovoRotulo(AParent, X, Y, Rotulo, 9, COR_TEXTO_SUAVE, True);
  Result := TDateTimePicker.Create(AParent);
  Result.Parent := AParent;
  Result.Font.Name := FONTE;
  Result.Font.Size := 10;
  Result.SetBounds(S(X), S(Y + 22 + 2), S(W), S(36));
  Result.Date := Date;
end;

function NovoMemo(AParent: TWinControl; X, Y, W, H: Integer; const Rotulo: string): TMemo;
var
  Cx: TCaixa;
  Y2: Integer;
begin
  Y2 := Y;
  if Rotulo <> '' then
  begin
    NovoRotulo(AParent, X, Y, Rotulo, 9, COR_TEXTO_SUAVE, True);
    Y2 := Y + 22;
  end;
  Cx := NovaCaixa(AParent, X, Y2, W, H);
  Result := TMemo.Create(Cx);
  Result.Parent := Cx;
  Result.BorderStyle := bsNone;
  Result.ScrollBars := ssVertical;
  Result.Font.Name := FONTE;
  Result.Font.Size := 10;
  Result.Font.Color := COR_TEXTO;
  Result.WantReturns := True;
  Cx.Posicionar;
end;

function NovaCheck(AParent: TWinControl; X, Y, W: Integer; const Texto: string): TCheckBox;
begin
  Result := TCheckBox.Create(AParent);
  Result.Parent := AParent;
  Result.Caption := Texto;
  Result.Font.Name := FONTE;
  Result.Font.Size := 10;
  Result.Font.Color := COR_TEXTO;
  Result.Color := CorDoPai(Result);
  Result.SetBounds(S(X), S(Y), S(W), S(24));
end;

initialization

finalization
  BmpMedida.Free;

end.
