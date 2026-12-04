unit uPagConfiguracoes;

{ Configurações em abas: precificação e documentos, dados da empresa,
  recebimentos (Pix, transferência, cartões, boleto) e backup. }

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.IOUtils, Vcl.Controls,
  Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.Forms, Vcl.Graphics, Vcl.Dialogs, Vcl.Imaging.pngimage,
  Vcl.Imaging.jpeg, Vcl.Imaging.GIFImg, uTema, uComponentes, uPaginaBase;

const
  ABA_PRECOS = 0;
  ABA_EMPRESA = 1;
  ABA_RECEBIMENTOS = 2;
  ABA_BACKUP = 3;

type
  TPagConfiguracoes = class(TPagina)
  private
    FAbas: array[0..3] of TBotao;
    FAreas: array[0..3] of TScrollBox;
    FAbaAtual: Integer;
    // Precificação
    EdKwh, EdMaoObra, EdMargem, EdFalha, EdImpostos, EdEmbalagem: TEditModerno;
    CkArredondar: TCheckBox;
    // Documentos
    EdValidade, EdPrazo: TEditModerno;
    CbPagamento: TComboModerno;
    MmTermos: TMemo;
    // Empresa
    EdNome, EdRazao, EdCnpj, EdTelefone, EdWhats, EdEmail, EdInsta, EdSite, EdCep, EdRua,
      EdNumero, EdBairro, EdCidade: TEditModerno;
    CbUf: TComboModerno;
    FLogo: string;
    ImgLogo: TImage;
    LbLogo: TLabel;
    LbBanco: TLabel;
    LbVersao: TLabel;
    BtAtualizacao: TBotao;
    // Recebimentos
    CkPix, CkPixQR, CkTed, CkCredito, CkDebito, CkBoleto, CkDinheiro: TCheckBox;
    CbPixTipo, CbTedTipo, CbBolProvedor: TComboModerno;
    EdPixChave, EdPixNome, EdPixCidade: TEditModerno;
    EdTedBanco, EdTedAgencia, EdTedConta, EdTedTitular, EdTedDoc: TEditModerno;
    EdCredTaxa, EdCredParcelas, EdCredSemJuros, EdCredLink, EdDebTaxa: TEditModerno;
    EdBolTaxa, EdBolVenc, EdBolMulta, EdBolJuros, EdBolLink: TEditModerno;
    MmBolInstrucoes: TMemo;
    EdSinal: TEditModerno;
    // Confirmação do Pix (manual ou Mercado Pago)
    RbPixManual, RbPixAuto: TRadioButton;
    EdMpToken, EdMpTaxa: TEditModerno;
    BtMpTestar: TBotao;
    LbMpConta: TLabel;
    FMpConta, FMpTokenTestado: string;
    function NovaArea: TScrollBox;
    procedure MontarBaixaPix(A: TScrollBox; Y: Integer);
    procedure AtualizarModoPix;
    procedure ModoPixClick(Sender: TObject);
    procedure MostrarContaMp(const Conta: string; Ok: Boolean);
    function TestarMercadoPago(Avisar: Boolean): Boolean;
    procedure BtMpTestarClick(Sender: TObject);
    procedure BtMpPainelClick(Sender: TObject);
    procedure MontarPrecos(A: TScrollBox);
    procedure MontarEmpresa(A: TScrollBox);
    procedure MontarRecebimentos(A: TScrollBox);
    procedure MontarBackup(A: TScrollBox);
    procedure MostrarAba(I: Integer);
    procedure AbaClick(Sender: TObject);
    procedure Carregar;
    procedure MostrarLogo;
    function SalvarTudo(Avisar: Boolean): Boolean;
    procedure Erro(Aba: Integer; const Msg: string; Foco: TWinControl);
    procedure BtSalvarClick(Sender: TObject);
    procedure BtTestarPixClick(Sender: TObject);
    procedure BtLogoClick(Sender: TObject);
    procedure BtRemoverLogoClick(Sender: TObject);
    procedure BtBackupClick(Sender: TObject);
    procedure BtPastaDocsClick(Sender: TObject);
    procedure BtPastaBancoClick(Sender: TObject);
    procedure BtAtualizacaoClick(Sender: TObject);
  protected
    procedure Montar; override;
  public
    procedure Atualizar; override;
    procedure AbrirAba(I: Integer);
  end;

implementation

uses
  System.Math, FireDAC.Comp.Client, uUtil, uBanco, uServicos, uPix, uRecebimento, uDlgPix,
  uAtualizacao, uPrincipal, uMercadoPago;

const
  NOMES_ABAS: array[0..3] of string = ('Precificação e documentos', 'Empresa', 'Recebimentos', 'Dados e backup');

procedure TPagConfiguracoes.Montar;
var
  P: TPanel;
  I, X: Integer;
  Icones: array[0..3] of string;
begin
  DefinirTitulo('Configurações', 'Custos padrão, documentos, empresa e formas de recebimento');
  AddAcao('Salvar alterações', ICO_SALVAR, ebPrimario, BtSalvarClick);

  // Barra de abas
  P := NovoPainel(FCorpo, alTop, COR_FUNDO, 56);
  Icones[0] := ICO_CALCULADORA;
  Icones[1] := ICO_EMPRESA;
  Icones[2] := ICO_DINHEIRO;
  Icones[3] := ICO_BACKUP;
  X := 0;
  for I := 0 to 3 do
  begin
    FAbas[I] := NovoBotao(P, NOMES_ABAS[I], Icones[I], ebFantasma, AbaClick);
    FAbas[I].Tag := I;
    FAbas[I].SetBounds(X, S(2), FAbas[I].Width, S(40));
    Inc(X, FAbas[I].Width + S(8));
  end;

  for I := 0 to 3 do
    FAreas[I] := NovaArea;
  MontarPrecos(FAreas[ABA_PRECOS]);
  MontarEmpresa(FAreas[ABA_EMPRESA]);
  MontarRecebimentos(FAreas[ABA_RECEBIMENTOS]);
  MontarBackup(FAreas[ABA_BACKUP]);
  MostrarAba(ABA_PRECOS);
