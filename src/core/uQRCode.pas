unit uQRCode;

{ Gerador de QR Code (ISO/IEC 18004) sem dependências externas.
  Modo byte (UTF-8), nível de correção M, versões 1 a 40 e escolha
  automática da máscara pela pontuação de penalidade da norma.
  Usado para o QR Code do Pix no app e no documento do cliente. }

interface

type
  // Matriz[Y][X]: True = módulo escuro
  TQRMatriz = array of array of Boolean;

function GerarQRCode(const Texto: string): TQRMatriz;
function QRCodeSVG(const M: TQRMatriz; Borda: Integer = 4): string;

implementation

uses
  System.SysUtils, System.Math;

const
  // Nível M: codewords de correção por bloco e número de blocos (índice = versão)
  ECC_POR_BLOCO: array[1..40] of Integer = (
    10, 16, 26, 18, 24, 16, 18, 22, 22, 26, 30, 22, 22, 24, 24, 28, 28, 26, 26, 26,
    26, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28);
  NUM_BLOCOS: array[1..40] of Integer = (
    1, 1, 1, 2, 2, 4, 4, 4, 5, 5, 5, 8, 9, 9, 10, 10, 11, 13, 14, 16,
    17, 17, 18, 20, 21, 23, 25, 26, 28, 29, 31, 33, 35, 37, 38, 40, 43, 45, 47, 49);
  BITS_NIVEL_M = 0; // L=1, M=0, Q=3, H=2

type
  TGerador = class
  private
    FVersao, FTam: Integer;
    FMod, FFunc: TQRMatriz;
    procedure DefinirFuncao(X, Y: Integer; Escuro: Boolean);
    procedure DesenharPadroesFuncao;
    procedure DesenharLocalizador(CX, CY: Integer);
    procedure DesenharAlinhamento(CX, CY: Integer);
    procedure DesenharFormato(Mascara: Integer);
    procedure DesenharVersao;
    procedure DesenharDados(const Dados: TBytes);
    procedure AplicarMascara(Mascara: Integer);
    function Penalidade: Integer;
  public
    function Gerar(const Dados: TBytes): TQRMatriz;
  end;

function Bit(V, I: Integer): Boolean; inline;
begin
  Result := ((V shr I) and 1) <> 0;
end;

function ModulosBrutos(Ver: Integer): Integer;
var
  NAlin: Integer;
begin
  Result := (16 * Ver + 128) * Ver + 64;
  if Ver >= 2 then
  begin
    NAlin := Ver div 7 + 2;
    Dec(Result, (25 * NAlin - 10) * NAlin - 55);
    if Ver >= 7 then
      Dec(Result, 36);
  end;
end;

function CodewordsDados(Ver: Integer): Integer;
begin
  Result := ModulosBrutos(Ver) div 8 - ECC_POR_BLOCO[Ver] * NUM_BLOCOS[Ver];
end;

function PosicoesAlinhamento(Ver: Integer): TArray<Integer>;
var
  NAlin, Passo, I, P: Integer;
begin
  if Ver = 1 then
    Exit(nil);
  NAlin := Ver div 7 + 2;
  Passo := (Ver * 8 + NAlin * 3 + 5) div (NAlin * 4 - 4) * 2;
  SetLength(Result, NAlin);
  Result[0] := 6;
  P := Ver * 4 + 17 - 7;
  for I := NAlin - 1 downto 1 do
  begin
    Result[I] := P;
    Dec(P, Passo);
  end;
end;

{ Reed-Solomon sobre GF(2^8) com polinômio 0x11D }

function MultGF(X, Y: Integer): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 7 downto 0 do
  begin
    Result := (Result shl 1) xor ((Result shr 7) * $11D);
    Result := Result xor (((Y shr I) and 1) * X);
  end;
end;

function DivisorRS(Grau: Integer): TBytes;
var
  I, J, Raiz: Integer;
begin
  SetLength(Result, Grau);
  FillChar(Result[0], Grau, 0);
  Result[Grau - 1] := 1;
  Raiz := 1;
  for I := 0 to Grau - 1 do
  begin
    for J := 0 to Grau - 1 do
    begin
      Result[J] := MultGF(Result[J], Raiz);
      if J + 1 < Grau then
        Result[J] := Result[J] xor Result[J + 1];
    end;
    Raiz := MultGF(Raiz, 2);
  end;
end;

function RestoRS(const Dados, Divisor: TBytes): TBytes;
var
  B, I, Fator: Integer;
