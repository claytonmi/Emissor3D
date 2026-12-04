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
  uAtualizacao in 'core\uAtualizacao.pas',
  uMercadoPago in 'core\uMercadoPago.pas',
  uCobranca in 'core\uCobranca.pas',
  uDocumentoHTML in 'core\uDocumentoHTML.pas',
  uTema in 'ui\uTema.pas',
  uComponentes in 'ui\uComponentes.pas',
  uPainelCusto in 'ui\uPainelCusto.pas',
  uAvisoAtualizacao in 'ui\uAvisoAtualizacao.pas',
  uAvisoPagamento in 'ui\uAvisoPagamento.pas',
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
  Mutex: THandle;
  Janela: HWND;

begin
  // Uma instância só. O instalador também usa este mutex para saber se o app está aberto.
  Mutex := CreateMutex(nil, False, MUTEX_INSTANCIA);
  if (Mutex <> 0) and (GetLastError = ERROR_ALREADY_EXISTS) then
  begin
    Janela := FindWindow('TFrmPrincipal', nil);
    if Janela <> 0 then
    begin
      if IsIconic(Janela) then
        ShowWindow(Janela, SW_RESTORE);
      SetForegroundWindow(Janela);
    end;
    Exit;
  end;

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