end;

function TPagConfiguracoes.NovaArea: TScrollBox;
begin
  Result := TScrollBox.Create(Self);
  Result.Parent := FCorpo;
  Result.Align := alClient;
  Result.BorderStyle := bsNone;
  Result.Color := COR_FUNDO;
  Result.ParentBackground := False;
  Result.VertScrollBar.Tracking := True;
  Result.VertScrollBar.Increment := S(40);
  Result.Visible := False;
end;

procedure TPagConfiguracoes.MostrarAba(I: Integer);
var
  J: Integer;
begin
  FAbaAtual := I;
  for J := 0 to 3 do
  begin
    if J = I then
      FAbas[J].Estilo := ebSuave
    else
      FAbas[J].Estilo := ebFantasma;
    FAreas[J].Visible := J = I;
  end;
  FAreas[I].VertScrollBar.Position := 0;
end;

procedure TPagConfiguracoes.AbrirAba(I: Integer);
begin
  if (I >= 0) and (I <= 3) then
    MostrarAba(I);
end;

procedure TPagConfiguracoes.AbaClick(Sender: TObject);
begin
  MostrarAba(TBotao(Sender).Tag);
end;

procedure TPagConfiguracoes.MontarPrecos(A: TScrollBox);
var
  C: TCard;
  F: string;
begin
  C := NovoCard(A, 0, 0, 500, 404);
  NovoRotulo(C, 24, 20, 'Precificação', 12, COR_TEXTO, True);
  NovoRotulo(C, 24, 46, 'Valores padrão usados em novos cálculos e orçamentos.', 9, COR_TEXTO_SUAVE);
  EdKwh := NovoEdit(C, 24, 80, 216, 'Preço do kWh', True, '', 'R$');
  EdKwh.Casas := 2;
  EdMaoObra := NovoEdit(C, 258, 80, 216, 'Valor da sua hora de trabalho', True, '/h', 'R$');
  EdMaoObra.Casas := 2;
  EdMargem := NovoEdit(C, 24, 154, 216, 'Margem de lucro padrão', True, '%');
  EdFalha := NovoEdit(C, 258, 154, 216, 'Perdas / falhas', True, '%');
  EdImpostos := NovoEdit(C, 24, 228, 216, 'Impostos e taxas de venda', True, '%');
  EdEmbalagem := NovoEdit(C, 258, 228, 216, 'Embalagem por pedido', True, '', 'R$');
  EdEmbalagem.Casas := 2;
  CkArredondar := NovaCheck(C, 24, 310, 450, 'Arredondar preço sugerido para cima (múltiplos de R$ 0,50)');
  NovoRotulo(C, 24, 344, 'Dica: impostos (Simples, marketplace) entram como divisor, garantindo a', 9, COR_TEXTO_SUAVE);
  NovoRotulo(C, 24, 362, 'margem. Taxas de cartão e boleto ficam na aba Recebimentos.', 9, COR_TEXTO_SUAVE);

  C := NovoCard(A, 520, 0, 500, 404);
  NovoRotulo(C, 24, 20, 'Orçamentos e pedidos', 12, COR_TEXTO, True);
  NovoRotulo(C, 24, 46, 'Padrões aplicados em novos documentos.', 9, COR_TEXTO_SUAVE);
  EdValidade := NovoEdit(C, 24, 80, 140, 'Validade do orçamento', True, 'dias');
  EdValidade.Casas := 0;
  EdPrazo := NovoEdit(C, 180, 80, 140, 'Prazo de produção', True, 'dias');
  EdPrazo.Casas := 0;
  CbPagamento := NovoCombo(C, 336, 80, 140, 'Pagamento padrão');
  for F in FORMAS_PAGAMENTO do
    CbPagamento.Items.Add(F);
  MmTermos := NovoMemo(C, 24, 154, 452, 170, 'Termos e condições (rodapé do PDF)');

  NovoPainel(A, alNone, COR_FUNDO).SetBounds(0, S(404), S(10), S(24));
end;

procedure TPagConfiguracoes.MontarEmpresa(A: TScrollBox);
var
  C, Inner: TCard;
  F: string;
  B: TBotao;
