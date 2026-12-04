unit uCalculo;

{ Motor de precificação de peças impressas em 3D.

  Custo unitário =
      material        (peso g × preço do kg / 1000)
    + energia         (potência W / 1000 × horas × R$/kWh)
    + depreciação     (valor da impressora / vida útil h × horas)
    + manutenção      (R$/h × horas)
    + perdas/falhas   (% sobre material + energia + máquina)
    + mão de obra     (minutos de preparo/pós-processamento × R$/h)
    + extras          (insumos: ímãs, parafusos, tinta...)

  Preço = custo × (1 + margem%) ÷ (1 − impostos/taxas%)
  O divisor garante que, após descontar impostos e taxas de venda
  (marketplace, cartão), a margem desejada se mantém. }

interface

type
  TParamsCusto = record
    Quantidade: Double;
    PesoG: Double;
    TempoH: Double;
    PrecoKg: Double;
    PotenciaW: Double;
    CustoKwh: Double;
    ValorImpressora: Double;
    VidaUtilH: Double;
    ManutencaoH: Double;
    MaoObraMin: Double;
    ValorHoraMaoObra: Double;
    Extras: Double;
    TaxaFalhaPct: Double;
    MargemPct: Double;
    ImpostosPct: Double;
    Arredondar: Boolean;
    procedure Limpar;
  end;

  TResultadoCusto = record
    Material: Double;
    Energia: Double;
    Depreciacao: Double;
    Manutencao: Double;
    Falhas: Double;
    MaoObra: Double;
    Extras: Double;
    CustoUnit: Double;
    Lucro: Double;
    Impostos: Double;
    PrecoUnit: Double;
    Quantidade: Double;
    function Maquina: Double;
    function CustoTotal: Double;
    function PrecoTotal: Double;
    function LucroTotal: Double;
    function MargemRealPct: Double;
  end;

function CalcularCusto(const P: TParamsCusto): TResultadoCusto;
function AplicarPrecoManual(const R: TResultadoCusto; APreco, AImpostosPct: Double): TResultadoCusto;
function CustoHoraImpressora(PotenciaW, CustoKwh, Valor, VidaUtilH, ManutencaoH: Double): Double;
function Arredondar2(V: Double): Double;

implementation

uses
  System.Math;

function Arredondar2(V: Double): Double;
begin
  Result := RoundTo(V, -2);
end;

procedure TParamsCusto.Limpar;
begin
  Self := Default(TParamsCusto);
  Quantidade := 1;
end;

function TResultadoCusto.Maquina: Double;
begin
  Result := Depreciacao + Manutencao;
end;

function TResultadoCusto.CustoTotal: Double;
begin
  Result := CustoUnit * Quantidade;
end;

function TResultadoCusto.PrecoTotal: Double;
begin
  Result := Arredondar2(PrecoUnit * Quantidade);
end;

function TResultadoCusto.LucroTotal: Double;
begin
  Result := Lucro * Quantidade;
end;

function TResultadoCusto.MargemRealPct: Double;
begin
  if PrecoUnit > 0 then
    Result := Lucro / PrecoUnit * 100
  else
    Result := 0;
end;

function CustoHoraImpressora(PotenciaW, CustoKwh, Valor, VidaUtilH, ManutencaoH: Double): Double;
begin
  Result := (PotenciaW / 1000) * CustoKwh + ManutencaoH;
  if VidaUtilH > 0 then
    Result := Result + Valor / VidaUtilH;
end;

function CalcularCusto(const P: TParamsCusto): TResultadoCusto;
var
  Base, PrecoSemImposto, Divisor: Double;
begin
  Result := Default(TResultadoCusto);
  Result.Quantidade := Max(P.Quantidade, 0);
  if Result.Quantidade = 0 then
    Result.Quantidade := 1;

  Result.Material := Max(P.PesoG, 0) * Max(P.PrecoKg, 0) / 1000;
  Result.Energia := Max(P.PotenciaW, 0) / 1000 * Max(P.TempoH, 0) * Max(P.CustoKwh, 0);
  if P.VidaUtilH > 0 then
    Result.Depreciacao := Max(P.ValorImpressora, 0) / P.VidaUtilH * Max(P.TempoH, 0);
  Result.Manutencao := Max(P.ManutencaoH, 0) * Max(P.TempoH, 0);

  Base := Result.Material + Result.Energia + Result.Depreciacao + Result.Manutencao;
  Result.Falhas := Base * Max(P.TaxaFalhaPct, 0) / 100;
  Result.MaoObra := Max(P.MaoObraMin, 0) / 60 * Max(P.ValorHoraMaoObra, 0);
  Result.Extras := Max(P.Extras, 0);

  Result.CustoUnit := Base + Result.Falhas + Result.MaoObra + Result.Extras;

  PrecoSemImposto := Result.CustoUnit * (1 + Max(P.MargemPct, 0) / 100);
  Divisor := 1 - EnsureRange(P.ImpostosPct, 0, 95) / 100;
  Result.PrecoUnit := PrecoSemImposto / Divisor;

  if P.Arredondar and (Result.PrecoUnit > 0) then
    Result.PrecoUnit := Ceil(Result.PrecoUnit * 2 - 1E-9) / 2  // múltiplos de R$ 0,50
  else
    Result.PrecoUnit := Arredondar2(Result.PrecoUnit);

  Result.Impostos := Result.PrecoUnit * EnsureRange(P.ImpostosPct, 0, 95) / 100;
  Result.Lucro := Result.PrecoUnit - Result.Impostos - Result.CustoUnit;
end;

function AplicarPrecoManual(const R: TResultadoCusto; APreco, AImpostosPct: Double): TResultadoCusto;
begin
  Result := R;
  Result.PrecoUnit := Arredondar2(Max(APreco, 0));
  Result.Impostos := Result.PrecoUnit * EnsureRange(AImpostosPct, 0, 95) / 100;
  Result.Lucro := Result.PrecoUnit - Result.Impostos - Result.CustoUnit;
end;

end.
