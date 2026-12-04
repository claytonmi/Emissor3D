program uProjectEmissor3D;

uses
  Winapi.Windows,
  System.SysUtils,
  Vcl.Forms,
  uUtil in 'core\uUtil.pas',
  uCalculo in 'core\uCalculo.pas',
  uBanco in 'core\uBanco.pas',
  uServicos in 'core\uServicos.pas',
  uQRCode in 'core\uQRCode.pas',
  uPix in 'core\uPix.pas',
  uRecebimento in 'core\uRecebimento.pas',
  uDocumentoHTML in 'core\uDocumentoHTML.pas',
  uTema in 'ui\uTema.pas',
  uComponentes in 'ui\uComponentes.pas',
  uPainelCusto in 'ui\uPainelCusto.pas',
  uDlgBase in 'dialogs\uDlgBase.pas',
  uDlgCadastros in 'dialogs\uDlgCadastros.pas',
  uDlgItem in 'dialogs\uDlgItem.pas',
  uDlgPix in 'dialogs\uDlgPix.pas',
  uDlgDocumento in 'dialogs\uDlgDocumento.pas',
  uPaginaBase in 'pages\uPaginaBase.pas',
  uPagDashboard in 'pages\uPagDashboard.pas',
  uPagCalculadora in 'pages\uPagCalculadora.pas',
  uPagDocumentos in 'pages\uPagDocumentos.pas',
  uPagCadastros in 'pages\uPagCadastros.pas',
  uPagConfiguracoes in 'pages\uPagConfiguracoes.pas',
  uSplash in 'forms\uSplash.pas',
  uPrincipal in 'forms\uPrincipal.pas';

{$R *.res}

var
  Splash: TFrmSplash;

begin
  {$WARN SYMBOL_PLATFORM OFF}
  ReportMemoryLeaksOnShutdown := DebugHook <> 0;
  {$WARN SYMBOL_PLATFORM ON}
  FormatSettings := TFormatSettings.Create('pt-BR');
  Application.UpdateFormatSettings := False;
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.Title := 'Emissor3D';

  Splash := TFrmSplash.Create(nil);
  try
    Splash.Show;
    Splash.Status('Abrindo banco de dados...', 35);
    Banco := TBanco.Create;
    try
      Banco.Inicializar;
    except
      on E: Exception do
      begin
        Splash.Hide;
        MsgErro('Não foi possível abrir o banco de dados.' + sLineBreak + sLineBreak + E.Message);
        Exit;
      end;
    end;
    Splash.Status('Preparando a interface...', 75);
    Application.CreateForm(TFrmPrincipal, FrmPrincipal);
    Splash.Status('Pronto!', 100);
  finally
    Splash.Free;
  end;
  Application.Run;
  FreeAndNil(Banco);
end.