begin
  C := NovoCard(A, 0, 0, 1020, 470);
  NovoRotulo(C, 24, 20, 'Dados da empresa', 12, COR_TEXTO, True);
  NovoRotulo(C, 24, 46, 'Aparecem no cabeçalho do PDF e nas mensagens de WhatsApp.', 9, COR_TEXTO_SUAVE);
  EdNome := NovoEdit(C, 24, 80, 330, 'Nome fantasia *');
  EdRazao := NovoEdit(C, 370, 80, 330, 'Razão social');
  EdCnpj := NovoEdit(C, 24, 154, 210, 'CNPJ / CPF');
  EdTelefone := NovoEdit(C, 250, 154, 210, 'Telefone');
  EdWhats := NovoEdit(C, 476, 154, 224, 'WhatsApp');
  EdEmail := NovoEdit(C, 24, 228, 330, 'E-mail');
  EdInsta := NovoEdit(C, 370, 228, 160, 'Instagram');
  EdSite := NovoEdit(C, 546, 228, 154, 'Site');
  EdCep := NovoEdit(C, 24, 302, 130, 'CEP');
  EdRua := NovoEdit(C, 170, 302, 400, 'Rua');
  EdNumero := NovoEdit(C, 586, 302, 114, 'Número');
  EdBairro := NovoEdit(C, 24, 376, 210, 'Bairro');
  EdCidade := NovoEdit(C, 250, 376, 254, 'Cidade');
  CbUf := NovoCombo(C, 520, 376, 80, 'UF');
  CbUf.Items.Add('');
  for F in UFS do
    CbUf.Items.Add(F);

  NovoRotulo(C, 724, 80, 'Logotipo', 9, COR_TEXTO_SUAVE, True);
  Inner := NovoCard(C, 724, 102, 272, 132);
  Inner.CorFundo := COR_CABECALHO;
  ImgLogo := TImage.Create(Inner);
  ImgLogo.Parent := Inner;
  ImgLogo.SetBounds(S(12), S(12), S(248), S(108));
  ImgLogo.Proportional := True;
  ImgLogo.Center := True;
  ImgLogo.Stretch := True;
  LbLogo := NovoRotulo(Inner, 84, 56, 'Nenhum logotipo', 9, COR_TEXTO_FRACO);
  B := NovoBotao(C, 'Selecionar...', ICO_PASTA, ebSecundario, BtLogoClick);
  B.SetBounds(S(724), S(246), B.Width, S(36));
  NovoBotao(C, 'Remover', '', ebFantasma, BtRemoverLogoClick).SetBounds(B.Left + B.Width + S(8), S(246), S(90), S(36));
  NovoRotulo(C, 724, 310, 'Chave Pix, dados bancários, cartões', 9, COR_TEXTO_SUAVE);
  NovoRotulo(C, 724, 328, 'e boleto: aba Recebimentos.', 9, COR_TEXTO_SUAVE);

  NovoPainel(A, alNone, COR_FUNDO).SetBounds(0, S(470), S(10), S(24));
end;

procedure TPagConfiguracoes.MontarRecebimentos(A: TScrollBox);
var
  C: TCard;
  F: string;
  B: TBotao;
begin
  // Pix
  C := NovoCard(A, 0, 0, 500, 392);
  NovoRotulo(C, 24, 20, 'Pix', 12, COR_TEXTO, True);
  NovoRotulo(C, 24, 46, 'Gera QR Code e "copia e cola" com o valor em cada orçamento/pedido.', 9, COR_TEXTO_SUAVE);
  CkPix := NovaCheck(C, 24, 76, 450, 'Aceitar pagamentos via Pix');
  CbPixTipo := NovoCombo(C, 24, 106, 160, 'Tipo de chave');
  for F in TIPOS_CHAVE_PIX do
    CbPixTipo.Items.Add(F);
  EdPixChave := NovoEdit(C, 200, 106, 276, 'Chave Pix');
  EdPixNome := NovoEdit(C, 24, 180, 276, 'Nome do recebedor (como no banco)');
  EdPixCidade := NovoEdit(C, 316, 180, 160, 'Cidade do recebedor');
  CkPixQR := NovaCheck(C, 24, 262, 450, 'Mostrar QR Code com o valor no PDF');
  B := NovoBotao(C, 'Salvar e testar QR Code', ICO_QRCODE, ebSuave, BtTestarPixClick);
  B.SetBounds(S(24), S(296), B.Width, S(38));
  NovoRotulo(C, 24, 348, 'Dica: pague um Pix de teste de R$ 1,00 pelo app do banco para', 9, COR_TEXTO_FRACO);
  NovoRotulo(C, 24, 366, 'conferir o nome do recebedor antes de enviar aos clientes.', 9, COR_TEXTO_FRACO);

  // Transferência
  C := NovoCard(A, 520, 0, 500, 392);
  NovoRotulo(C, 24, 20, 'Transferência bancária', 12, COR_TEXTO, True);
  NovoRotulo(C, 24, 46, 'Dados impressos no PDF e enviados no WhatsApp.', 9, COR_TEXTO_SUAVE);
  CkTed := NovaCheck(C, 24, 76, 450, 'Aceitar transferência (TED)');
  EdTedBanco := NovoEdit(C, 24, 106, 300, 'Banco (ex.: 260 - Nu Pagamentos)');
  CbTedTipo := NovoCombo(C, 340, 106, 136, 'Tipo de conta');
  for F in TIPOS_CONTA do
    CbTedTipo.Items.Add(F);
  EdTedAgencia := NovoEdit(C, 24, 180, 140, 'Agência');
  EdTedConta := NovoEdit(C, 180, 180, 296, 'Conta com dígito');
  EdTedTitular := NovoEdit(C, 24, 254, 276, 'Titular da conta');
  EdTedDoc := NovoEdit(C, 316, 254, 160, 'CPF / CNPJ do titular');
  NovoRotulo(C, 24, 340, 'Quando a forma de pagamento for "Transferência", o documento', 9, COR_TEXTO_FRACO);
  NovoRotulo(C, 24, 358, 'mostra estes dados (e a chave Pix como alternativa).', 9, COR_TEXTO_FRACO);

  // Confirmação do Pix: manual (chave) ou automática (Mercado Pago)
  MontarBaixaPix(A, 412);

  // Cartões
  C := NovoCard(A, 0, 902, 500, 470);
  NovoRotulo(C, 24, 20, 'Cartões', 12, COR_TEXTO, True);
  NovoRotulo(C, 24, 46, 'A taxa da maquininha é descontada do lucro estimado do pedido.', 9, COR_TEXTO_SUAVE);
  CkCredito := NovaCheck(C, 24, 76, 450, 'Aceitar cartão de crédito');
  EdCredTaxa := NovoEdit(C, 24, 106, 140, 'Taxa do crédito', True, '%');
  EdCredParcelas := NovoEdit(C, 180, 106, 140, 'Parcelar em até', True, 'x');
  EdCredParcelas.Casas := 0;
  EdCredSemJuros := NovoEdit(C, 336, 106, 140, 'Sem juros até', True, 'x');
  EdCredSemJuros.Casas := 0;
  EdCredLink := NovoEdit(C, 24, 180, 452, 'Link de pagamento (opcional: Mercado Pago, InfinitePay, PagBank...)');
  CkDebito := NovaCheck(C, 24, 268, 450, 'Aceitar cartão de débito');
  EdDebTaxa := NovoEdit(C, 24, 298, 140, 'Taxa do débito', True, '%');
  NovoRotulo(C, 24, 390, 'O link de pagamento aparece no PDF e no WhatsApp quando a', 9, COR_TEXTO_FRACO);
  NovoRotulo(C, 24, 408, 'forma escolhida for "Cartão de crédito".', 9, COR_TEXTO_FRACO);

  // Boleto
  C := NovoCard(A, 520, 902, 500, 470);
  NovoRotulo(C, 24, 20, 'Boleto', 12, COR_TEXTO, True);
  NovoRotulo(C, 24, 46, 'Emitido pelo seu banco ou intermediador e enviado ao cliente.', 9, COR_TEXTO_SUAVE);
  CkBoleto := NovaCheck(C, 24, 76, 450, 'Aceitar boleto');
  CbBolProvedor := NovoCombo(C, 24, 106, 276, 'Emitido por');
  for F in PROVEDORES_BOLETO do
    CbBolProvedor.Items.Add(F);
  EdBolTaxa := NovoEdit(C, 316, 106, 160, 'Custo por boleto', True, '', 'R$');
  EdBolTaxa.Casas := 2;
  EdBolVenc := NovoEdit(C, 24, 180, 140, 'Vencimento', True, 'dias');
  EdBolVenc.Casas := 0;
  EdBolMulta := NovoEdit(C, 180, 180, 140, 'Multa por atraso', True, '%');
  EdBolJuros := NovoEdit(C, 336, 180, 140, 'Juros ao mês', True, '%');
  EdBolLink := NovoEdit(C, 24, 254, 452, 'Link do boleto / pagamento (opcional)');
  MmBolInstrucoes := NovoMemo(C, 24, 328, 452, 70, 'Instruções no documento');
  NovoRotulo(C, 24, 414, 'Boletos precisam ser registrados no banco. Para emissão automática', 9, COR_TEXTO_FRACO);
  NovoRotulo(C, 24, 432, 'é preciso contrato e chave de API do intermediador.', 9, COR_TEXTO_FRACO);

  // Condições gerais
  C := NovoCard(A, 0, 1392, 1020, 156);
  NovoRotulo(C, 24, 20, 'Condições de pagamento', 12, COR_TEXTO, True);
  NovoRotulo(C, 24, 46, 'Com entrada definida, o PDF, o WhatsApp e o Pix cobram primeiro a entrada; o restante fica para a entrega.',
    9, COR_TEXTO_SUAVE);
  EdSinal := NovoEdit(C, 24, 76, 200, 'Entrada para iniciar a produção', True, '%');
  CkDinheiro := NovaCheck(C, 260, 104, 300, 'Aceitar dinheiro na entrega/retirada');

  NovoPainel(A, alNone, COR_FUNDO).SetBounds(0, S(1548), S(10), S(24));
