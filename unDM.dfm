object dm: Tdm
  Height = 410
  Width = 766
  object FDConnection: TFDConnection
    Params.Strings = (
      'DriverID=PG')
    LoginPrompt = False
    Left = 32
    Top = 24
  end
  object qConsulta: TFDQuery
    Connection = FDConnection
    SQL.Strings = (
      'SELECT'
      '  codigousuario,'
      '  nomecompleto,'
      '  login,'
      '  senha,'
      '  foto,'
      '  nivel'
      'FROM data.usuario'
      '')
    Left = 32
    Top = 96
  end
  object FDPhysPgDriverLink1: TFDPhysPgDriverLink
    VendorLib = 'libpq.dll'
    Left = 128
    Top = 96
  end
end
