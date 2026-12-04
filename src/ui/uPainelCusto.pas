unit uPainelCusto;

{ Painéis compartilhados de precificação:
  - TPainelParametros: entradas (material, impressora, peso, tempo, margens...)
  - TPainelResumo: composição do preço em tempo real }

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Math, Vcl.Controls,
  Vcl.ExtCtrls, Vcl.StdCtrls, Vcl.Graphics, uTema, uComponentes, uCalculo, uServicos;

type
  TPainelParametros = class(TPanel)
  private
    FBase: TParamsCusto;
    FMateriais: TArray<TMaterialInfo>;
    FImpressoras: TArray<TImpressoraInfo>;
    FCarregando: Boolean;
    FOnMudou: TNotifyEvent;
    FRotQtd: TLabel;
    procedure Mudou(Sender: TObject);
    procedure MaterialChange(Sender: TObject);
    procedure ImpressoraChange(Sender: TObject);
    procedure AtualizarCustoHora;
    procedure SetMostrarQuantidade(const Value: Boolean);
    function GetMostrarQuantidade: Boolean;
  public
    CbMaterial: TComboModerno;
    EdPrecoKg: TEditModerno;
    CbImpressora: TComboModerno;
    EdCustoHora: TEditModerno;
    EdPeso: TEditModerno;
    EdHoras: TEditModerno;
    EdMinutos: TEditModerno;
    EdQtd: TEditModerno;
    EdMaoObra: TEditModerno;
    EdExtras: TEditModerno;
    EdMargem: TEditModerno;
    EdFalha: TEditModerno;
    EdImpostos: TEditModerno;
    constructor Create(AOwner: TComponent); override;
    procedure Construir(AParent: TWinControl; X, Y: Integer);
    procedure CarregarListas;
    procedure DefinirParams(const P: TParamsCusto; AMaterialId, AImpressoraId: Integer);
    procedure AplicarPadroes;
    function Params: TParamsCusto;
    function MaterialId: Integer;
    function MaterialNome: string;
    function ImpressoraId: Integer;
    property MostrarQuantidade: Boolean read GetMostrarQuantidade write SetMostrarQuantidade;
    property OnMudou: TNotifyEvent read FOnMudou write FOnMudou;
  end;

  TPainelResumo = class(TCard)
  private
    FBarra: TBarraComposicao;
    FValores: array[0..8] of TLabel;
    FPreco: TLabel;
    FTotal: TLabel;
    FMargem: TLabel;
    FRotTotal: TLabel;
    procedure Linha(Y: Integer; Indice: Integer; const Texto: string; Cor: TColor;
      Negrito: Boolean = False);
    procedure Divisor(Y: Integer);
  public
    constructor Create(AOwner: TComponent); override;
    procedure Construir;
    procedure Exibir(const R: TResultadoCusto);
  end;

const
  ALTURA_PARAMETROS = 372;
  LARGURA_PARAMETROS = 500;
  ALTURA_RESUMO = 520;

implementation

uses
  uUtil, uBanco;

{ TPainelParametros }

constructor TPainelParametros.Create(AOwner: TComponent);
begin
  inherited;
  BevelOuter := bvNone;
  ParentBackground := False;
  Color := clWhite;
  Caption := '';
  FBase.Limpar;
end;

procedure TPainelParametros.Construir(AParent: TWinControl; X, Y: Integer);

  function Num(AX, AY, AW: Integer; const Rot, Suf: string; const Pre: string = ''): TEditModerno;
  begin
    Result := NovoEdit(Self, AX, AY, AW, Rot, True, Suf, Pre);
    Result.OnChange := Mudou;
  end;

