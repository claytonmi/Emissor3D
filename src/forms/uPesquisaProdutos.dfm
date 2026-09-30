object uPesquisaProduto: TuPesquisaProduto
  Left = 0
  Top = 0
  BorderIcons = [biSystemMenu, biMinimize]
  BorderStyle = bsSingle
  Caption = 'Pesquisa de Produto'
  ClientHeight = 256
  ClientWidth = 465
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
    Width = 465
    Height = 256
    Align = alClient
    TabOrder = 0
    ExplicitWidth = 456
    object Label1: TLabel
      Left = 29
      Top = 27
      Width = 53
      Height = 15
      Caption = 'Pesquisar:'
    end
    object EdPesquisa: TEdit
      Left = 88
      Top = 24
      Width = 249
      Height = 23
      TabOrder = 0
    end
    object BtPesquisar: TBitBtn
      Left = 352
      Top = 23
      Width = 75
      Height = 25
      Caption = 'Pesquisar'
      TabOrder = 1
      OnClick = BtPesquisarClick
    end
    object DBGridListaProdutos: TDBGrid
      Left = 0
      Top = 64
      Width = 465
      Height = 153
      DataSource = DataModulePrincipal.DataSourcePesquisaProdutos
      ReadOnly = True
      TabOrder = 2
      TitleFont.Charset = DEFAULT_CHARSET
      TitleFont.Color = clWindowText
      TitleFont.Height = -12
      TitleFont.Name = 'Segoe UI'
      TitleFont.Style = []
      OnDblClick = DBGridListaProdutosDblClick
      Columns = <
        item
          Expanded = False
          FieldName = 'id'
          Title.Caption = 'C'#243'digo'
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'descricao'
          Title.Caption = 'Descri'#231#227'o'
          Width = 160
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'tipo_filamento'
          Title.Caption = 'Tipo Filamento'
          Width = 100
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'peso_gramas'
          Title.Caption = 'Peso Gramas'
          Width = 90
          Visible = True
        end>
    end
    object BtSelecionar: TBitBtn
      Left = 73
      Top = 223
      Width = 75
      Height = 25
      Caption = 'Selecionar'
      TabOrder = 3
      OnClick = BtSelecionarClick
    end
    object BtSair: TBitBtn
      Left = 263
      Top = 223
      Width = 75
      Height = 25
      Caption = 'Sair'
      TabOrder = 4
      OnClick = BtSairClick
    end
  end
end
