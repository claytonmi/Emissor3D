program uProjectEmissor3D;

uses
  Vcl.Forms,
  UPrincipal in 'forms\UPrincipal.pas' {FOrcamento},
  uCadastroEmpresa in 'forms\uCadastroEmpresa.pas' {FCadastroEmpresa},
  UDataModule in 'datamodules\UDataModule.pas' {DataModulePrincipal: TDataModule},
  uSplash in 'forms\uSplash.pas' {uSplashInicial},
  uCadastroDeClientes in 'forms\uCadastroDeClientes.pas' {uCadastroCliente},
  uPesquisaClientes in 'forms\uPesquisaClientes.pas' {uPesquisaCliente},
  uCadastroProdutos in 'forms\uCadastroProdutos.pas' {uCadastroProduto},
  uPesquisaProdutos in 'forms\uPesquisaProdutos.pas' {uPesquisaProduto},
  uCadastroConfiguracoes in 'forms\uCadastroConfiguracoes.pas' {uCadastroDeConfiguracao};

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;

  // Primeiro cria o DataModule
  Application.CreateForm(TDataModulePrincipal, DataModulePrincipal);
  // Depois cria o Splash (não será MainForm)
  uSplashInicial := TuSplashInicial.Create(nil);
  uSplashInicial.Show;
  uSplashInicial.Update;
  Application.ProcessMessages;
  uSplashInicial.SimularCarregamento;

  // Inicializa banco
  DataModulePrincipal.InitializeDatabase;


  // Cria tela principal
  Application.CreateForm(TFOrcamento, FOrcamento);

  // Fecha splash
  uSplashInicial.Close;
  uSplashInicial.Free;

  Application.Run;
end.
