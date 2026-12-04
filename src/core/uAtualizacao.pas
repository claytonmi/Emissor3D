unit uAtualizacao;

{ Atualização automática.
  O site (GitHub Pages) publica versao.json com a última versão, o link do
  instalador e o SHA-256. O app consulta em segundo plano, baixa o instalador
  para a pasta temporária, confere o hash e roda o setup em modo silencioso,
  que instala por cima e reabre o programa. }

interface

uses
  System.SysUtils, System.Classes;

const
  URL_VERSAO_PADRAO = 'https://claytonmi.github.io/Emissor3D/versao.json';
  URL_SITE = 'https://claytonmi.github.io/Emissor3D/';
  // Mutex criado pelo app; o instalador espera ele sumir antes de copiar os arquivos
  MUTEX_INSTANCIA = 'Emissor3D.Instancia';

type
  TInfoVersao = record
    Versao: string;
    Url: string;
    Sha256: string;
    Data: string;
    Tamanho: Int64;
    Novidades: TArray<string>;
  end;

  TResultadoVerificacao = (rvAtualizado, rvDisponivel, rvFalha);

  TAoVerificar = reference to procedure(Resultado: TResultadoVerificacao;
    const Info: TInfoVersao; const Erro: string);
  TAoProgresso = reference to procedure(Baixado, Total: Int64);
  TAoBaixar = reference to procedure(Ok: Boolean; const Arquivo, Erro: string);

{ Versão do executável em execução (ex.: '2.2' ou '2.2.1') }
function VersaoAtual: string;
{ < 0 se A < B, 0 se iguais, > 0 se A > B. Compara número a número: 2.10 > 2.9 }
function CompararVersoes(const A, B: string): Integer;
function UrlVersao: string;
function LerInfoVersao(const Json: string): TInfoVersao;

{ Consulta o versao.json em segundo plano; AoTerminar roda na thread principal }
procedure VerificarAtualizacao(const AoTerminar: TAoVerificar);
{ Baixa o instalador em segundo plano; callbacks na thread principal }
procedure BaixarAtualizacao(const Info: TInfoVersao; const AoProgresso: TAoProgresso;
  const AoTerminar: TAoBaixar);
{ Roda o instalador em modo silencioso (o chamador deve fechar o app em seguida) }
function ExecutarInstalador(const Arquivo: string): Boolean;

implementation

uses
  Winapi.Windows, Winapi.ShellAPI, System.JSON, System.Hash, System.IOUtils, System.Generics.Collections,
  System.Net.HttpClient, System.Net.URLClient, uBanco;

function VersaoAtual: string;
var
  Tam, Lixo: DWORD;
  Buf: TBytes;
  Info: PVSFixedFileInfo;
  InfoTam: UINT;
  Major, Minor, Release: Integer;
