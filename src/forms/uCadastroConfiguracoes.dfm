object uCadastroDeConfiguracao: TuCadastroDeConfiguracao
  Left = 0
  Top = 0
  BorderIcons = [biSystemMenu, biMinimize]
  BorderStyle = bsSingle
  Caption = 'Cadastro de configura'#231#245'es'
  ClientHeight = 557
  ClientWidth = 618
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnShow = FormShow
  TextHeight = 15
  object Panel1: TPanel
    Left = 0
    Top = 0
    Width = 618
    Height = 509
    Align = alClient
    TabOrder = 0
    ExplicitTop = -6
    ExplicitWidth = 604
    ExplicitHeight = 558
    object LbAjuda: TLabel
      Left = 1
      Top = 469
      Width = 616
      Height = 39
      Align = alBottom
      Alignment = taCenter
      AutoSize = False
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = 18
      Font.Name = 'Segoe UI'
      Font.Style = [fsItalic]
      ParentFont = False
      WordWrap = True
      ExplicitTop = 480
      ExplicitWidth = 369
    end
    object GroupBox1: TGroupBox
      Left = 16
      Top = 166
      Width = 295
      Height = 105
      Caption = 'Filamento'
      TabOrder = 1
      object Label9: TLabel
        Left = 41
        Top = 21
        Width = 102
        Height = 15
        Caption = 'Valor Filamento KG:'
      end
      object Label8: TLabel
        Left = 38
        Top = 64
        Width = 105
        Height = 15
        Caption = 'Valor por Grama Fil.:'
      end
      object EdCustoGramaFilamento: TEdit
        Left = 149
        Top = 61
        Width = 116
        Height = 23
        Color = clBtnFace
        ReadOnly = True
        TabOrder = 1
        OnKeyPress = PermitirSomenteDecimal
      end
      object EdValorFilamentoKG: TEdit
        Left = 149
        Top = 18
        Width = 116
        Height = 23
        TabOrder = 0
        OnEnter = CampoEnter
        OnExit = CampoExit
        OnKeyPress = PermitirSomenteDecimal
      end
    end
    object GroupBox2: TGroupBox
      Left = 16
      Top = 16
      Width = 295
      Height = 141
      Caption = 'Energia'
      TabOrder = 0
      object Label4: TLabel
        Left = 43
        Top = 61
        Width = 100
        Height = 15
        Caption = 'Potencia em watts:'
      end
      object Label5: TLabel
        Left = 63
        Top = 28
        Width = 80
        Height = 15
        Caption = 'Custo em Kwh:'
      end
      object Label6: TLabel
        Left = 61
        Top = 96
        Width = 82
        Height = 15
        Caption = 'Custo por hora:'
      end
      object EdCustokwh: TEdit
        Left = 149
        Top = 25
        Width = 116
        Height = 23
        TabOrder = 0
        OnEnter = CampoEnter
        OnExit = CampoExit
        OnKeyPress = PermitirSomenteDecimal
      end
      object EdCustoHoraMaquina: TEdit
        Left = 149
        Top = 93
        Width = 116
        Height = 23
        Color = clBtnFace
        ReadOnly = True
        TabOrder = 2
        OnKeyPress = PermitirSomenteDecimal
      end
      object EdPotenciaWatts: TEdit
        Left = 149
        Top = 58
        Width = 116
        Height = 23
        TabOrder = 1
        OnEnter = CampoEnter
        OnExit = CampoExit
        OnKeyPress = PermitirSomenteDecimal
      end
    end
    object GroupBox3: TGroupBox
      Left = 16
      Top = 284
      Width = 295
      Height = 177
      Caption = 'Custos fixos por pedido'
      TabOrder = 2
      object Label2: TLabel
        Left = 43
        Top = 29
        Width = 100
        Height = 15
        Caption = 'Custo embalagem:'
      end
      object Label3: TLabel
        Left = 38
        Top = 67
        Width = 105
        Height = 15
        Caption = 'Custo Acabamento:'
      end
      object Label10: TLabel
        Left = 85
        Top = 107
        Width = 58
        Height = 15
        Caption = 'Custo Fixo:'
      end
      object Label11: TLabel
        Left = 14
        Top = 145
        Width = 129
        Height = 15
        Caption = 'Tempo Prepara'#231'ao min.:'
      end
      object EdCustoEmbalagem: TEdit
        Left = 149
        Top = 26
        Width = 116
        Height = 23
        TabOrder = 0
        OnEnter = CampoEnter
        OnExit = CampoExit
        OnKeyPress = PermitirSomenteDecimal
      end
      object EdCustoAcabamento: TEdit
        Left = 149
        Top = 64
        Width = 116
        Height = 23
        TabOrder = 1
        OnEnter = CampoEnter
        OnExit = CampoExit
        OnKeyPress = PermitirSomenteDecimal
      end
      object EdCustofFxo: TEdit
        Left = 149
        Top = 104
        Width = 116
        Height = 23
        TabOrder = 2
        OnEnter = CampoEnter
        OnExit = CampoExit
        OnKeyPress = PermitirSomenteDecimal
      end
      object EdTempPreparacaoMin: TEdit
        Left = 149
        Top = 142
        Width = 116
        Height = 23
        TabOrder = 3
        OnEnter = CampoEnter
        OnExit = CampoExit
        OnKeyPress = PermitirSomenteDecimal
      end
    end
    object GroupBox4: TGroupBox
      Left = 341
      Top = 284
      Width = 260
      Height = 105
      Caption = 'Margens'
      TabOrder = 5
      object Label7: TLabel
        Left = 69
        Top = 21
        Width = 46
        Height = 15
        Caption = '% Lucro:'
      end
      object Label1: TLabel
        Left = 14
        Top = 64
        Width = 104
        Height = 15
        Caption = 'Margem de erro %:'
      end
      object EdPorcentagemLucro: TEdit
        Left = 124
        Top = 18
        Width = 113
        Height = 23
        TabOrder = 0
        OnEnter = CampoEnter
        OnExit = CampoExit
        OnKeyPress = PermitirSomenteDecimal
      end
      object EdMargemErro: TEdit
        Left = 124
        Top = 61
        Width = 113
        Height = 23
        TabOrder = 1
        OnEnter = CampoEnter
        OnExit = CampoExit
        OnKeyPress = PermitirSomenteDecimal
      end
    end
    object GroupBox5: TGroupBox
      Left = 341
      Top = 16
      Width = 260
      Height = 141
      Caption = 'Deprecia'#231#227'o'
      TabOrder = 3
      object Label12: TLabel
        Left = 27
        Top = 28
        Width = 91
        Height = 15
        Caption = 'Valor impressora:'
      end
      object Label13: TLabel
        Left = 19
        Top = 61
        Width = 99
        Height = 15
        Caption = 'Vida util por horas:'
      end
      object EdValorImpressora: TEdit
        Left = 124
        Top = 25
        Width = 113
        Height = 23
        TabOrder = 0
        OnEnter = CampoEnter
        OnExit = CampoExit
        OnKeyPress = PermitirSomenteDecimal
      end
      object EdVidaUtilHoras: TEdit
        Left = 124
        Top = 54
        Width = 113
        Height = 23
        TabOrder = 1
        OnEnter = CampoEnter
        OnExit = CampoExit
        OnKeyPress = PermitirSomenteDecimal
      end
    end
    object GroupBox6: TGroupBox
      Left = 341
      Top = 166
      Width = 260
      Height = 105
      Caption = 'Manuten'#231#227'o'
      TabOrder = 4
      object Label14: TLabel
        Left = 11
        Top = 37
        Width = 104
        Height = 15
        Caption = 'Custo Manuten'#231#227'o:'
      end
      object EdManutencaoMensal: TEdit
        Left = 124
        Top = 34
        Width = 113
        Height = 23
        TabOrder = 0
        OnEnter = CampoEnter
        OnExit = CampoExit
        OnKeyPress = PermitirSomenteDecimal
      end
    end
  end
  object Panel2: TPanel
    Left = 0
    Top = 509
    Width = 618
    Height = 48
    Align = alBottom
    TabOrder = 1
    ExplicitTop = 520
    ExplicitWidth = 358
    object BtSalvar: TBitBtn
      Left = 27
      Top = 6
      Width = 75
      Height = 35
      Caption = 'Salvar'
      TabOrder = 0
      OnClick = BtSalvarClick
    end
    object BtSair: TBitBtn
      Left = 510
      Top = 6
      Width = 75
      Height = 35
      Caption = 'Sair'
      TabOrder = 1
      OnClick = BtSairClick
    end
  end
end
