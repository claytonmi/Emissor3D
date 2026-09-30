unit uCadastroConfiguracoes;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.Buttons, UDataModule;

type
  TuCadastroDeConfiguracao = class(TForm)
    Panel1: TPanel;
    Panel2: TPanel;
    GroupBox1: TGroupBox;
    Label9: TLabel;
    EdCustoGramaFilamento: TEdit;
    Label8: TLabel;
    EdValorFilamentoKG: TEdit;
    GroupBox2: TGroupBox;
    Label4: TLabel;
    EdCustokwh: TEdit;
    Label5: TLabel;
    GroupBox3: TGroupBox;
    Label2: TLabel;
    EdCustoEmbalagem: TEdit;
    Label3: TLabel;
    EdCustoAcabamento: TEdit;
    BtSalvar: TBitBtn;
    BtSair: TBitBtn;
    LbAjuda: TLabel;
    Label6: TLabel;
    EdCustoHoraMaquina: TEdit;
    GroupBox4: TGroupBox;
    EdPorcentagemLucro: TEdit;
    Label7: TLabel;
    EdMargemErro: TEdit;
    Label1: TLabel;
    EdCustofFxo: TEdit;
    Label10: TLabel;
    EdTempPreparacaoMin: TEdit;
    Label11: TLabel;
    GroupBox5: TGroupBox;
    EdValorImpressora: TEdit;
    Label12: TLabel;
    EdVidaUtilHoras: TEdit;
    Label13: TLabel;
    GroupBox6: TGroupBox;
    Label14: TLabel;
    EdManutencaoMensal: TEdit;
    EdPotenciaWatts: TEdit;

    procedure PermitirSomenteDecimal(Sender: TObject; var Key: Char);
    procedure ValidarCampoDecimal(Edit: TEdit; Min, Max: Double);
    procedure CalcularCustosAutomaticos;
    procedure CampoEnter(Sender: TObject);
    procedure CampoExit(Sender: TObject);
    procedure BtSairClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure BtSalvarClick(Sender: TObject);
  private
    procedure CarregarConfiguracao;
    { Private declarations }
  public
    { Public declarations }
  end;

var
  uCadastroDeConfiguracao: TuCadastroDeConfiguracao;

implementation

{$R *.dfm}

{ ============================= }
{ CALCULOS AUTOMÁTICOS }
{ ============================= }


procedure TuCadastroDeConfiguracao.BtSalvarClick(Sender: TObject);
begin
  with DataModulePrincipal do
  begin
    FDConnectionPrincipal.StartTransaction;
    try

      // Verifica se já existe configuração
      FDQueryConfiguracao.Close;
      FDQueryConfiguracao.SQL.Text := 'SELECT id FROM configuracao LIMIT 1';
      FDQueryConfiguracao.Open;

      if FDQueryConfiguracao.IsEmpty then
      begin
        FDQueryConfiguracao.Close;
        FDQueryConfiguracao.SQL.Text :=
          'INSERT INTO configuracao (' +
          'margem_erro, porcentagem_lucro, ' +
          'custo_embalagem, custo_acabamento, custo_fixo, tempo_preparacao_min, ' +
          'custo_kwh, potencia_watts, ' +
          'valor_impressora, vida_util_horas, ' +
          'custo_manutencao, ' +
          'valor_filamento_kg, custo_grama_filamento, ' +
          'custo_hora_maquina' +
          ') VALUES (' +
          ':margem_erro, :lucro, ' +
          ':custo_embalagem, :custo_acabamento, :custo_fixo, :tempo_prep, ' +
          ':custo_kwh, :potencia, ' +
          ':valor_impressora, :vida_util, ' +
          ':manutencao, ' +
          ':valor_filamento, :custo_grama, ' +
          ':custo_hora)';

      end
      else
      begin
        FDQueryConfiguracao.Close;
        FDQueryConfiguracao.SQL.Text :=
          'UPDATE configuracao SET ' +
          'margem_erro = :margem_erro, ' +
          'porcentagem_lucro = :lucro, ' +
          'custo_embalagem = :custo_embalagem, ' +
          'custo_acabamento = :custo_acabamento, ' +
          'custo_fixo = :custo_fixo, ' +
          'tempo_preparacao_min = :tempo_prep, ' +
          'custo_kwh = :custo_kwh, ' +
          'potencia_watts = :potencia, ' +
          'valor_impressora = :valor_impressora, ' +
          'vida_util_horas = :vida_util, ' +
          'custo_manutencao = :manutencao, ' +
          'valor_filamento_kg = :valor_filamento, ' +
          'custo_grama_filamento = :custo_grama, ' +
          'custo_hora_maquina = :custo_hora';

      end;

      // 🔹 Parâmetros
      FDQueryConfiguracao.ParamByName('margem_erro').AsFloat := StrToFloat(EdMargemErro.Text);
      FDQueryConfiguracao.ParamByName('lucro').AsFloat := StrToFloat(EdPorcentagemLucro.Text);
      FDQueryConfiguracao.ParamByName('custo_embalagem').AsFloat := StrToFloat(EdCustoEmbalagem.Text);
      FDQueryConfiguracao.ParamByName('custo_acabamento').AsFloat := StrToFloat(EdCustoAcabamento.Text);
      FDQueryConfiguracao.ParamByName('custo_fixo').AsFloat := StrToFloat(EdCustofFxo.Text);
      FDQueryConfiguracao.ParamByName('tempo_prep').AsFloat := StrToFloat(EdTempPreparacaoMin.Text);
      FDQueryConfiguracao.ParamByName('custo_kwh').AsFloat := StrToFloat(EdCustokwh.Text);
      FDQueryConfiguracao.ParamByName('potencia').AsFloat := StrToFloat(EdPotenciaWatts.Text);
      FDQueryConfiguracao.ParamByName('valor_impressora').AsFloat := StrToFloat(EdValorImpressora.Text);
      FDQueryConfiguracao.ParamByName('vida_util').AsFloat := StrToFloat(EdVidaUtilHoras.Text);
      FDQueryConfiguracao.ParamByName('manutencao').AsFloat := StrToFloat(EdManutencaoMensal.Text);
      FDQueryConfiguracao.ParamByName('valor_filamento').AsFloat := StrToFloat(EdValorFilamentoKG.Text);
      FDQueryConfiguracao.ParamByName('custo_grama').AsFloat := StrToFloat(EdCustoGramaFilamento.Text);
      FDQueryConfiguracao.ParamByName('custo_hora').AsFloat := StrToFloat(EdCustoHoraMaquina.Text);

      FDQueryConfiguracao.ExecSQL;

      FDConnectionPrincipal.Commit;

      ShowMessage('Configuração salva com sucesso!');

    except
      FDConnectionPrincipal.Rollback;
      ShowMessage('Erro ao salvar configuração.');
      raise;
    end;
  end;