end;

function Paragrafo(AParent: TWinControl; X, Y, W, H: Integer; const Texto: string; Cor: TColor;
  Negrito: Boolean = False): TLabel;
begin
  Result := NovoRotulo(AParent, X, Y, Texto, 9, Cor, Negrito);
  Result.AutoSize := False;
  Result.WordWrap := True;
  Result.SetBounds(S(X), S(Y), S(W), S(H));
end;

function NovoRadio(AParent: TWinControl; X, Y, W: Integer; const Texto: string; AOnClick: TNotifyEvent): TRadioButton;
begin
  Result := TRadioButton.Create(AParent);
  Result.Parent := AParent;
  Result.Caption := Texto;
  Result.Font.Name := FONTE;
  Result.Font.Size := 10;
  Result.Font.Style := [fsBold];
  Result.Font.Color := COR_TEXTO;
  Result.Color := COR_CARD;
  Result.SetBounds(S(X), S(Y), S(W), S(24));
  Result.OnClick := AOnClick;
end;

procedure TPagConfiguracoes.MontarBaixaPix(A: TScrollBox; Y: Integer);
var
  C, Ajuda: TCard;
  B: TBotao;
begin
  C := NovoCard(A, 0, Y, 1020, 470);
  NovoRotulo(C, 24, 20, 'Confirmação dos pagamentos Pix', 12, COR_TEXTO, True);
  NovoRotulo(C, 24, 46, 'Escolha quem confere se o cliente pagou: você, no app do banco, ou o Emissor3D, ' +
    'sozinho, pelo Mercado Pago.', 9, COR_TEXTO_SUAVE);

  RbPixManual := NovoRadio(C, 24, 80, 470, 'Manual: eu confiro no meu banco (grátis)', ModoPixClick);
  Paragrafo(C, 46, 106, 440, 36, 'O QR Code usa a sua chave Pix. Quando o dinheiro cair, abra o pedido e ' +
    'lance o valor recebido. Ideal para quem vende pouco.', COR_TEXTO_SUAVE);

  RbPixAuto := NovoRadio(C, 24, 150, 470, 'Automático: Mercado Pago (baixa sozinha)', ModoPixClick);
  Paragrafo(C, 46, 176, 440, 36, 'O QR Code é gerado na sua conta Mercado Pago e o pedido é marcado como pago ' +
    'assim que o cliente paga. O Mercado Pago cobra uma taxa por Pix recebido.', COR_TEXTO_SUAVE);

  EdMpToken := NovoEdit(C, 46, 222, 430, 'Access Token de produção (começa com APP_USR-)');
  EdMpToken.PasswordChar := '•';
  EdMpTaxa := NovoEdit(C, 46, 296, 120, 'Taxa por Pix', True, '%');
  BtMpTestar := NovoBotao(C, 'Testar conexão', ICO_CHECK, ebSuave, BtMpTestarClick);
  BtMpTestar.SetBounds(S(182), S(318), BtMpTestar.Width, S(38));
  // Conta conectada ou motivo da falha, numa linha só
  LbMpConta := Paragrafo(C, 46, 368, 440, 20, '', COR_TEXTO_SUAVE, True);
  LbMpConta.WordWrap := False;
  LbMpConta.EllipsisPosition := epEndEllipsis;

  // Passo a passo para conectar
  // Rótulos do painel do Mercado Pago em 12/2026; ele muda de tempos em tempos, por isso os "se pedir"
  Ajuda := NovoCard(C, 520, 76, 476, 350);
  Ajuda.CorFundo := COR_CABECALHO;
  NovoRotulo(Ajuda, 20, 16, 'Como conectar o Mercado Pago (uns 5 minutos)', 10, COR_TEXTO, True);
  Paragrafo(Ajuda, 20, 44, 436, 52, '1.  Clique em "Abrir painel do Mercado Pago" (abaixo), entre com sua conta ' +
    'e clique em "Criar aplicação" › "Criar no painel de integração" (não precisa usar a IA).', COR_TEXTO_SUAVE);
  Paragrafo(Ajuda, 20, 100, 436, 52, '2.  Escolha "Checkout Transparente". Em "Outros dados", deixe o tipo ' +
    '"API de Orders", dê o nome Emissor3D, aceite os termos e clique em "Criar aplicação".', COR_TEXTO_SUAVE);
  Paragrafo(Ajuda, 20, 156, 436, 52, '3.  Na aplicação, abra "Credenciais", mude para "Produção" e, se pedir, ' +
    'clique em "Ativar ambiente de produção" (informe o ramo e um site ou Instagram).', COR_TEXTO_SUAVE);
  Paragrafo(Ajuda, 20, 212, 436, 36, '4.  Ainda em "Produção" (o de Teste não recebe Pix de verdade), copie o ' +
    '"Access Token", cole ao lado, clique em "Testar conexão" e salve.', COR_TEXTO_SUAVE);
  Paragrafo(Ajuda, 20, 252, 436, 36, '5.  A conta precisa ter chave Pix cadastrada (app Mercado Pago › Pix › ' +
    'Minhas chaves).', COR_TEXTO_SUAVE);
  B := NovoBotao(Ajuda, 'Abrir painel do Mercado Pago', ICO_ENVIAR, ebSecundario, BtMpPainelClick);
  B.SetBounds(S(20), S(296), B.Width, S(38));

  Paragrafo(C, 24, 442, 970, 18, 'O dinheiro cai na sua conta Mercado Pago. O Emissor3D só consulta se o Pix foi ' +
    'pago; o token fica guardado protegido neste computador.', COR_TEXTO_FRACO);
