object FCadastroEmpresa: TFCadastroEmpresa
  Left = 0
  Top = 0
  BorderIcons = [biSystemMenu, biMinimize, biHelp]
  BorderStyle = bsSingle
  Caption = 'Cadastro Empresa'
  ClientHeight = 595
  ClientWidth = 405
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnShow = FormShow
  TextHeight = 15
  object PanelInformacoes: TPanel
    Left = 0
    Top = 0
    Width = 405
    Height = 538
    Align = alClient
    TabOrder = 0
    ExplicitTop = -6
    ExplicitWidth = 607
    ExplicitHeight = 341
    object Label1: TLabel
      Left = 24
      Top = 35
      Width = 56
      Height = 15
      Caption = 'Nome Em.'
    end
    object Label2: TLabel
      Left = 24
      Top = 72
      Width = 31
      Height = 15
      Caption = 'Raz'#227'o'
    end
    object Label3: TLabel
      Left = 24
      Top = 109
      Width = 27
      Height = 15
      Caption = 'CNPJ'
    end
    object Label7: TLabel
      Left = 24
      Top = 147
      Width = 43
      Height = 15
      Caption = 'Contato'
    end
    object EdNome: TEdit
      Left = 95
      Top = 32
      Width = 241
      Height = 23
      TabOrder = 0
    end
    object EdRazao: TEdit
      Left = 95
      Top = 69
      Width = 241
      Height = 23
      TabOrder = 1
    end
    object EdCNPJ: TEdit
      Left = 95
      Top = 106
      Width = 154
      Height = 23
      TabOrder = 2
      OnKeyPress = ApenasNumeros
    end
    object GroupBox1: TGroupBox
      Left = 24
      Top = 184
      Width = 353
      Height = 137
      Caption = 'Endere'#231'o'
      TabOrder = 3
      object Label4: TLabel
        Left = 29
        Top = 65
        Width = 23
        Height = 15
        Caption = 'Rua.'
      end
      object Label5: TLabel
        Left = 29
        Top = 107
        Width = 44
        Height = 15
        Caption = 'N'#250'mero'
      end
      object Label6: TLabel
        Left = 29
        Top = 26
        Width = 37
        Height = 15
        Caption = 'Cidade'
      end
      object EdRua: TEdit
        Left = 95
        Top = 62
        Width = 241
        Height = 23
        TabOrder = 0
      end
      object EdNumero: TEdit
        Left = 95
        Top = 104
        Width = 75
        Height = 23
        TabOrder = 1
      end
      object EdCidade: TEdit
        Left = 95
        Top = 23
        Width = 241
        Height = 23
        TabOrder = 2
      end
    end
    object EdTelefone: TEdit
      Left = 95
      Top = 135
      Width = 154
      Height = 23
      TabOrder = 4
      OnKeyPress = ApenasNumeros
    end
    object GroupBox2: TGroupBox
      Left = 24
      Top = 327
      Width = 289
      Height = 194
      Caption = 'Logo'
      TabOrder = 5
      object ImageLogo: TImage
        Left = 20
        Top = 28
        Width = 150
        Height = 150
        Center = True
        Proportional = True
        Stretch = True
      end
      object BtPesquisa: TBitBtn
        Left = 192
        Top = 153
        Width = 75
        Height = 25
        Caption = 'Pesquisa'
        TabOrder = 0
        OnClick = BtPesquisaClick
      end
    end
  end
  object PanelBotoes: TPanel
    Left = 0
    Top = 538
    Width = 405
    Height = 57
    Align = alBottom
    TabOrder = 1
    ExplicitTop = 264
    ExplicitWidth = 607
    object BtSalvar: TBitBtn
      Left = 24
      Top = 16
      Width = 89
      Height = 33
      Caption = 'Salvar'
      TabOrder = 0
      OnClick = BtSalvarClick
    end
    object BtSair: TBitBtn
      Left = 294
      Top = 16
      Width = 89
      Height = 33
      Caption = 'Sair'
      TabOrder = 1
      OnClick = BtSairClick
    end
  end
  object OpenDialogLogo: TOpenDialog
    Filter = '*.png;*.jpg;*.jpeg|*.png;*.jpg;*.jpeg'#39
    Options = [ofPathMustExist, ofFileMustExist, ofEnableSizing]
    Left = 304
    Top = 112
  end
end