begin
  Parent := AParent;
  SetBounds(S(X), S(Y), S(LARGURA_PARAMETROS), S(ALTURA_PARAMETROS));
  Color := CorDoPai(Self);

  CbMaterial := NovoCombo(Self, 0, 0, 330, 'Material');
  CbMaterial.OnChange := MaterialChange;
  EdPrecoKg := Num(345, 0, 155, 'Preço do kg', '', 'R$');
  EdPrecoKg.Casas := 2;

  CbImpressora := NovoCombo(Self, 0, 74, 330, 'Impressora');
  CbImpressora.OnChange := ImpressoraChange;
  EdCustoHora := Num(345, 74, 155, 'Custo da máquina', '/h', 'R$');
  DefinirSomenteLeitura(EdCustoHora, True);

  EdPeso := Num(0, 148, 115, 'Peso', 'g');
  EdHoras := Num(130, 148, 115, 'Tempo de impressão', 'h');
  EdHoras.Casas := 0;
  EdMinutos := Num(255, 170, 115, '', 'min');
  EdMinutos.Casas := 0;
  EdQtd := Num(385, 148, 115, 'Quantidade', 'un');
  FRotQtd := TLabel(Controls[ControlCount - 2]);
  EdQtd.Casas := 0;

  EdMaoObra := Num(0, 222, 170, 'Mão de obra', 'min');
  EdMaoObra.Casas := 0;
  EdExtras := Num(255, 222, 245, 'Insumos extras (por peça)', '', 'R$');
  EdExtras.Casas := 2;

  EdMargem := Num(0, 296, 155, 'Margem de lucro', '%');
  EdFalha := Num(172, 296, 155, 'Perdas / falhas', '%');
  EdImpostos := Num(345, 296, 155, 'Impostos e taxas', '%');

  EdMaoObra.Hint := 'Minutos de trabalho manual por peça: fatiar, preparar, remover suportes, lixar, pintar.';
  EdMaoObra.ShowHint := True;
  EdMargem.Hint := 'Percentual aplicado sobre o custo de produção.';
  EdFalha.Hint := 'Reserva para impressões que falham (aplicada sobre material e máquina).';
  EdImpostos.Hint := 'Impostos, taxa de cartão/marketplace. O preço é calculado por divisor.';
  EdMargem.ShowHint := True;
  EdFalha.ShowHint := True;
  EdImpostos.ShowHint := True;
end;

function TPainelParametros.GetMostrarQuantidade: Boolean;
begin
  Result := EdQtd.Caixa.Visible;
end;

procedure TPainelParametros.SetMostrarQuantidade(const Value: Boolean);
begin
  EdQtd.Caixa.Visible := Value;
  if FRotQtd <> nil then
    FRotQtd.Visible := Value;
end;

procedure TPainelParametros.CarregarListas;
var
  M: TMaterialInfo;
  I: TImpressoraInfo;
  IdM, IdI: Integer;
begin
  IdM := CbMaterial.IdSelecionado;
  IdI := CbImpressora.IdSelecionado;
  FMateriais := ListarMateriais;
  FImpressoras := ListarImpressoras;
  FCarregando := True;
  try
    CbMaterial.Items.BeginUpdate;
    try
      CbMaterial.Items.Clear;
      CbMaterial.AdicionarId('— Sem material cadastrado —', 0);
      for M in FMateriais do
        CbMaterial.AdicionarId(M.Rotulo, M.Id);
    finally
      CbMaterial.Items.EndUpdate;
    end;
    CbImpressora.Items.BeginUpdate;
    try
      CbImpressora.Items.Clear;
      CbImpressora.AdicionarId('— Nenhuma —', 0);
      for I in FImpressoras do
        CbImpressora.AdicionarId(I.Nome, I.Id);
    finally
      CbImpressora.Items.EndUpdate;
    end;
    CbMaterial.SelecionarId(IdM);
    CbImpressora.SelecionarId(IdI);
  finally
    FCarregando := False;
  end;
end;

procedure TPainelParametros.AplicarPadroes;
var
  P: TParamsCusto;
  IdM, IdI: Integer;
begin
  P := ParamsPadrao;
  IdM := 0;
  IdI := 0;
  if Length(FMateriais) > 0 then
  begin
    IdM := FMateriais[0].Id;
    P.PrecoKg := FMateriais[0].PrecoKg;
  end;
  if Length(FImpressoras) > 0 then
  begin
    IdI := FImpressoras[0].Id;
    AplicarImpressora(P, FImpressoras[0]);
  end;
  DefinirParams(P, IdM, IdI);
end;

procedure TPainelParametros.DefinirParams(const P: TParamsCusto; AMaterialId, AImpressoraId: Integer);
var
  TotalMin: Integer;
begin
  FCarregando := True;
  try
    FBase := P;
    CbMaterial.SelecionarId(AMaterialId);
    if CbMaterial.ItemIndex < 0 then
      CbMaterial.ItemIndex := 0;
    CbImpressora.SelecionarId(AImpressoraId);
    if CbImpressora.ItemIndex < 0 then
      CbImpressora.ItemIndex := 0;
    EdPrecoKg.Valor := P.PrecoKg;
    EdPeso.Valor := P.PesoG;
    TotalMin := Round(P.TempoH * 60);
    EdHoras.Valor := TotalMin div 60;
    EdMinutos.Valor := TotalMin mod 60;
    EdQtd.Valor := Max(P.Quantidade, 1);
    EdMaoObra.Valor := P.MaoObraMin;
    EdExtras.Valor := P.Extras;
    EdMargem.Valor := P.MargemPct;
    EdFalha.Valor := P.TaxaFalhaPct;
    EdImpostos.Valor := P.ImpostosPct;
    AtualizarCustoHora;
  finally
    FCarregando := False;
  end;