end;

procedure TPagConfiguracoes.AtualizarModoPix;
var
  Auto: Boolean;
begin
  Auto := RbPixAuto.Checked;
  EdMpToken.Enabled := Auto;
  EdMpTaxa.Enabled := Auto;
  BtMpTestar.Enabled := Auto;
  LbMpConta.Visible := Auto;
end;

procedure TPagConfiguracoes.ModoPixClick(Sender: TObject);
begin
  // O Mercado Pago só gera o QR quando o Pix está aceito
  if RbPixAuto.Checked and not CkPix.Checked then
    CkPix.Checked := True;
  AtualizarModoPix;
  if RbPixAuto.Checked and (Trim(EdMpToken.Text) = '') and EdMpToken.CanFocus then
    EdMpToken.SetFocus;
end;

procedure TPagConfiguracoes.MostrarContaMp(const Conta: string; Ok: Boolean);
begin
  if Conta = '' then
    LbMpConta.Caption := ''
  else if Ok then
  begin
    LbMpConta.Font.Color := COR_SUCESSO;
    LbMpConta.Caption := '✓ Conectado à conta ' + Conta;
  end
  else
  begin
    LbMpConta.Font.Color := COR_PERIGO;
    LbMpConta.Caption := Conta;
  end;
end;

{ Confere o token no Mercado Pago e guarda a identificação da conta }
function TPagConfiguracoes.TestarMercadoPago(Avisar: Boolean): Boolean;
begin
  Result := False;
  if Trim(EdMpToken.Text) = '' then
  begin
    Erro(ABA_RECEBIMENTOS, 'Cole o Access Token do Mercado Pago, ou escolha a confirmação manual.', EdMpToken);
    Exit;
  end;
  Screen.Cursor := crHourGlass;
  try
    try
      FMpConta := MpConta(Trim(EdMpToken.Text));
      FMpTokenTestado := Trim(EdMpToken.Text);
      Result := True;
    except
      on E: Exception do
      begin
        Screen.Cursor := crDefault;
        MostrarContaMp('Não conectado', False);
        Erro(ABA_RECEBIMENTOS, 'Não foi possível conectar ao Mercado Pago:' + sLineBreak + sLineBreak +
          E.Message, EdMpToken);
        Exit;
      end;
    end;
  finally
    Screen.Cursor := crDefault;
  end;
  MostrarContaMp(FMpConta, True);
  if Avisar then
    MsgInfo('Conexão com o Mercado Pago funcionando.' + sLineBreak + 'Conta: ' + FMpConta + sLineBreak + sLineBreak +
      'Clique em "Salvar alterações" para começar a usar a baixa automática.');
end;

procedure TPagConfiguracoes.BtMpTestarClick(Sender: TObject);
begin
  TestarMercadoPago(True);
end;

