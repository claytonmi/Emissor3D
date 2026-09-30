object uCadastroProduto: TuCadastroProduto
  Left = 0
  Top = 0
  BorderIcons = [biSystemMenu, biMinimize]
  BorderStyle = bsSingle
  Caption = 'Cadastro de produtos'
  ClientHeight = 469
  ClientWidth = 450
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
    Width = 450
    Height = 412
    Align = alTop
    TabOrder = 0
    object Label1: TLabel
      Left = 46
      Top = 35
      Width = 54
      Height = 15
      Caption = 'Descri'#231#227'o:'
    end
    object Label2: TLabel
      Left = 10
      Top = 75
      Width = 90
      Height = 15
      Caption = 'Peso em gramas:'
    end
    object Label3: TLabel
      Left = 60
      Top = 116
      Width = 40
      Height = 15
      Caption = 'Tempo:'
    end
    object Label4: TLabel
      Left = 17
      Top = 194
      Width = 83
      Height = 15
      Caption = 'Tipo Filamento:'
    end
    object Label5: TLabel
      Left = 19
      Top = 156
      Width = 81
      Height = 15
      Caption = 'Margem Lucro:'
    end
    object Label6: TLabel
      Left = 76
      Top = 236
      Width = 24
      Height = 15
      Caption = 'Obs:'
    end
    object EdDescricao: TEdit
      Left = 110
      Top = 32
      Width = 281
      Height = 23
      TabOrder = 0
      OnChange = EdDescricaoChange
      OnExit = EdDescricaoExit
    end
    object EdPesoEmGramas: TEdit
      Left = 110
      Top = 72
      Width = 281
      Height = 23
      TabOrder = 1
      TextHint = '0.01 at'#233' 10000 gramas (ex: 150.5)'
      OnExit = EdPesoEmGramasExit
      OnKeyPress = EdPesoEmGramasKeyPress
    end
    object EdTempoHoras: TEdit
      Left = 110
      Top = 113
      Width = 281
      Height = 23
      TabOrder = 2
      TextHint = 'Horas decimais (ex: 1.5 = 1h30)'
      OnExit = EdTempoHorasExit
      OnKeyPress = EdTempoHorasKeyPress
    end
    object CheckBoxAtivo: TCheckBox
      Left = 281
      Top = 156
      Width = 81
      Height = 17
      Caption = 'Ativo'
      TabOrder = 3
    end
    object EdMargemLucro: TEdit
      Left = 110
      Top = 153
      Width = 120
      Height = 23
      TabOrder = 4
      TextHint = 'Opcional (%). Ex: 40'
      OnExit = EdMargemLucroExit
      OnKeyPress = EdMargemLucroKeyPress
    end
    object MemoOBS: TMemo
      Left = 110
      Top = 233
      Width = 281
      Height = 160
      TabOrder = 5
    end
    object ComboTipoFilamento: TComboBox
      Left = 110
      Top = 191
      Width = 147
      Height = 23
      TabOrder = 6
    end
  end
  object Panel2: TPanel
    Left = 0
    Top = 412
    Width = 450
    Height = 57
    Align = alClient
    TabOrder = 1
    object BtSalvar: TBitBtn
      Left = 21
      Top = 16
      Width = 76
      Height = 33
      Caption = 'Salvar'
      TabOrder = 0
      OnClick = BtSalvarClick
    end
    object BtAlterar: TBitBtn
      Left = 103
      Top = 16
      Width = 76
      Height = 33
      Caption = 'Alterar'
      TabOrder = 1
      OnClick = BtAlterarClick
    end
    object BitBtn5: TBitBtn
      Left = 334
      Top = 16
      Width = 76
      Height = 33
      Caption = 'Sair'
      TabOrder = 2
      OnClick = BitBtn5Click
    end
  end
end