end;

function TPainelParametros.Params: TParamsCusto;
begin
  Result := FBase;
  Result.PrecoKg := EdPrecoKg.Valor;
  Result.PesoG := EdPeso.Valor;
  Result.TempoH := EdHoras.Valor + EdMinutos.Valor / 60;
  if MostrarQuantidade then
    Result.Quantidade := Max(EdQtd.Valor, 1)
  else
    Result.Quantidade := 1;
  Result.MaoObraMin := EdMaoObra.Valor;
  Result.Extras := EdExtras.Valor;
  Result.MargemPct := EdMargem.Valor;
  Result.TaxaFalhaPct := EdFalha.Valor;
  Result.ImpostosPct := EdImpostos.Valor;
end;

function TPainelParametros.MaterialId: Integer;
begin
  Result := CbMaterial.IdSelecionado;
end;

function TPainelParametros.MaterialNome: string;
var
  M: TMaterialInfo;
begin
  Result := '';
  for M in FMateriais do
    if M.Id = MaterialId then
      Exit(M.Nome);
end;

function TPainelParametros.ImpressoraId: Integer;
begin
  Result := CbImpressora.IdSelecionado;
end;

procedure TPainelParametros.AtualizarCustoHora;
begin
  EdCustoHora.Valor := RoundTo(CustoHoraImpressora(FBase.PotenciaW, FBase.CustoKwh,
    FBase.ValorImpressora, FBase.VidaUtilH, FBase.ManutencaoH), -2);
  EdCustoHora.Casas := 2;
  EdCustoHora.Valor := EdCustoHora.Valor;
end;

procedure TPainelParametros.MaterialChange(Sender: TObject);
var
  M: TMaterialInfo;
begin
  if FCarregando then
    Exit;
  for M in FMateriais do
    if M.Id = MaterialId then
    begin
      EdPrecoKg.Valor := M.PrecoKg;
      Break;
    end;
  Mudou(Sender);
end;

procedure TPainelParametros.ImpressoraChange(Sender: TObject);
var
  I: TImpressoraInfo;
  Achou: Boolean;
begin
  if FCarregando then
    Exit;
  Achou := False;
  for I in FImpressoras do
    if I.Id = ImpressoraId then
    begin
      AplicarImpressora(FBase, I);
      Achou := True;
      Break;
    end;
  if not Achou then
  begin
    FBase.PotenciaW := 0;
    FBase.ValorImpressora := 0;
    FBase.VidaUtilH := 0;
    FBase.ManutencaoH := 0;
  end;
  AtualizarCustoHora;
  Mudou(Sender);
end;

procedure TPainelParametros.Mudou(Sender: TObject);
begin
  if FCarregando then
    Exit;
  if Assigned(FOnMudou) then
    FOnMudou(Self);
end;

{ TPainelResumo }

const
  COR_SEG: array[0..7] of TColor = (COR_PRIMARIA, COR_LARANJA, COR_INFO, COR_PERIGO,
    COR_ROXO, COR_TEAL, COR_SUCESSO, COR_TEXTO_FRACO);

constructor TPainelResumo.Create(AOwner: TComponent);
begin
  inherited;
end;

procedure TPainelResumo.Linha(Y: Integer; Indice: Integer; const Texto: string; Cor: TColor;
  Negrito: Boolean);
var
  L: TLabel;
  Ponto: TIconeCirculo;
begin
  if Cor <> clNone then
  begin
    Ponto := TIconeCirculo.Create(Self);
    Ponto.Parent := Self;
    Ponto.SetBounds(S(24), S(Y + 6), S(10), S(10));
    Ponto.CorFundo := Cor;
    Ponto.Glifo := '';
    NovoRotulo(Self, 42, Y, Texto, 10, COR_TEXTO_SUAVE, Negrito);
  end
  else
    NovoRotulo(Self, 24, Y, Texto, 10, COR_TEXTO, Negrito);
  L := NovoRotulo(Self, 0, Y, '', 10, COR_TEXTO, Negrito);
  L.AutoSize := False;
  L.Alignment := taRightJustify;
  L.SetBounds(Width - S(24) - S(150), S(Y), S(150), S(22));
  FValores[Indice] := L;
end;

procedure TPainelResumo.Divisor(Y: Integer);
var
  P: TShape;
begin
  P := TShape.Create(Self);
  P.Parent := Self;
  P.Pen.Color := COR_BORDA;
  P.Brush.Color := COR_BORDA;
  P.SetBounds(S(24), S(Y), Width - S(48), 1);