begin
  SetLength(Result, Length(Divisor));
  FillChar(Result[0], Length(Result), 0);
  for B := 0 to High(Dados) do
  begin
    Fator := Dados[B] xor Result[0];
    Move(Result[1], Result[0], Length(Result) - 1);
    Result[High(Result)] := 0;
    for I := 0 to High(Result) do
      Result[I] := Result[I] xor MultGF(Divisor[I], Fator);
  end;
end;

function AdicionarECCIntercalar(const Dados: TBytes; Ver: Integer): TBytes;
var
  NBlocos, EccLen, Brutos, NCurtos, LenCurto, I, J, K, DatLen: Integer;
  Div_: TBytes;
  Blocos: array of TBytes;
  Dat, Ecc: TBytes;
begin
  NBlocos := NUM_BLOCOS[Ver];
  EccLen := ECC_POR_BLOCO[Ver];
  Brutos := ModulosBrutos(Ver) div 8;
  NCurtos := NBlocos - Brutos mod NBlocos;
  LenCurto := Brutos div NBlocos;
  Div_ := DivisorRS(EccLen);
  SetLength(Blocos, NBlocos);
  K := 0;
  for I := 0 to NBlocos - 1 do
  begin
    DatLen := LenCurto - EccLen + IfThen(I < NCurtos, 0, 1);
    Dat := Copy(Dados, K, DatLen);
    Inc(K, DatLen);
    Ecc := RestoRS(Dat, Div_);
    SetLength(Blocos[I], LenCurto + 1);
    FillChar(Blocos[I][0], LenCurto + 1, 0);
    Move(Dat[0], Blocos[I][0], DatLen);
    Move(Ecc[0], Blocos[I][LenCurto + 1 - EccLen], EccLen);
  end;
  SetLength(Result, Brutos);
  K := 0;
  for I := 0 to LenCurto do
    for J := 0 to NBlocos - 1 do
      // Blocos curtos não têm o byte de dados extra (posição de preenchimento)
      if (I <> LenCurto - EccLen) or (J >= NCurtos) then
      begin
        Result[K] := Blocos[J][I];
        Inc(K);
      end;
end;

{ TGerador }

procedure TGerador.DefinirFuncao(X, Y: Integer; Escuro: Boolean);
begin
  FMod[Y][X] := Escuro;
  FFunc[Y][X] := True;
end;

procedure TGerador.DesenharLocalizador(CX, CY: Integer);
var
  DX, DY, Dist, XX, YY: Integer;
begin
  for DY := -4 to 4 do
    for DX := -4 to 4 do
    begin
      Dist := Max(Abs(DX), Abs(DY));
      XX := CX + DX;
      YY := CY + DY;
      if (XX >= 0) and (XX < FTam) and (YY >= 0) and (YY < FTam) then
        DefinirFuncao(XX, YY, (Dist <> 2) and (Dist <> 4));
    end;
end;

procedure TGerador.DesenharAlinhamento(CX, CY: Integer);
var
  DX, DY: Integer;
begin
  for DY := -2 to 2 do
    for DX := -2 to 2 do
      DefinirFuncao(CX + DX, CY + DY, Max(Abs(DX), Abs(DY)) <> 1);
end;

procedure TGerador.DesenharFormato(Mascara: Integer);
var
  Dados, Resto, Bits, I: Integer;
begin
  Dados := (BITS_NIVEL_M shl 3) or Mascara;
  Resto := Dados;
  for I := 0 to 9 do
    Resto := (Resto shl 1) xor ((Resto shr 9) * $537);
  Bits := ((Dados shl 10) or Resto) xor $5412;

  // Primeira cópia (ao redor do localizador superior esquerdo)
  for I := 0 to 5 do
    DefinirFuncao(8, I, Bit(Bits, I));
  DefinirFuncao(8, 7, Bit(Bits, 6));
  DefinirFuncao(8, 8, Bit(Bits, 7));
  DefinirFuncao(7, 8, Bit(Bits, 8));
  for I := 9 to 14 do
    DefinirFuncao(14 - I, 8, Bit(Bits, I));

  // Segunda cópia
  for I := 0 to 7 do
    DefinirFuncao(FTam - 1 - I, 8, Bit(Bits, I));
  for I := 8 to 14 do
    DefinirFuncao(8, FTam - 15 + I, Bit(Bits, I));
  DefinirFuncao(8, FTam - 8, True); // módulo escuro fixo
end;

procedure TGerador.DesenharVersao;
var
  Resto, Bits, I, A, B: Integer;
