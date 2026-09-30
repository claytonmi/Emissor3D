object DataModulePrincipal: TDataModulePrincipal
  Height = 696
  Width = 764
  object FDConnectionPrincipal: TFDConnection
    Params.Strings = (
      'Database=C:\Users\clayt\AppData\Local\DBEmissor3D\banco.db'
      'DriverID=SQLite')
    FormatOptions.AssignedValues = [fvMaxStringSize]
    FormatOptions.MaxStringSize = 255
    Left = 96
    Top = 24
  end
  object FDPhysSQLiteDriverLink: TFDPhysSQLiteDriverLink
    Left = 256
    Top = 24
  end
  object FDQueryEmpresa: TFDQuery
    Connection = FDConnectionPrincipal
    SQL.Strings = (
      'SELECT * FROM empresa;')
    Left = 96
    Top = 120
  end
  object FDQueryCliente: TFDQuery
    Connection = FDConnectionPrincipal
    SQL.Strings = (
      'SELECT * FROM cliente;')
    Left = 96
    Top = 184
  end
  object FDQueryPedido: TFDQuery
    Connection = FDConnectionPrincipal
    SQL.Strings = (
      'SELECT * FROM pedido;')
    Left = 96
    Top = 336
  end
  object FDQueryEstado: TFDQuery
    Connection = FDConnectionPrincipal
    SQL.Strings = (
      'SELECT * FROM estado;')
    Left = 192
    Top = 184
  end
  object FDQuerySistema: TFDQuery
    Connection = FDConnectionPrincipal
    SQL.Strings = (
      'SELECT * FROM sistema;')
    Left = 96
    Top = 408
  end
  object FDQueryEndereco: TFDQuery
    Connection = FDConnectionPrincipal
    SQL.Strings = (
      'SELECT * FROM endereco;')
    Left = 296
    Top = 184
  end
  object DataSourceListaCliente: TDataSource
    DataSet = FDQueryPesquisaCliente
    OnDataChange = DataSourceListaClienteDataChange
    Left = 240
    Top = 256
  end
  object FDQueryPesquisaCliente: TFDQuery
    Connection = FDConnectionPrincipal
    FetchOptions.AssignedValues = [evMode]
    FetchOptions.Mode = fmAll
    SQL.Strings = (
      'SELECT * FROM cliente;')
    Left = 96
    Top = 256
  end
  object FDQueryProduto: TFDQuery
    Connection = FDConnectionPrincipal
    SQL.Strings = (
      'SELECT * FROM produto;')
    Left = 96
    Top = 480
  end
  object DataSourcePesquisaProdutos: TDataSource
    DataSet = FDQueryPesquisaProduto
    OnDataChange = DataSourceListaClienteDataChange
    Left = 256
    Top = 544
  end
  object FDQueryPesquisaProduto: TFDQuery
    Connection = FDConnectionPrincipal
    SQL.Strings = (
      'SELECT * FROM produto;')
    Left = 96
    Top = 544
  end
  object FDQueryConfiguracao: TFDQuery
    Connection = FDConnectionPrincipal
    SQL.Strings = (
      'SELECT * FROM configuracao LIMIT 1')
    Left = 96
    Top = 608
  end
  object FDQueryItemPedido: TFDQuery
    Connection = FDConnectionPrincipal
    SQL.Strings = (
      'SELECT * FROM itempedido;')
    Left = 216
    Top = 335
  end
  object DataSourceItemPedido: TDataSource
    DataSet = FDQueryItemPedido
    OnDataChange = DataSourceListaClienteDataChange
    Left = 344
    Top = 336
  end
  object FDQueryPedidoPesquisa: TFDQuery
    Connection = FDConnectionPrincipal
    SQL.Strings = (
      'SELECT * FROM pedido;'
      '')
    Left = 496
    Top = 336
  end
  object DataSourcePesquisaPedido: TDataSource
    DataSet = FDQueryItemPedido
    OnDataChange = DataSourceListaClienteDataChange
    Left = 648
    Top = 336
  end
end