end;

procedure TPainelResumo.Construir;
var
  Y: Integer;
begin
  NovoRotulo(Self, 24, 20, 'Composição do preço', 11, COR_TEXTO, True);
  FBarra := TBarraComposicao.Create(Self);
  FBarra.Parent := Self;
  FBarra.SetBounds(S(24), S(54), Width - S(48), S(12));

  Y := 84;
  Linha(Y, 0, 'Material', COR_SEG[0]); Inc(Y, 28);
  Linha(Y, 1, 'Energia elétrica', COR_SEG[1]); Inc(Y, 28);
  Linha(Y, 2, 'Máquina (depreciação + manutenção)', COR_SEG[2]); Inc(Y, 28);
  Linha(Y, 3, 'Perdas e falhas', COR_SEG[3]); Inc(Y, 28);
  Linha(Y, 4, 'Mão de obra', COR_SEG[4]); Inc(Y, 28);
  Linha(Y, 5, 'Insumos extras', COR_SEG[5]); Inc(Y, 32);
  Divisor(Y); Inc(Y, 12);
  Linha(Y, 6, 'Custo unitário', clNone, True); Inc(Y, 28);
  Linha(Y, 7, 'Lucro', COR_SEG[6]); Inc(Y, 28);
  Linha(Y, 8, 'Impostos e taxas', COR_SEG[7]); Inc(Y, 34);
  Divisor(Y); Inc(Y, 16);

  NovoRotulo(Self, 24, Y, 'PREÇO SUGERIDO POR UNIDADE', 8, COR_TEXTO_SUAVE, True);
  Inc(Y, 20);
  FPreco := NovoRotulo(Self, 22, Y, 'R$ 0,00', 26, COR_PRIMARIA, True);
  Inc(Y, 54);
  FRotTotal := NovoRotulo(Self, 24, Y, 'Total', 10, COR_TEXTO_SUAVE);
  FTotal := NovoRotulo(Self, 0, Y - 2, '', 12, COR_TEXTO, True);
  FTotal.AutoSize := False;
  FTotal.Alignment := taRightJustify;
  FTotal.SetBounds(Width - S(24) - S(200), S(Y - 2), S(200), S(26));
  Inc(Y, 30);
  FMargem := NovoRotulo(Self, 24, Y, '', 9, COR_SUCESSO, True);
end;

procedure TPainelResumo.Exibir(const R: TResultadoCusto);
var
  Seg: TArray<TSegmento>;

  procedure AddSeg(V: Double; C: TColor);
  var
    X: TSegmento;
  begin
    X.Valor := V;
    X.Cor := C;
    Seg := Seg + [X];
  end;

begin
  FValores[0].Caption := FmtMoeda(R.Material);
  FValores[1].Caption := FmtMoeda(R.Energia);
  FValores[2].Caption := FmtMoeda(R.Maquina);
  FValores[3].Caption := FmtMoeda(R.Falhas);
  FValores[4].Caption := FmtMoeda(R.MaoObra);
  FValores[5].Caption := FmtMoeda(R.Extras);
  FValores[6].Caption := FmtMoeda(R.CustoUnit);
  FValores[7].Caption := FmtMoeda(R.Lucro);
  if R.Lucro < 0 then
    FValores[7].Font.Color := COR_PERIGO
  else
    FValores[7].Font.Color := COR_SUCESSO;
  FValores[8].Caption := FmtMoeda(R.Impostos);
  FPreco.Caption := FmtMoeda(R.PrecoUnit);
  FRotTotal.Caption := Format('Total (%s un.)', [FormatFloat('0.##', R.Quantidade)]);
  FTotal.Caption := FmtMoeda(R.PrecoTotal);
  FMargem.Caption := Format('Margem real de %s sobre o preço  ·  lucro total %s',
    [FmtPct(R.MargemRealPct), FmtMoeda(R.LucroTotal)]);
  if R.Lucro < 0 then
    FMargem.Font.Color := COR_PERIGO
  else
    FMargem.Font.Color := COR_SUCESSO;

  AddSeg(R.Material, COR_SEG[0]);
  AddSeg(R.Energia, COR_SEG[1]);
  AddSeg(R.Maquina, COR_SEG[2]);
  AddSeg(R.Falhas, COR_SEG[3]);
  AddSeg(R.MaoObra, COR_SEG[4]);
  AddSeg(R.Extras, COR_SEG[5]);
  AddSeg(Max(R.Lucro, 0), COR_SEG[6]);
  AddSeg(R.Impostos, COR_SEG[7]);
  FBarra.Definir(Seg);
end;

end.