end;


procedure TuCadastroDeConfiguracao.CalcularCustosAutomaticos;
var
  ValorKG, Potencia, CustoKwh,
  ValorImpressora, VidaUtil,
  ManutencaoTotal: Double;

  CustoEnergiaHora,
  CustoDepreciacaoHora,
  CustoManutencaoHora,
  CustoHoraFinal: Double;
begin
  { ==== CUSTO POR GRAMA ==== }

  if TryStrToFloat(EdValorFilamentoKG.Text, ValorKG) then
    EdCustoGramaFilamento.Text :=
      FormatFloat('0.0000', ValorKG / 1000)
  else
    EdCustoGramaFilamento.Text := '0.0000';

  { ==== CUSTO HORA ==== }

  if not TryStrToFloat(EdPotenciaWatts.Text, Potencia) then Potencia := 0;
  if not TryStrToFloat(EdCustokwh.Text, CustoKwh) then CustoKwh := 0;
  if not TryStrToFloat(EdValorImpressora.Text, ValorImpressora) then ValorImpressora := 0;
  if not TryStrToFloat(EdVidaUtilHoras.Text, VidaUtil) then VidaUtil := 0;
  if not TryStrToFloat(EdManutencaoMensal.Text, ManutencaoTotal) then ManutencaoTotal := 0;

  { Energia }
  CustoEnergiaHora := (Potencia / 1000) * CustoKwh;

  { Depreciação }
  if VidaUtil > 0 then
    CustoDepreciacaoHora := ValorImpressora / VidaUtil
  else
    CustoDepreciacaoHora := 0;

  { Manutenção distribuída na vida útil }
  if VidaUtil > 0 then
    CustoManutencaoHora := ManutencaoTotal / VidaUtil
  else
    CustoManutencaoHora := 0;

  { Total }
  CustoHoraFinal :=
    CustoEnergiaHora +
    CustoDepreciacaoHora +
    CustoManutencaoHora;

  EdCustoHoraMaquina.Text :=
    FormatFloat('0.00', CustoHoraFinal);
end;


{ ============================= }
{ VALIDAÇÃO DECIMAL }
{ ============================= }

procedure TuCadastroDeConfiguracao.PermitirSomenteDecimal(Sender: TObject; var Key: Char);
var
  Edit: TEdit;
begin
  Edit := Sender as TEdit;

  if Key in ['0'..'9'] then Exit;
  if Key = #8 then Exit;

  if (Key = ',') then
  begin
    if Pos(',', Edit.Text) > 0 then
      Key := #0;
    Exit;
  end;

  Key := #0;
end;

procedure TuCadastroDeConfiguracao.ValidarCampoDecimal(Edit: TEdit; Min, Max: Double);
var
  Valor: Double;
begin
  if not TryStrToFloat(Edit.Text, Valor) then
  begin
    Edit.Text := '0';
    Exit;
  end;

  if Valor < Min then
    Edit.Text := FloatToStr(Min);

  if Valor > Max then
    Edit.Text := FloatToStr(Max);
