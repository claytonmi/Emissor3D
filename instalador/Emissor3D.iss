; Instalador do Emissor3D (Inno Setup 6)
; Gerado por instalador\publicar.ps1 — a versão vem de /DAppVersao=X.Y
;
; Instala por usuário (%LOCALAPPDATA%\Programs\Emissor3D), sem pedir administrador.
; Atualização automática: o app roda este setup com /SILENT /ATUALIZAR=1;
; o setup espera o app fechar, instala por cima e abre o app de novo.

#ifndef AppVersao
  #define AppVersao "0.0"
#endif

#define AppNome "Emissor3D"
#define AppExe "Emissor3D.exe"
#define AppSite "https://claytonmi.github.io/Emissor3D/"

[Setup]
AppId={{8C6E2D1A-3B7F-4E5A-9D21-6F0B4A7C3E91}
AppName={#AppNome}
AppVersion={#AppVersao}
AppVerName={#AppNome} {#AppVersao}
AppPublisher={#AppNome}
AppPublisherURL={#AppSite}
AppSupportURL={#AppSite}
AppUpdatesURL={#AppSite}
AppCopyright=Emissor3D
DefaultDirName={autopf}\{#AppNome}
DefaultGroupName={#AppNome}
DisableProgramGroupPage=yes
DisableDirPage=auto
DisableReadyPage=yes
PrivilegesRequired=lowest
OutputDir=..\saida
OutputBaseFilename=Emissor3D-Setup-{#AppVersao}
SetupIconFile=..\src\Emissor3D.ico
UninstallDisplayIcon={app}\{#AppExe}
UninstallDisplayName={#AppNome}
WizardStyle=modern
WizardSizePercent=100
Compression=lzma2/max
SolidCompression=yes
CloseApplications=yes
RestartApplications=no
ShowLanguageDialog=no
VersionInfoVersion={#AppVersao}.0.0
VersionInfoCompany={#AppNome}
VersionInfoDescription=Instalador do {#AppNome}
VersionInfoProductName={#AppNome}
VersionInfoProductVersion={#AppVersao}

[Languages]
Name: "ptbr"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "..\src\Win32\Release\uProjectEmissor3D.exe"; DestDir: "{app}"; DestName: "{#AppExe}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\{#AppNome}"; Filename: "{app}\{#AppExe}"
Name: "{autodesktop}\{#AppNome}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Run]
; Instalação normal: caixa "Executar o Emissor3D" no final
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppNome}}"; Flags: nowait postinstall skipifsilent
; Atualização silenciosa: reabre o app sozinho
Filename: "{app}\{#AppExe}"; Flags: nowait; Check: EhAtualizacao

[Code]
const
  MUTEX_APP = 'Emissor3D.Instancia';

function EhAtualizacao: Boolean;
begin
  Result := ExpandConstant('{param:ATUALIZAR|0}') = '1';
end;

function InitializeSetup: Boolean;
var
  I: Integer;
begin
  Result := True;
  // Na atualização o app fecha logo após abrir o setup: espera até 15 s
  if EhAtualizacao then
  begin
    I := 0;
    while CheckForMutexes(MUTEX_APP) and (I < 60) do
    begin
      Sleep(250);
      I := I + 1;
    end;
  end;
  while CheckForMutexes(MUTEX_APP) do
  begin
    if WizardSilent then
    begin
      Result := False;
      Exit;
    end;
    if MsgBox('O Emissor3D está aberto. Feche o programa e clique em OK para continuar a instalação.',
      mbInformation, MB_OKCANCEL) <> IDOK then
    begin
      Result := False;
      Exit;
    end;
  end;
end;
