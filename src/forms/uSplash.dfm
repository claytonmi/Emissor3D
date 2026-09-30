object uSplashInicial: TuSplashInicial
  Left = 0
  Top = 0
  Align = alCustom
  BorderIcons = []
  BorderStyle = bsNone
  ClientHeight = 234
  ClientWidth = 462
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
    Width = 462
    Height = 234
    Align = alClient
    Caption = 'Emissor 3D'
    TabOrder = 0
    ExplicitHeight = 188
    object ProgressBar1: TProgressBar
      Left = 1
      Top = 216
      Width = 460
      Height = 17
      Align = alBottom
      TabOrder = 0
      ExplicitTop = 170
    end
  end
end