procedure TPagConfiguracoes.BtMpPainelClick(Sender: TObject);
begin
  AbrirArquivo(MP_URL_PAINEL);
end;

procedure TPagConfiguracoes.MontarBackup(A: TScrollBox);
var
  C: TCard;
  B: TBotao;
begin
  C := NovoCard(A, 0, 0, 1020, 150);
  NovoRotulo(C, 24, 20, 'Dados e backup', 12, COR_TEXTO, True);
  LbBanco := NovoRotulo(C, 24, 46, '', 9, COR_TEXTO_SUAVE);
  B := NovoBotao(C, 'Fazer backup agora', ICO_SALVAR, ebSuave, BtBackupClick);
  B.SetBounds(S(24), S(84), B.Width, S(40));
  NovoBotao(C, 'Pasta dos PDFs', ICO_PASTA, ebSecundario, BtPastaDocsClick).SetBounds(B.Left + B.Width + S(10), S(84), S(170), S(40));
  NovoBotao(C, 'Pasta do banco', ICO_PASTA, ebSecundario, BtPastaBancoClick).SetBounds(B.Left + B.Width + S(190), S(84), S(170), S(40));

  C := NovoCard(A, 0, 166, 1020, 130);
  NovoRotulo(C, 24, 20, 'Atualizações', 12, COR_TEXTO, True);
  LbVersao := NovoRotulo(C, 24, 46, 'Versão instalada: ' + VersaoAtual +
    '   ·   o sistema verifica sozinho ao abrir e avisa quando houver novidade.', 9, COR_TEXTO_SUAVE);
  BtAtualizacao := NovoBotao(C, 'Verificar atualizações', ICO_ATUALIZAR, ebSuave, BtAtualizacaoClick);
  BtAtualizacao.SetBounds(S(24), S(72), BtAtualizacao.Width, S(40));
end;

procedure TPagConfiguracoes.Atualizar;
begin
  Carregar;
end;

procedure TPagConfiguracoes.Carregar;
var
  Cfg: TConfig;
  R: TRecebimento;
  Q: TFDQuery;
begin
  Cfg := Banco.Config;
  EdKwh.Valor := Cfg.CustoKwh;
  EdMaoObra.Valor := Cfg.ValorHoraMaoObra;
  EdMargem.Valor := Cfg.MargemPadrao;
  EdFalha.Valor := Cfg.TaxaFalha;
  EdImpostos.Valor := Cfg.Impostos;
  EdEmbalagem.Valor := Cfg.CustoEmbalagem;
  CkArredondar.Checked := Cfg.Arredondar;
  EdValidade.Valor := Cfg.ValidadeDias;
  EdPrazo.Valor := Cfg.PrazoDias;
  CbPagamento.SelecionarTexto(Cfg.FormaPagamento);
  MmTermos.Text := Cfg.Termos;

  Q := Banco.Abrir('SELECT * FROM empresa WHERE id = 1');
  try
    EdNome.Text := Q.FieldByName('nome_fantasia').AsString;
    EdRazao.Text := Q.FieldByName('razao_social').AsString;
    EdCnpj.Text := Q.FieldByName('cnpj').AsString;
    EdTelefone.Text := Q.FieldByName('telefone').AsString;
    EdWhats.Text := Q.FieldByName('whatsapp').AsString;
    EdEmail.Text := Q.FieldByName('email').AsString;
    EdInsta.Text := Q.FieldByName('instagram').AsString;
    EdSite.Text := Q.FieldByName('site').AsString;
    EdCep.Text := Q.FieldByName('cep').AsString;
    EdRua.Text := Q.FieldByName('rua').AsString;
    EdNumero.Text := Q.FieldByName('numero').AsString;
    EdBairro.Text := Q.FieldByName('bairro').AsString;
    EdCidade.Text := Q.FieldByName('cidade').AsString;
    CbUf.SelecionarTexto(Q.FieldByName('uf').AsString);
    FLogo := Q.FieldByName('logo').AsString;
  finally
    Q.Free;
  end;
  MostrarLogo;

  R := CarregarRecebimento;
  CkPix.Checked := R.PixAtivo;
  CbPixTipo.SelecionarTexto(R.PixTipo);
  EdPixChave.Text := R.PixChave;
  EdPixNome.Text := R.PixNome;
  EdPixCidade.Text := R.PixCidade;
  CkPixQR.Checked := R.PixQRCode;
  CkTed.Checked := R.TedAtivo;
  EdTedBanco.Text := R.TedBanco;
  CbTedTipo.SelecionarTexto(R.TedTipoConta);
  EdTedAgencia.Text := R.TedAgencia;
  EdTedConta.Text := R.TedConta;
  EdTedTitular.Text := R.TedTitular;
  EdTedDoc.Text := R.TedDocumento;
  CkCredito.Checked := R.CreditoAtivo;
  EdCredTaxa.Valor := R.CreditoTaxa;
  EdCredParcelas.Valor := R.CreditoParcelas;
  EdCredSemJuros.Valor := R.CreditoSemJuros;
  EdCredLink.Text := R.CreditoLink;
  CkDebito.Checked := R.DebitoAtivo;
  EdDebTaxa.Valor := R.DebitoTaxa;
  CkDinheiro.Checked := R.DinheiroAtivo;
  CkBoleto.Checked := R.BoletoAtivo;
  CbBolProvedor.SelecionarTexto(R.BoletoProvedor);
  if CbBolProvedor.ItemIndex < 0 then
    CbBolProvedor.ItemIndex := 0;
  EdBolTaxa.Valor := R.BoletoTaxa;
  EdBolVenc.Valor := R.BoletoVencimento;
  EdBolMulta.Valor := R.BoletoMulta;
  EdBolJuros.Valor := R.BoletoJuros;
  EdBolLink.Text := R.BoletoLink;
  MmBolInstrucoes.Text := R.BoletoInstrucoes;
  EdSinal.Valor := R.SinalPct;
  RbPixAuto.Checked := R.MpAtivo;
  RbPixManual.Checked := not R.MpAtivo;
  EdMpToken.Text := R.MpToken;
  EdMpTaxa.Valor := R.MpTaxa;
  // Token salvo com a conta conferida: não precisa testar de novo ao salvar
  FMpTokenTestado := IfThenStr(R.MpConta <> '', R.MpToken, '');
  FMpConta := R.MpConta;
  if R.MpAtivo and (R.MpToken = '') then
    // Banco copiado de outro computador: o token protegido não pode ser lido aqui
    MostrarContaMp('Cole o token de novo neste computador', False)
  else
    MostrarContaMp(R.MpConta, True);
  AtualizarModoPix;

  LbBanco.Caption := 'Banco de dados: ' + Banco.Caminho + '   ·   PDFs: ' + PastaDocumentos;