begin
  if FVersao < 7 then
    Exit;
  Resto := FVersao;
  for I := 0 to 11 do
    Resto := (Resto shl 1) xor ((Resto shr 11) * $1F25);
  Bits := (FVersao shl 12) or Resto;
  for I := 0 to 17 do
  begin
    A := FTam - 11 + I mod 3;
    B := I div 3;
    DefinirFuncao(A, B, Bit(Bits, I));
    DefinirFuncao(B, A, Bit(Bits, I));
  end;
end;

procedure TGerador.DesenharPadroesFuncao;
var
  I, J, N: Integer;
  Pos: TArray<Integer>;
begin
  for I := 0 to FTam - 1 do
  begin
    DefinirFuncao(6, I, I mod 2 = 0);
    DefinirFuncao(I, 6, I mod 2 = 0);
  end;
  DesenharLocalizador(3, 3);
  DesenharLocalizador(FTam - 4, 3);
  DesenharLocalizador(3, FTam - 4);

  Pos := PosicoesAlinhamento(FVersao);
  N := Length(Pos);
  for I := 0 to N - 1 do
    for J := 0 to N - 1 do
      if not (((I = 0) and (J = 0)) or ((I = 0) and (J = N - 1)) or ((I = N - 1) and (J = 0))) then
        DesenharAlinhamento(Pos[I], Pos[J]);

  DesenharFormato(0); // reserva as áreas; redesenhado depois com a máscara
  DesenharVersao;
end;

procedure TGerador.DesenharDados(const Dados: TBytes);
var
  I, Direita, Vert, J, X, Y: Integer;
  Subindo: Boolean;
begin
  I := 0;
  Direita := FTam - 1;
  while Direita >= 1 do
  begin
    if Direita = 6 then
      Direita := 5;
    for Vert := 0 to FTam - 1 do
      for J := 0 to 1 do
      begin
        X := Direita - J;
        Subindo := ((Direita + 1) and 2) = 0;
        if Subindo then
          Y := FTam - 1 - Vert
        else
          Y := Vert;
        if (not FFunc[Y][X]) and (I < Length(Dados) * 8) then
        begin
          FMod[Y][X] := Bit(Dados[I shr 3], 7 - (I and 7));
          Inc(I);
        end;
      end;
    Dec(Direita, 2);
  end;
end;

procedure TGerador.AplicarMascara(Mascara: Integer);
var
  X, Y: Integer;
  Inv: Boolean;
begin
  for Y := 0 to FTam - 1 do
    for X := 0 to FTam - 1 do
    begin
      case Mascara of
        0: Inv := (X + Y) mod 2 = 0;
        1: Inv := Y mod 2 = 0;
        2: Inv := X mod 3 = 0;
        3: Inv := (X + Y) mod 3 = 0;
        4: Inv := (X div 3 + Y div 2) mod 2 = 0;
        5: Inv := (X * Y mod 2 + X * Y mod 3) = 0;
        6: Inv := (X * Y mod 2 + X * Y mod 3) mod 2 = 0;
      else
        Inv := ((X + Y) mod 2 + X * Y mod 3) mod 2 = 0;
      end;
      if Inv and not FFunc[Y][X] then
        FMod[Y][X] := not FMod[Y][X];
    end;
end;

function TGerador.Penalidade: Integer;
const
  PADRAO: array[0..10] of Boolean =
    (True, False, True, True, True, False, True, False, False, False, False);

  function Modulo(Linha: Boolean; A, B: Integer): Boolean;
  begin
    if Linha then
      Result := FMod[A][B]
    else
      Result := FMod[B][A];
  end;

var
  A, B, Corrida, K, Escuros, Total: Integer;
  Linha, Cor, Ok1, Ok2: Boolean;
begin
  Result := 0;
  // N1: corridas de 5+ módulos iguais; N3: padrões semelhantes ao localizador
  for Linha in [True, False] do
    for A := 0 to FTam - 1 do
    begin
      Corrida := 0;
      Cor := False;
      for B := 0 to FTam - 1 do
      begin
        if (B > 0) and (Modulo(Linha, A, B) = Cor) then
          Inc(Corrida)
        else
        begin
          if Corrida >= 5 then
            Inc(Result, 3 + Corrida - 5);
          Cor := Modulo(Linha, A, B);
          Corrida := 1;
        end;
      end;
      if Corrida >= 5 then
        Inc(Result, 3 + Corrida - 5);

      for B := 0 to FTam - 11 do
      begin
        Ok1 := True;
        Ok2 := True;
        for K := 0 to 10 do
        begin
          if Modulo(Linha, A, B + K) <> PADRAO[K] then
            Ok1 := False;
          if Modulo(Linha, A, B + K) <> PADRAO[10 - K] then
            Ok2 := False;
        end;
        if Ok1 then
          Inc(Result, 40);
        if Ok2 then
          Inc(Result, 40);
      end;
    end;

  // N2: blocos 2x2 da mesma cor
  for A := 0 to FTam - 2 do
    for B := 0 to FTam - 2 do
      if (FMod[A][B] = FMod[A][B + 1]) and (FMod[A][B] = FMod[A + 1][B]) and
        (FMod[A][B] = FMod[A + 1][B + 1]) then
        Inc(Result, 3);

  // N4: equilíbrio entre claros e escuros
  Escuros := 0;
  for A := 0 to FTam - 1 do
    for B := 0 to FTam - 1 do
      if FMod[A][B] then
        Inc(Escuros);
  Total := FTam * FTam;
  K := (Abs(Escuros * 20 - Total * 10) + Total - 1) div Total - 1;
  Inc(Result, Max(K, 0) * 10);
