object FOrcamento: TFOrcamento
  Left = 0
  Top = 0
  BorderIcons = [biSystemMenu, biMinimize]
  BorderStyle = bsSingle
  Caption = 'Or'#231'amento'
  ClientHeight = 733
  ClientWidth = 779
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Menu = MainMenu1
  Position = poScreenCenter
  OnShow = FormShow
  TextHeight = 15
  object PanelTitulo: TPanel
    Left = 0
    Top = 0
    Width = 779
    Height = 65
    Align = alTop
    TabOrder = 0
    object Label1: TLabel
      Left = 1
      Top = 1
      Width = 777
      Height = 40
      Align = alTop
      Alignment = taCenter
      Caption = 'Or'#231'amento'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -29
      Font.Name = 'Segoe UI'
      Font.Style = []
      ParentFont = False
      ExplicitWidth = 143
    end
  end
  object PanelInformacoesCliente: TPanel
    Left = 0
    Top = 65
    Width = 779
    Height = 232
    Align = alTop
    TabOrder = 1
    object GroupBox2: TGroupBox
      Left = 16
      Top = 6
      Width = 737
      Height = 203
      Caption = 'Dados do Or'#231'amento'
      TabOrder = 0
      object Label4: TLabel
        Left = 369
        Top = 63
        Width = 73
        Height = 15
        Caption = 'Data Emiss'#227'o:'
      end
      object Label5: TLabel
        Left = 407
        Top = 27
        Width = 35
        Height = 15
        Caption = 'Status:'
      end
      object Label7: TLabel
        Left = 409
        Top = 99
        Width = 24
        Height = 15
        Caption = 'Obs:'
      end
      object Label14: TLabel
        Left = 581
        Top = 27
        Width = 42
        Height = 15
        Caption = 'C'#243'digo:'
      end
      object GroupBox1: TGroupBox
        Left = 23
        Top = 24
        Width = 338
        Height = 154
        Caption = 'Cliente'
        TabOrder = 0
        object Label2: TLabel
          Left = 44
          Top = 37
          Width = 40
          Height = 15
          Caption = 'Cliente:'
        end
        object Label3: TLabel
          Left = 32
          Top = 75
          Width = 52
          Height = 15
          Caption = 'Endere'#231'o:'
        end
        object Label6: TLabel
          Left = 32
          Top = 115
          Width = 46
          Height = 15
          Caption = 'Contato:'
        end
        object EdRua: TEdit
          Left = 90
          Top = 72
          Width = 223
          Height = 23
          Enabled = False
          TabOrder = 0
        end
        object ComboBoxCliente: TComboBox
          Left = 90
          Top = 34
          Width = 223
          Height = 23
          Enabled = False
          TabOrder = 1
          OnCloseUp = ComboBoxClienteCloseUp
          OnKeyUp = ComboBoxClienteKeyUp
        end
        object EdContato: TEdit
          Left = 90
          Top = 112
          Width = 119
          Height = 23
          Enabled = False
          TabOrder = 2
        end
      end
      object ComboBoxStatus: TComboBox
        Left = 448
        Top = 24
        Width = 121
        Height = 23
        Enabled = False
        TabOrder = 1
        Items.Strings = (
          'ABERTO'
          'FECHADO'
          'CANCELADO')
      end
      object EdDataEmissao: TEdit
        Left = 448
        Top = 57
        Width = 121
        Height = 23
        Enabled = False
        TabOrder = 2
      end
      object MemoObs: TMemo
        Left = 448
        Top = 96
        Width = 258
        Height = 82
        Enabled = False
        TabOrder = 3
      end
      object EdCodigo: TEdit
        Left = 629
        Top = 24
        Width = 77
        Height = 23
        Enabled = False
        TabOrder = 4
      end
    end
  end
  object PanelInsercaoDePeca: TPanel
    Left = 0
    Top = 297
    Width = 779
    Height = 160
    Align = alTop
    TabOrder = 2
    object Label8: TLabel
      Left = 597
      Top = 15
      Width = 46
      Height = 15
      Caption = 'Peso (g):'
    end
    object Label9: TLabel
      Left = 585
      Top = 46
      Width = 58
      Height = 15
      Caption = 'Tempo (h):'
    end
    object Label10: TLabel
      Left = 546
      Top = 77
      Width = 97
      Height = 15
      Caption = 'Margem de Lucro:'
    end
    object Label11: TLabel
      Left = 207
      Top = 77
      Width = 99
      Height = 15
      Caption = 'Tipo de Filamento:'
    end
    object Label12: TLabel
      Left = 241
      Top = 46
      Width = 65
      Height = 15
      Caption = 'Quantidade:'
    end
    object Label13: TLabel
      Left = 258
      Top = 15
      Width = 46
      Height = 15
      Caption = 'Produto:'
    end
    object ComboBoxProduto: TComboBox
      Left = 312
      Top = 12
      Width = 226
      Height = 23
      Enabled = False
      TabOrder = 0
      OnChange = ComboBoxProdutoChange
      OnCloseUp = ComboBoxProdutoCloseUp
    end
    object EdPeso: TEdit
      Left = 647
      Top = 12
      Width = 103
      Height = 23
      Enabled = False
      TabOrder = 1
    end
    object EdTempo: TEdit
      Left = 647
      Top = 43
      Width = 103
      Height = 23
      Enabled = False
      TabOrder = 2
    end
    object EdMargemEspecifica: TEdit
      Left = 647
      Top = 74
      Width = 103
      Height = 23
      Enabled = False
      TabOrder = 3
    end
    object EdTipoFilamento: TEdit
      Left = 312
      Top = 74
      Width = 128
      Height = 23
      Enabled = False
      TabOrder = 4
    end
    object EdQuantidade: TEdit
      Left = 312
      Top = 43
      Width = 97
      Height = 23
      Enabled = False
      TabOrder = 5
    end
    object RadioGroupTipoDeProduto: TRadioGroup
      Left = 16
      Top = 12
      Width = 159
      Height = 91
      Caption = 'Tipo de Produto'
      Enabled = False
      ItemIndex = 0
      Items.Strings = (
        'Produto cadastrado'
        'Item manual')
      TabOrder = 6
      OnClick = RadioGroupTipoDeProdutoClick
    end
    object BtNovoProduto: TBitBtn
      Left = 167
      Top = 120
      Width = 102
      Height = 26
      Caption = 'F1 - Novo Item'
      Enabled = False
      TabOrder = 7
      OnClick = BtNovoProdutoClick
    end
    object BtAlterarItem: TBitBtn
      Left = 275
      Top = 120
      Width = 102
      Height = 26
      Caption = 'F2 - Alterar'
      Enabled = False
      TabOrder = 8
      OnClick = BtAlterarItemClick
    end
    object BtExcluirItem: TBitBtn
      Left = 383
      Top = 120
      Width = 102
      Height = 26
      Caption = 'F3 - Excluir'
      Enabled = False
      TabOrder = 9
    end
    object BtCancelarItem: TBitBtn
      Left = 491
      Top = 120
      Width = 102
      Height = 26
      Caption = 'F4 - Cancelar'
      Enabled = False
      TabOrder = 10
    end
    object EdDescricaoManual: TEdit
      Left = 310
      Top = 12
      Width = 228
      Height = 23
      Enabled = False
      TabOrder = 11
      Visible = False
    end
  end
  object PanelListaDePeca: TPanel
    Left = 0
    Top = 457
    Width = 779
    Height = 184
    Align = alTop
    TabOrder = 3
    object DBGridListaItens: TDBGrid
      Left = 1
      Top = 1
      Width = 777
      Height = 182
      Align = alClient
      DataSource = DataModulePrincipal.DataSourceItemPedido
      Enabled = False
      TabOrder = 0
      TitleFont.Charset = DEFAULT_CHARSET
      TitleFont.Color = clWindowText
      TitleFont.Height = -12
      TitleFont.Name = 'Segoe UI'
      TitleFont.Style = []
      Columns = <
        item
          Expanded = False
          FieldName = 'produto_id'
          Title.Caption = 'C'#243'digo Prod.'
          Width = 95
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'descricao'
          Title.Caption = 'Descri'#231#227'o produto'
          Width = 220
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'quantidade'
          Title.Caption = 'Quantidade'
          Width = 90
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'peso_gramas'
          Title.Caption = 'Peso (g)'
          Width = 100
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'tempo_horas'
          Title.Caption = 'Tempo (h)'
          Width = 90
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'preco_venda'
          Title.Caption = 'Valor item'
          Width = 120
          Visible = True
        end>
    end
  end
  object StatusBar1: TStatusBar
    Left = 0
    Top = 714
    Width = 779
    Height = 19
    Panels = <
      item
        Text = 'Vers'#227'o:'
        Width = 150
      end
      item
        Text = 'Banco:'
        Width = 200
      end
      item
        BiDiMode = bdLeftToRight
        ParentBiDiMode = False
        Text = 'Hora: '
        Width = 150
      end>
    ExplicitTop = 703
  end
  object Panel1: TPanel
    Left = 0
    Top = 641
    Width = 779
    Height = 73
    Align = alClient
    TabOrder = 5
    ExplicitHeight = 62
    object BtNovo: TBitBtn
      Left = 16
      Top = 11
      Width = 89
      Height = 35
      Caption = 'Novo'
      TabOrder = 0
      OnClick = BtNovoClick
    end
    object BtAlterar: TBitBtn
      Left = 112
      Top = 11
      Width = 89
      Height = 35
      Caption = 'Alterar'
      TabOrder = 1
    end
    object BtExcluir: TBitBtn
      Left = 207
      Top = 11
      Width = 89
      Height = 35
      Caption = 'Excluir'
      Enabled = False
      TabOrder = 2
    end
    object BtCancelar: TBitBtn
      Left = 302
      Top = 11
      Width = 89
      Height = 35
      Caption = 'Cancelar'
      Enabled = False
      TabOrder = 3
    end
  end
  object MainMenu1: TMainMenu
    Left = 648
    Top = 8
    object Menu1: TMenuItem
      Caption = 'Menu'
      object MenuCadastroEmpresa: TMenuItem
        Caption = 'Cadastro de empresa'
        OnClick = MenuCadastroEmpresaClick
      end
      object MenuCadastroCliente: TMenuItem
        Caption = 'Cadastro de Cliente'
        OnClick = MenuCadastroClienteClick
      end
      object MenuCadastrodeproduto3D: TMenuItem
        Caption = 'Cadastro de produto 3D'
        OnClick = MenuCadastrodeproduto3DClick
      end
      object MenuCadastroConfiguracao: TMenuItem
        Caption = 'Cadastro de configura'#231#245'es'
        OnClick = MenuCadastroConfiguracaoClick
      end
      object N1: TMenuItem
        Caption = '-'
      end
      object CadastrodeFormulas1: TMenuItem
        Caption = 'Avan'#231'ado'
        object MenuCadastrodeFormulas: TMenuItem
          Caption = 'Cadastro de Formulas'
        end
      end
    end
    object Relatrio1: TMenuItem
      Caption = 'Relat'#243'rio'
    end
    object Inf1: TMenuItem
      Caption = 'Inf.'
    end
  end
end