end;

procedure TPagConfiguracoes.MostrarLogo;
begin
  ImgLogo.Picture := nil;
  LbLogo.Visible := True;
  if (FLogo <> '') and FileExists(FLogo) then
  try
    ImgLogo.Picture.LoadFromFile(FLogo);
    LbLogo.Visible := False;
  except
    ImgLogo.Picture := nil;
  end;
end;

procedure TPagConfiguracoes.Erro(Aba: Integer; const Msg: string; Foco: TWinControl);
begin
  MostrarAba(Aba);
  MsgAviso(Msg);
  if (Foco <> nil) and Foco.CanFocus then
    Foco.SetFocus;
end;

function TPagConfiguracoes.SalvarTudo(Avisar: Boolean): Boolean;
var
  Cfg: TConfig;
  R: TRecebimento;
  Msg: string;
begin
  Result := False;
  // Força a formatação do campo em edição
  if (Screen.ActiveControl <> nil) then
    Screen.ActiveControl.Perform(CM_EXIT, 0, 0);

  if Trim(EdNome.Text) = '' then
  begin
    Erro(ABA_EMPRESA, 'Informe o nome fantasia da empresa.', EdNome);
    Exit;
  end;
  if EdImpostos.Valor >= 95 then
  begin
    Erro(ABA_PRECOS, 'Impostos e taxas devem ser menores que 95%.', EdImpostos);
    Exit;
  end;
  if CkPix.Checked and (Trim(EdPixChave.Text) <> '') and
    not ValidarChavePix(CbPixTipo.Text, EdPixChave.Text, Msg) then
  begin
    Erro(ABA_RECEBIMENTOS, 'Chave Pix inválida: ' + Msg, EdPixChave);
    Exit;
  end;
  if CkPix.Checked and (Trim(EdPixChave.Text) <> '') and (Trim(EdPixNome.Text) = '') then
  begin
    Erro(ABA_RECEBIMENTOS, 'Informe o nome do recebedor do Pix (como aparece no banco).', EdPixNome);
    Exit;
  end;
  if (EdSinal.Valor < 0) or (EdSinal.Valor >= 100) then
  begin
    Erro(ABA_RECEBIMENTOS, 'A entrada deve ser um percentual entre 0 e 99%.', EdSinal);
    Exit;
  end;
  if RbPixAuto.Checked then
  begin
    if (EdMpTaxa.Valor < 0) or (EdMpTaxa.Valor >= 50) then
    begin
      Erro(ABA_RECEBIMENTOS, 'Informe a taxa do Mercado Pago por Pix (ex.: 0,99%).', EdMpTaxa);
      Exit;
    end;
    // Token novo ou nunca conferido: testa antes de salvar
    if Trim(EdMpToken.Text) <> FMpTokenTestado then
      if not TestarMercadoPago(False) then
        Exit;
  end;

  Cfg := Banco.Config;
  Cfg.CustoKwh := EdKwh.Valor;
  Cfg.ValorHoraMaoObra := EdMaoObra.Valor;
  Cfg.MargemPadrao := EdMargem.Valor;
  Cfg.TaxaFalha := EdFalha.Valor;
  Cfg.Impostos := EdImpostos.Valor;
  Cfg.CustoEmbalagem := EdEmbalagem.Valor;
  Cfg.Arredondar := CkArredondar.Checked;
  Cfg.ValidadeDias := Round(EdValidade.Valor);
  Cfg.PrazoDias := Round(EdPrazo.Valor);
  Cfg.FormaPagamento := CbPagamento.Text;
  Cfg.Termos := MmTermos.Text;
  Banco.SalvarConfig(Cfg);

  Banco.Exec('UPDATE empresa SET nome_fantasia = :a, razao_social = :b, cnpj = :c, telefone = :d, ' +
    'whatsapp = :e, email = :f, instagram = :g, site = :h, cep = :i, rua = :j, numero = :k, ' +
    'bairro = :l, cidade = :m, uf = :n, logo = :o WHERE id = 1',
    [Trim(EdNome.Text), Trim(EdRazao.Text), FormatarDocumento(EdCnpj.Text), FormatarTelefone(EdTelefone.Text),
     FormatarTelefone(EdWhats.Text), Trim(EdEmail.Text), Trim(EdInsta.Text), Trim(EdSite.Text),
     Trim(EdCep.Text), Trim(EdRua.Text), Trim(EdNumero.Text), Trim(EdBairro.Text), Trim(EdCidade.Text),
     CbUf.Text, FLogo]);

  R := CarregarRecebimento;
  R.PixAtivo := CkPix.Checked;
  R.PixTipo := CbPixTipo.Text;
  R.PixChave := EdPixChave.Text;
  R.PixNome := EdPixNome.Text;
  R.PixCidade := EdPixCidade.Text;
  R.PixQRCode := CkPixQR.Checked;
  R.TedAtivo := CkTed.Checked;
  R.TedBanco := EdTedBanco.Text;
  R.TedTipoConta := CbTedTipo.Text;
  R.TedAgencia := EdTedAgencia.Text;
  R.TedConta := EdTedConta.Text;
  R.TedTitular := EdTedTitular.Text;
  R.TedDocumento := FormatarDocumento(EdTedDoc.Text);
  R.CreditoAtivo := CkCredito.Checked;
  R.CreditoTaxa := EdCredTaxa.Valor;
  R.CreditoParcelas := Max(1, Round(EdCredParcelas.Valor));
  R.CreditoSemJuros := Max(1, Min(Round(EdCredSemJuros.Valor), R.CreditoParcelas));
  R.CreditoLink := EdCredLink.Text;
  R.DebitoAtivo := CkDebito.Checked;
  R.DebitoTaxa := EdDebTaxa.Valor;
  R.DinheiroAtivo := CkDinheiro.Checked;
  R.BoletoAtivo := CkBoleto.Checked;
  R.BoletoProvedor := CbBolProvedor.Text;
  R.BoletoTaxa := EdBolTaxa.Valor;
  R.BoletoVencimento := Max(1, Round(EdBolVenc.Valor));
  R.BoletoMulta := EdBolMulta.Valor;
  R.BoletoJuros := EdBolJuros.Valor;
  R.BoletoLink := EdBolLink.Text;
  R.BoletoInstrucoes := MmBolInstrucoes.Text;
  R.SinalPct := EdSinal.Valor;
  R.MpAtivo := RbPixAuto.Checked;
  R.MpToken := Trim(EdMpToken.Text);
  R.MpTaxa := EdMpTaxa.Valor;
  // Só guarda a conta se ela foi conferida com este mesmo token
  R.MpConta := IfThenStr((R.MpToken <> '') and (R.MpToken = FMpTokenTestado), FMpConta, '');
  SalvarRecebimento(R);

  Result := True;
  if Avisar then
    MsgInfo('Configurações salvas.');