begin
  Result := VERSAO_SISTEMA;
  Tam := GetFileVersionInfoSize(PChar(ParamStr(0)), Lixo);
  if Tam = 0 then
    Exit;
  SetLength(Buf, Tam);
  if not GetFileVersionInfo(PChar(ParamStr(0)), 0, Tam, @Buf[0]) then
    Exit;
  if not VerQueryValue(@Buf[0], '\', Pointer(Info), InfoTam) or (InfoTam = 0) then
    Exit;
  Major := HiWord(Info.dwFileVersionMS);
  Minor := LoWord(Info.dwFileVersionMS);
  Release := HiWord(Info.dwFileVersionLS);
  if (Major = 0) and (Minor = 0) then
    Exit;
  Result := Format('%d.%d', [Major, Minor]);
  if Release > 0 then
    Result := Result + '.' + IntToStr(Release);
end;

function CompararVersoes(const A, B: string): Integer;
var
  PA, PB: TArray<string>;
  I, NA, NB: Integer;
begin
  PA := A.Trim.Split(['.']);
  PB := B.Trim.Split(['.']);
  for I := 0 to 3 do
  begin
    NA := 0;
    NB := 0;
    if I < Length(PA) then
      NA := StrToIntDef(PA[I], 0);
    if I < Length(PB) then
      NB := StrToIntDef(PB[I], 0);
    if NA <> NB then
      Exit(NA - NB);
  end;
  Result := 0;
end;

function UrlVersao: string;
begin
  // Permite apontar para um servidor de testes sem recompilar
  Result := GetEnvironmentVariable('EMISSOR3D_URL_ATUALIZACAO');
  if Result = '' then
    Result := URL_VERSAO_PADRAO;
end;

function LerInfoVersao(const Json: string): TInfoVersao;
var
  V: TJSONValue;
  O: TJSONObject;
  Arr: TJSONArray;
  I: Integer;
begin
  Result := Default(TInfoVersao);
  V := TJSONObject.ParseJSONValue(Json);
  if not (V is TJSONObject) then
  begin
    V.Free;
    raise Exception.Create('Resposta de versão inválida.');
  end;
  try
    O := TJSONObject(V);
    Result.Versao := O.GetValue<string>('versao', '');
    Result.Url := O.GetValue<string>('url', '');
    Result.Sha256 := O.GetValue<string>('sha256', '');
    Result.Data := O.GetValue<string>('data', '');
    Result.Tamanho := O.GetValue<Int64>('tamanho', 0);
    Arr := O.GetValue<TJSONArray>('novidades', nil);
    if Arr <> nil then
    begin
      SetLength(Result.Novidades, Arr.Count);
      for I := 0 to Arr.Count - 1 do
        Result.Novidades[I] := Arr.Items[I].Value;
    end;
  finally
    V.Free;
  end;
  if (Result.Versao = '') or not Result.Url.StartsWith('https://', True) or (Length(Result.Sha256) <> 64) then
    raise Exception.Create('Arquivo de versão incompleto.');
end;

function NovoCliente: THTTPClient;
begin
  Result := THTTPClient.Create;
  Result.UserAgent := 'Emissor3D/' + VersaoAtual + ' (Windows)';
  Result.ConnectionTimeout := 10000;
  Result.ResponseTimeout := 20000;
  Result.HandleRedirects := True;
end;

procedure VerificarAtualizacao(const AoTerminar: TAoVerificar);
begin
  TThread.CreateAnonymousThread(
    procedure
    var
      C: THTTPClient;
      R: IHTTPResponse;
      Info: TInfoVersao;
      Res: TResultadoVerificacao;
      Erro, Url: string;
    begin
      Info := Default(TInfoVersao);
      Res := rvFalha;
      Erro := '';
      try
        C := NovoCliente;
        try
          // Parâmetro evita receber uma cópia antiga do cache do site
          Url := UrlVersao;
          if Pos('?', Url) > 0 then
            Url := Url + '&t=' + IntToStr(GetTickCount64)
          else
            Url := Url + '?t=' + IntToStr(GetTickCount64);
          R := C.Get(Url);
          if R.StatusCode <> 200 then
            raise Exception.CreateFmt('O servidor respondeu %d.', [R.StatusCode]);
          Info := LerInfoVersao(R.ContentAsString(TEncoding.UTF8));
          if CompararVersoes(Info.Versao, VersaoAtual) > 0 then
            Res := rvDisponivel
          else
            Res := rvAtualizado;
        finally
          C.Free;
        end;
      except
        on E: Exception do
        begin
          Res := rvFalha;
          Erro := E.Message;
        end;
      end;
      TThread.Queue(nil,
        procedure
        begin
          AoTerminar(Res, Info, Erro);
        end);
    end).Start;
end;

type
  { Recebe o progresso do THTTPClient e repassa à thread principal sem inundá-la }
  TRelatorioProgresso = class
  private
    FAoProgresso: TAoProgresso;
    FUltimo: UInt64;
  public
    constructor Create(const AAoProgresso: TAoProgresso);
    procedure Receber(const Sender: TObject; AContentLength, AReadCount: Int64; var AAbort: Boolean);
  end;

constructor TRelatorioProgresso.Create(const AAoProgresso: TAoProgresso);
begin
  inherited Create;
  FAoProgresso := AAoProgresso;
end;

procedure TRelatorioProgresso.Receber(const Sender: TObject; AContentLength, AReadCount: Int64;
  var AAbort: Boolean);
var
  Agora: UInt64;
  P: TAoProgresso;
begin
  Agora := GetTickCount64;
  if (Agora - FUltimo < 100) and (AReadCount < AContentLength) then
    Exit;
  FUltimo := Agora;
  P := FAoProgresso;
  TThread.Queue(nil,
    procedure
    begin
      P(AReadCount, AContentLength);
    end);
end;

procedure BaixarAtualizacao(const Info: TInfoVersao; const AoProgresso: TAoProgresso;
  const AoTerminar: TAoBaixar);
begin
  TThread.CreateAnonymousThread(
    procedure
    var
      C: THTTPClient;
      R: IHTTPResponse;
      Arq: TFileStream;
      Rel: TRelatorioProgresso;
      Destino, Erro, Hash: string;
      Ok: Boolean;
    begin
      Ok := False;
      Erro := '';
      Destino := TPath.Combine(TPath.GetTempPath, 'Emissor3D-Setup-' + Info.Versao + '.exe');
      try
        if TFile.Exists(Destino) then
          TFile.Delete(Destino);
        C := NovoCliente;
        Rel := TRelatorioProgresso.Create(AoProgresso);
        try
          C.ResponseTimeout := 60000;
          C.OnReceiveData := Rel.Receber;
          Arq := TFileStream.Create(Destino, fmCreate);
          try
            R := C.Get(Info.Url, Arq);
          finally
            Arq.Free;
          end;
          if R.StatusCode <> 200 then
            raise Exception.CreateFmt('O servidor respondeu %d.', [R.StatusCode]);
        finally
          Rel.Free;
          C.Free;
        end;
        // Só instala se o arquivo for exatamente o publicado
        Hash := THashSHA2.GetHashStringFromFile(Destino, THashSHA2.TSHA2Version.SHA256);
        if not SameText(Hash, Info.Sha256) then
          raise Exception.Create('O arquivo baixado não confere com a versão publicada ' +
            '(pode ter sido corrompido no download). Tente novamente.');
        Ok := True;
      except
        on E: Exception do
        begin
          Erro := E.Message;
          if TFile.Exists(Destino) then
            try
              TFile.Delete(Destino);
            except
            end;
        end;
      end;
      TThread.Queue(nil,
        procedure
        begin
          AoTerminar(Ok, Destino, Erro);
        end);
    end).Start;
end;

function ExecutarInstalador(const Arquivo: string): Boolean;
begin
  // /ATUALIZAR=1: o instalador espera o app fechar e o reabre no final
  Result := ShellExecute(0, 'open', PChar(Arquivo),
    '/SILENT /SUPPRESSMSGBOXES /NORESTART /SP- /ATUALIZAR=1', nil, SW_SHOWNORMAL) > 32;
end;

end.
