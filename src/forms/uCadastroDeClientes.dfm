object uCadastroCliente: TuCadastroCliente
  Left = 0
  Top = 0
  BorderIcons = [biSystemMenu, biMinimize]
  BorderStyle = bsSingle
  Caption = 'Cadastro de clientes'
  ClientHeight = 491
  ClientWidth = 475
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
    Width = 475
    Height = 434
    Align = alClient
    TabOrder = 0
    object Label1: TLabel
      Left = 38
      Top = 27
      Width = 33
      Height = 15
      Caption = 'Nome'
    end
    object Label2: TLabel
      Left = 38
      Top = 67
      Width = 21
      Height = 15
      Caption = 'CPF'
    end
    object Label3: TLabel
      Left = 38
      Top = 115
      Width = 43
      Height = 15
      Caption = 'Contato'
    end
    object EdNomeCliente: TEdit
      Left = 95
      Top = 24
      Width = 281
      Height = 23
      TabOrder = 0
    end
    object EdCPF: TEdit
      Left = 95
      Top = 64
      Width = 145
      Height = 23
      TabOrder = 1
    end
    object EdTelefone: TEdit
      Left = 95
      Top = 112
      Width = 145
      Height = 23
      TabOrder = 2
    end
    object GroupBox1: TGroupBox
      Left = 15
      Top = 152
      Width = 436
      Height = 265
      Caption = 'Endere'#231'o'
      TabOrder = 3
      object Label4: TLabel
        Left = 23
        Top = 68
        Width = 37
        Height = 15
        Caption = 'Cidade'
      end
      object Label5: TLabel
        Left = 23
        Top = 188
        Width = 21
        Height = 15
        Caption = 'CEP'
      end
      object Label6: TLabel
        Left = 23
        Top = 147
        Width = 20
        Height = 15
        Caption = 'Rua'
      end
      object Label7: TLabel
        Left = 23
        Top = 228
        Width = 44
        Height = 15
        Caption = 'N'#250'mero'
      end
      object Label8: TLabel
        Left = 23
        Top = 27
        Width = 35
        Height = 15
        Caption = 'Estado'
      end
      object Label9: TLabel
        Left = 23
        Top = 107
        Width = 31
        Height = 15
        Caption = 'Bairro'
      end
      object EdCidade: TEdit
        Left = 80
        Top = 65
        Width = 209
        Height = 23
        TabOrder = 0
      end
      object EdCep: TEdit
        Left = 80
        Top = 185
        Width = 129
        Height = 23
        TabOrder = 1
      end
      object EdRua: TEdit
        Left = 80
        Top = 144
        Width = 337
        Height = 23
        TabOrder = 2
      end
      object EdNumero: TEdit
        Left = 80
        Top = 225
        Width = 89
        Height = 23
        TabOrder = 3
      end
      object ComboBoxEstado: TComboBox
        Left = 80
        Top = 24
        Width = 208
        Height = 23
        TabOrder = 4
        OnChange = ComboBoxEstadoChange
      end
      object EdBairro: TEdit
        Left = 80
        Top = 104
        Width = 209
        Height = 23
        TabOrder = 5
      end
    end
  end
  object Panel2: TPanel
    Left = 0
    Top = 434
    Width = 475
    Height = 57
    Align = alBottom
    TabOrder = 1
    object BtSalvar: TBitBtn
      Left = 24
      Top = 13
      Width = 89
      Height = 33
      Caption = 'Salvar'
      TabOrder = 0
      OnClick = BtSalvarClick
    end
    object BtEditar: TBitBtn
      Left = 119
      Top = 13
      Width = 89
      Height = 33
      Caption = 'Pesquisar'
      TabOrder = 1
      OnClick = BtEditarClick
    end
    object BtSair: TBitBtn
      Left = 362
      Top = 13
      Width = 89
      Height = 33
      Caption = 'Sair'
      TabOrder = 2
      OnClick = BtSairClick
    end
    object BtExcluis: TBitBtn
      Left = 214
      Top = 13
      Width = 89
      Height = 33
      Caption = 'Excluir'
      TabOrder = 3
      OnClick = BtExcluisClick
    end
  end
end
