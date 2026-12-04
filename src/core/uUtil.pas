unit uUtil;

{ Funções utilitárias: conversão numérica tolerante (vírgula/ponto),
  formatação de moeda/data, documentos e mensagens ao usuário. }

interface

uses
  System.SysUtils, System.Variants, System.DateUtils, System.UITypes, System.IOUtils,
  Winapi.Windows, Winapi.ShellAPI, Vcl.Forms, Vcl.Dialogs;

function ParseNum(const S: string; ADefault: Double = 0): Double;
function FmtNum(V: Double; Casas: Integer = 2): string;
function FmtNumLivre(V: Double): string;
function FmtMoeda(V: Double): string;
function FmtPct(V: Double): string;
function FmtHoras(H: Double): string;
function FmtPeso(G: Double): string;

function VNum(const V: Variant): Double;
function VStr(const V: Variant): string;
function VInt(const V: Variant): Integer;
function VData(const V: Variant): TDateTime;

function DataSQL(D: TDateTime): string;
function FmtData(D: TDateTime): string;

function NumeroDoc(const Tipo: string; N: Integer): string;
function SomenteDigitos(const S: string): string;
function FormatarDocumento(const S: string): string;
function FormatarTelefone(const S: string): string;

procedure MsgInfo(const S: string);
procedure MsgAviso(const S: string);
procedure MsgErro(const S: string);
function Confirmar(const S: string): Boolean;
procedure AbrirArquivo(const Caminho: string);

function PastaDados: string;
function PastaDocumentos: string;
function ArrV(const A: array of Variant): TArray<Variant>;
function IfThenStr(Cond: Boolean; const A, B: string): string;

implementation

function IfThenStr(Cond: Boolean; const A, B: string): string;
begin
  if Cond then
    Result := A
  else
    Result := B;
end;

function ArrV(const A: array of Variant): TArray<Variant>;
var
  I: Integer;
begin
  SetLength(Result, Length(A));
  for I := 0 to High(A) do
    Result[I] := A[I];
end;

function NormalizarTextoNumero(const S: string): string;
var
  T: string;
  PV, PP: Integer;