end;

{ ============================= }
{ AJUDA CONTEXTUAL }
{ ============================= }

procedure TuCadastroDeConfiguracao.CampoEnter(Sender: TObject);
begin
  if Sender = EdPorcentagemLucro then
    LbAjuda.Caption := 'Lucro geral aplicado sobre o custo final. Ex: 40 = 40%.'

  else if Sender = EdMargemErro then
    LbAjuda.Caption := 'Percentual extra para cobrir falhas e desperdícios.'

  else if Sender = EdValorFilamentoKG then
    LbAjuda.Caption := 'Valor pago por 1kg de filamento. Ex: 120,00.'

  else if Sender = EdCustokwh then
    LbAjuda.Caption := 'Valor do kWh cobrado na sua conta de luz.'

  else if Sender = EdPotenciaWatts then
    LbAjuda.Caption := 'Potência média da impressora em Watts. Ex: 350.'

  else if Sender = EdValorImpressora then
    LbAjuda.Caption := 'Valor total investido na impressora.'

  else if Sender = EdVidaUtilHoras then
    LbAjuda.Caption := 'Vida útil estimada da impressora em horas. Ex: 5000.'

  else if Sender = EdManutencaoMensal then
    LbAjuda.Caption := 'Valor TOTAL estimado de manutenção durante toda a vida útil.'

  else if Sender = EdCustoEmbalagem then
    LbAjuda.Caption := 'Custo fixo de embalagem por pedido.'

  else if Sender = EdCustoAcabamento then
    LbAjuda.Caption := 'Custo médio de acabamento por peça.'

  else if Sender = EdCustofFxo then
    LbAjuda.Caption := 'Outros custos fixos aplicados por pedido.'

  else if Sender = EdTempPreparacaoMin then
    LbAjuda.Caption := 'Tempo extra de preparação antes da impressão (em minutos).';
end;


procedure TuCadastroDeConfiguracao.CampoExit(Sender: TObject);
begin
  LbAjuda.Caption := '';
  CalcularCustosAutomaticos;
end;


{ ============================= }
{ FORM SHOW }
{ ============================= }

procedure TuCadastroDeConfiguracao.FormShow(Sender: TObject);
begin
  EdCustoGramaFilamento.ReadOnly := True;
  EdCustoHoraMaquina.ReadOnly := True;

  EdCustoGramaFilamento.Color := clBtnFace;
  EdCustoHoraMaquina.Color := clBtnFace;
  CarregarConfiguracao;

end;

{ ============================= }

procedure TuCadastroDeConfiguracao.BtSairClick(Sender: TObject);
begin
  Close;
end;

procedure TuCadastroDeConfiguracao.CarregarConfiguracao;
begin
  with DataModulePrincipal do
  begin
    FDQueryConfiguracao.Close;
    FDQueryConfiguracao.SQL.Text := 'SELECT * FROM configuracao LIMIT 1';
    FDQueryConfiguracao.Open;

    if not FDQueryConfiguracao.IsEmpty then
    begin
      EdMargemErro.Text :=
        FDQueryConfiguracao.FieldByName('margem_erro').AsString;

      EdPorcentagemLucro.Text :=
        FDQueryConfiguracao.FieldByName('porcentagem_lucro').AsString;

      EdCustoEmbalagem.Text :=
        FDQueryConfiguracao.FieldByName('custo_embalagem').AsString;

      EdCustoAcabamento.Text :=
        FDQueryConfiguracao.FieldByName('custo_acabamento').AsString;

      EdCustofFxo.Text :=
        FDQueryConfiguracao.FieldByName('custo_fixo').AsString;

      EdTempPreparacaoMin.Text :=
        FDQueryConfiguracao.FieldByName('tempo_preparacao_min').AsString;

      EdCustokwh.Text :=
        FDQueryConfiguracao.FieldByName('custo_kwh').AsString;

      EdPotenciaWatts.Text :=
        FDQueryConfiguracao.FieldByName('potencia_watts').AsString;

      EdValorImpressora.Text :=
        FDQueryConfiguracao.FieldByName('valor_impressora').AsString;

      EdVidaUtilHoras.Text :=
        FDQueryConfiguracao.FieldByName('vida_util_horas').AsString;

      EdManutencaoMensal.Text :=
        FDQueryConfiguracao.FieldByName('custo_manutencao').AsString;

      EdValorFilamentoKG.Text :=
        FDQueryConfiguracao.FieldByName('valor_filamento_kg').AsString;

      EdCustoGramaFilamento.Text :=
        FDQueryConfiguracao.FieldByName('custo_grama_filamento').AsString;

      EdCustoHoraMaquina.Text :=
        FDQueryConfiguracao.FieldByName('custo_hora_maquina').AsString;
    end;
  end;
end;



end.