end;

function TGerador.Gerar(const Dados: TBytes): TQRMatriz;
var
  CapBits, BitsNecessarios, BitsContagem, I, M, Melhor, P, MenorP: Integer;
  Bits: TArray<Boolean>;
  Codewords, Final: TBytes;

  procedure AddBits(V, N: Integer);
  var
    J: Integer;
  begin
    for J := N - 1 downto 0 do
      Bits := Bits + [Bit(V, J)];
  end;

begin
  // Menor versão que comporta os dados
  FVersao := 0;
  for I := 1 to 40 do
  begin
    if I <= 9 then BitsContagem := 8 else BitsContagem := 16;
    BitsNecessarios := 4 + BitsContagem + Length(Dados) * 8;
    if BitsNecessarios <= CodewordsDados(I) * 8 then
    begin
      FVersao := I;
      Break;
    end;
  end;
  if FVersao = 0 then
    raise Exception.Create('Texto longo demais para gerar o QR Code.');
  if FVersao <= 9 then BitsContagem := 8 else BitsContagem := 16;

  // Segmento em modo byte + terminador + preenchimento
  CapBits := CodewordsDados(FVersao) * 8;
  Bits := nil;
  AddBits(4, 4);
  AddBits(Length(Dados), BitsContagem);
  for I := 0 to High(Dados) do
    AddBits(Dados[I], 8);
  AddBits(0, Min(4, CapBits - Length(Bits)));
  AddBits(0, (8 - Length(Bits) mod 8) mod 8);
  I := 0;
  while Length(Bits) < CapBits do
  begin
    if I mod 2 = 0 then AddBits($EC, 8) else AddBits($11, 8);
    Inc(I);
  end;
  SetLength(Codewords, CapBits div 8);
  FillChar(Codewords[0], Length(Codewords), 0);
  for I := 0 to High(Bits) do
    if Bits[I] then
      Codewords[I shr 3] := Codewords[I shr 3] or (1 shl (7 - (I and 7)));

  // Matriz
  FTam := FVersao * 4 + 17;
  SetLength(FMod, FTam, FTam);
  SetLength(FFunc, FTam, FTam);
  DesenharPadroesFuncao;
  Final := AdicionarECCIntercalar(Codewords, FVersao);
  DesenharDados(Final);

  Melhor := 0;
  MenorP := MaxInt;
  for M := 0 to 7 do
  begin
    AplicarMascara(M);
    DesenharFormato(M);
    P := Penalidade;
    if P < MenorP then
    begin
      MenorP := P;
      Melhor := M;
    end;
    AplicarMascara(M); // desfaz (XOR)
  end;
  AplicarMascara(Melhor);
  DesenharFormato(Melhor);
  Result := FMod;
end;

function GerarQRCode(const Texto: string): TQRMatriz;
var
  G: TGerador;
begin
  G := TGerador.Create;
  try
    Result := G.Gerar(TEncoding.UTF8.GetBytes(Texto));
  finally
    G.Free;
  end;
end;

function QRCodeSVG(const M: TQRMatriz; Borda: Integer): string;
var
  SB: TStringBuilder;
  N, X, Y: Integer;
begin
  N := Length(M);
  SB := TStringBuilder.Create;
  try
    SB.Append(Format('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" ' +
      'shape-rendering="crispEdges"><rect width="100%%" height="100%%" fill="#fff"/><path d="',
      [N + Borda * 2, N + Borda * 2]));
    for Y := 0 to N - 1 do
      for X := 0 to N - 1 do
        if M[Y][X] then
          SB.Append(Format('M%d,%dh1v1h-1z', [X + Borda, Y + Borda]));
    SB.Append('" fill="#000"/></svg>');
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

end.