begin
  T := Trim(S);
  T := StringReplace(T, 'R$', '', [rfReplaceAll, rfIgnoreCase]);
  T := StringReplace(T, '%', '', [rfReplaceAll]);
  T := StringReplace(T, ' ', '', [rfReplaceAll]);
  T := StringReplace(T, #160, '', [rfReplaceAll]);
  PV := LastDelimiter(',', T);
  PP := LastDelimiter('.', T);
  if (PV > 0) and (PP > 0) then
  begin
    // O separador mais à direita é o decimal
    if PV > PP then
    begin
      T := StringReplace(T, '.', '', [rfReplaceAll]);
      T := StringReplace(T, ',', '.', [rfReplaceAll]);
    end
    else
      T := StringReplace(T, ',', '', [rfReplaceAll]);
  end
  else if PV > 0 then
    T := StringReplace(T, ',', '.', [rfReplaceAll]);
  Result := T;
end;

function ParseNum(const S: string; ADefault: Double): Double;
var
  T: string;
begin
  T := NormalizarTextoNumero(S);
  if T = '' then
    Exit(ADefault);
  if not TryStrToFloat(T, Result, TFormatSettings.Invariant) then
    Result := ADefault;
end;

function FmtNum(V: Double; Casas: Integer): string;
begin
  if Casas <= 0 then
    Result := FormatFloat('#,##0', V)
  else
    Result := FormatFloat('#,##0.' + StringOfChar('0', Casas), V);
end;

function FmtNumLivre(V: Double): string;
begin
  // Mostra até 4 casas, sem zeros desnecessários (ex.: 12,5)
  Result := FormatFloat('0.####', V);
end;

function FmtMoeda(V: Double): string;
begin
  Result := 'R$ ' + FormatFloat('#,##0.00', V);
end;

function FmtPct(V: Double): string;
begin
  Result := FormatFloat('0.#', V) + '%';
end;

function FmtHoras(H: Double): string;
var
  TotalMin, HH, MM: Integer;
begin
  TotalMin := Round(H * 60);
  HH := TotalMin div 60;
  MM := TotalMin mod 60;
  if HH = 0 then
    Result := Format('%d min', [MM])
  else if MM = 0 then
    Result := Format('%dh', [HH])
  else
    Result := Format('%dh %.2dmin', [HH, MM]);
end;

function FmtPeso(G: Double): string;
begin
  if G >= 1000 then
    Result := FormatFloat('#,##0.00', G / 1000) + ' kg'
  else
    Result := FormatFloat('0.#', G) + ' g';
end;

function VNum(const V: Variant): Double;
begin
  if VarIsNull(V) or VarIsEmpty(V) then
    Exit(0);
  if VarIsStr(V) then
  begin
    if not TryStrToFloat(VarToStr(V), Result, TFormatSettings.Invariant) then
      Result := ParseNum(VarToStr(V));
  end
  else
    Result := V;
end;

function VStr(const V: Variant): string;
begin
  if VarIsNull(V) or VarIsEmpty(V) then
    Result := ''
  else
    Result := VarToStr(V);
end;

function VInt(const V: Variant): Integer;
begin
  Result := Round(VNum(V));
end;

function VData(const V: Variant): TDateTime;
var
  S: string;
  A, M, D: Integer;
begin
  Result := 0;
  if VarIsNull(V) or VarIsEmpty(V) then
    Exit;
  if VarType(V) = varDate then
    Exit(DateOf(VarToDateTime(V)));
  S := Trim(VarToStr(V));
  if (Length(S) >= 10) and (S[5] = '-') then
  begin
    A := StrToIntDef(Copy(S, 1, 4), 0);
    M := StrToIntDef(Copy(S, 6, 2), 0);
    D := StrToIntDef(Copy(S, 9, 2), 0);
    if not TryEncodeDate(A, M, D, Result) then
      Result := 0;
  end
  else if not TryStrToDate(S, Result) then
    Result := 0;
end;

function DataSQL(D: TDateTime): string;
begin
  if D <= 0 then
    Result := ''
  else
    Result := FormatDateTime('yyyy"-"mm"-"dd', D);
end;

function FmtData(D: TDateTime): string;
begin
  if D <= 0 then
    Result := '—'
  else
    Result := FormatDateTime('dd"/"mm"/"yyyy', D);
end;

function NumeroDoc(const Tipo: string; N: Integer): string;
begin
  if Tipo = 'P' then
    Result := 'PED-' + FormatFloat('0000', N)
  else
    Result := 'ORC-' + FormatFloat('0000', N);
end;

function SomenteDigitos(const S: string): string;
var
  C: Char;
begin
  Result := '';
  for C in S do
    if CharInSet(C, ['0'..'9']) then
      Result := Result + C;
end;

function FormatarDocumento(const S: string): string;
var
  D: string;
begin
  D := SomenteDigitos(S);
  if Length(D) = 11 then
    Result := Copy(D, 1, 3) + '.' + Copy(D, 4, 3) + '.' + Copy(D, 7, 3) + '-' + Copy(D, 10, 2)
  else if Length(D) = 14 then
    Result := Copy(D, 1, 2) + '.' + Copy(D, 3, 3) + '.' + Copy(D, 6, 3) + '/' +
      Copy(D, 9, 4) + '-' + Copy(D, 13, 2)
  else
    Result := Trim(S);
end;

function FormatarTelefone(const S: string): string;
var
  D: string;
begin
  D := SomenteDigitos(S);
  if Length(D) = 11 then
    Result := '(' + Copy(D, 1, 2) + ') ' + Copy(D, 3, 5) + '-' + Copy(D, 8, 4)
  else if Length(D) = 10 then
    Result := '(' + Copy(D, 1, 2) + ') ' + Copy(D, 3, 4) + '-' + Copy(D, 7, 4)
  else
    Result := Trim(S);
end;

procedure MsgInfo(const S: string);
begin
  Application.MessageBox(PChar(S), PChar(Application.Title), MB_OK or MB_ICONINFORMATION);
end;

procedure MsgAviso(const S: string);
begin
  Application.MessageBox(PChar(S), PChar(Application.Title), MB_OK or MB_ICONWARNING);
end;

procedure MsgErro(const S: string);
begin
  Application.MessageBox(PChar(S), PChar(Application.Title), MB_OK or MB_ICONERROR);
end;

function Confirmar(const S: string): Boolean;
begin
  // MessageBox nativo usa os botões no idioma do Windows (Sim/Não)
  Result := Application.MessageBox(PChar(S), PChar(Application.Title),
    MB_YESNO or MB_ICONQUESTION or MB_DEFBUTTON2) = IDYES;
end;

procedure AbrirArquivo(const Caminho: string);
begin
  ShellExecute(0, 'open', PChar(Caminho), nil, nil, SW_SHOWNORMAL);
end;

function PastaDados: string;
begin
  Result := IncludeTrailingPathDelimiter(GetEnvironmentVariable('LOCALAPPDATA')) + 'DBEmissor3D';
  ForceDirectories(Result);
end;

function PastaDocumentos: string;
var
  Base: string;
begin
  // Pasta "Documentos" real do usuário (respeita redirecionamento do OneDrive)
  Base := TPath.GetDocumentsPath;
  if Base = '' then
    Base := GetEnvironmentVariable('USERPROFILE');
  Result := IncludeTrailingPathDelimiter(Base) + 'Emissor3D';
  ForceDirectories(Result);
end;

end.
