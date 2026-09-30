object uPesquisaCliente: TuPesquisaCliente
  Left = 0
  Top = 0
  BorderIcons = [biSystemMenu, biMinimize]
  BorderStyle = bsSingle
  Caption = 'Pesquisa de cliente'
  ClientHeight = 260
  ClientWidth = 453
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
    Width = 453
    Height = 260
    Align = alClient
    TabOrder = 0
    ExplicitTop = 8
    ExplicitWidth = 445
    ExplicitHeight = 73
    object Label1: TLabel
      Left = 13
      Top = 24
      Width = 53
      Height = 15
      Caption = 'Pesquisar:'
    end
    object BtSelecionar: TBitBtn
      Left = 73
      Top = 223
      Width = 75
      Height = 25
      Caption = 'Selecionar'
      TabOrder = 0
      OnClick = BtSelecionarClick
    end
    object EdPesquisar: TEdit
      Left = 73
      Top = 21
      Width = 265
      Height = 23
      TabOrder = 1
    end
    object BtPesquisar: TBitBtn
      Left = 344
      Top = 20
      Width = 75
      Height = 25
      Caption = 'Pesquisa'
      TabOrder = 2
      OnClick = BtPesquisarClick
    end
    object DBGridListaClientes: TDBGrid
      Left = 0
      Top = 64
      Width = 453
      Height = 153
      DataSource = DataModulePrincipal.DataSourceListaCliente
      ReadOnly = True
      TabOrder = 3
      TitleFont.Charset = DEFAULT_CHARSET
      TitleFont.Color = clWindowText
      TitleFont.Height = -12
      TitleFont.Name = 'Segoe UI'
      TitleFont.Style = []
      Columns = <
        item
          Expanded = False
          FieldName = 'id'
          Title.Caption = 'C'#243'digo'
          Width = 60
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'nome_cliente'
          Title.Caption = 'Nome Cliente'
          Width = 160
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'cpf'
          Title.Caption = 'CPF'
          Width = 100
          Visible = True
        end
        item
          Expanded = False
          FieldName = 'telefone'
          Title.Caption = 'Contato'
          Width = 100
          Visible = True
        end>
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