end;

procedure TPagConfiguracoes.BtSalvarClick(Sender: TObject);
begin
  SalvarTudo(True);
end;

procedure TPagConfiguracoes.BtTestarPixClick(Sender: TObject);
var
  D: TDocumento;
begin
  if not CkPix.Checked then
  begin
    Erro(ABA_RECEBIMENTOS, 'Marque "Aceitar pagamentos via Pix" para testar.', CkPix);
    Exit;
  end;
  if not SalvarTudo(False) then
    Exit;
  D := Default(TDocumento);
  D.Tipo := TIPO_ORCAMENTO;
  TDlgPix.Executar(D, 1);
end;

procedure TPagConfiguracoes.BtLogoClick(Sender: TObject);
var
  Dlg: TOpenDialog;
  Destino: string;
begin
  Dlg := TOpenDialog.Create(nil);
  try
    Dlg.Filter := 'Imagens (*.png;*.jpg;*.jpeg;*.gif;*.bmp)|*.png;*.jpg;*.jpeg;*.gif;*.bmp';
    Dlg.Title := 'Selecionar logotipo';
    if Dlg.Execute then
    begin
      // Copia para a pasta de dados para não depender do arquivo original
      Destino := TPath.Combine(PastaDados, 'logo' + LowerCase(ExtractFileExt(Dlg.FileName)));
      if not SameText(Dlg.FileName, Destino) then
        TFile.Copy(Dlg.FileName, Destino, True);
      FLogo := Destino;
      MostrarLogo;
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TPagConfiguracoes.BtRemoverLogoClick(Sender: TObject);
begin
  FLogo := '';
  MostrarLogo;
end;

procedure TPagConfiguracoes.BtAtualizacaoClick(Sender: TObject);
var
  Bt: TBotao;
begin
  Bt := BtAtualizacao;
  Bt.Enabled := False;
  Bt.Caption := 'Verificando...';
  VerificarAtualizacao(
    procedure(Resultado: TResultadoVerificacao; const Info: TInfoVersao; const Erro: string)
    begin
      Bt.Caption := 'Verificar atualizações';
      Bt.Enabled := True;
      case Resultado of
        rvDisponivel:
          FrmPrincipal.MostrarAvisoAtualizacao(Info);
        rvAtualizado:
          MsgInfo('Você já está usando a versão mais recente (' + VersaoAtual + ').');
        rvFalha:
          MsgAviso('Não foi possível verificar atualizações agora. Confira sua conexão com a internet.' +
            sLineBreak + sLineBreak + Erro);
      end;
    end);
end;

procedure TPagConfiguracoes.BtBackupClick(Sender: TObject);
var
  Dlg: TSaveDialog;
begin
  Dlg := TSaveDialog.Create(nil);
  try
    Dlg.Filter := 'Backup do Emissor3D (*.db)|*.db';
    Dlg.DefaultExt := 'db';
    Dlg.FileName := 'Emissor3D-backup-' + FormatDateTime('yyyy-mm-dd', Now) + '.db';
    Dlg.Options := Dlg.Options + [ofOverwritePrompt];
    if Dlg.Execute then
    begin
      if FileExists(Dlg.FileName) then
        TFile.Delete(Dlg.FileName);
      // VACUUM INTO gera uma cópia consistente mesmo com o banco aberto
      Banco.Exec('VACUUM INTO ' + QuotedStr(Dlg.FileName));
      MsgInfo('Backup criado em:' + sLineBreak + Dlg.FileName);
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TPagConfiguracoes.BtPastaDocsClick(Sender: TObject);
begin
  AbrirArquivo(PastaDocumentos);
end;

procedure TPagConfiguracoes.BtPastaBancoClick(Sender: TObject);
begin
  AbrirArquivo(PastaDados);
end;

end.
