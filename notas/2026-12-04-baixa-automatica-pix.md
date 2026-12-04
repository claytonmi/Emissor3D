# Baixa automática do Pix (Mercado Pago) — desenho

## Por quê
O usuário quer que o pedido seja marcado como pago sozinho quando o cliente paga o Pix,
sem custo obrigatório e sem complicar a vida de quem vende pouco.

## Decisão
- **Padrão continua grátis e manual:** Pix com a chave do usuário (QR estático com valor).
  O usuário confere no banco e lança o valor recebido no pedido.
- **Opcional: Mercado Pago.** Em Configurações › Recebimentos o usuário escolhe
  "Automático — Mercado Pago", cola o Access Token e testa a conexão.
  O QR Code passa a ser criado na conta dele (taxa de 0,99% por Pix, cobrada pelo MP)
  e o Emissor3D confere sozinho e lança o pagamento.
- Boleto automático fica para depois (exige CPF e endereço completos do cliente).

## Abordagens consideradas
1. API Pix do próprio banco: grátis só para PJ, exige certificado e aprovação; cada banco é
   diferente; não atende MEI/PF. Descartada.
2. Intermediador (Mercado Pago / Asaas): fácil para qualquer pessoa, cobra por transação.
   **Escolhida, começando pelo Mercado Pago** (taxa proporcional pesa pouco em vendas pequenas).
3. Importar extrato OFX: difícil para o usuário comum. Descartada.

## Como funciona
- Tabela `cobranca` (documento, id do MP, valor, situação, copia e cola, validade, pago em).
- Ao gerar PDF, WhatsApp ou o diálogo "Cobrar com Pix": se houver cobrança pendente do mesmo
  valor que ainda vale por 12 h, reaproveita; senão cria `POST /v1/payments` (pix) com validade
  igual à validade do orçamento (1 a 29 dias).
- App desktop não recebe webhook: o app consulta `GET /v1/payments/{id}` das cobranças
  pendentes ao abrir e a cada minuto; o diálogo de Pix consulta a cada 5 s enquanto aberto.
- Pago (`approved`): soma o valor em `valor_pago` do documento (uma vez só) e mostra um aviso.
  `cancelled`/`rejected`/`refunded`: marca como cancelada.
- Se o MP falhar (sem internet, token inválido, conta sem chave Pix), volta para o Pix da chave
  e avisa que aquele pagamento não terá baixa automática.
- Token guardado protegido pelo Windows (DPAPI, por usuário).
- Ao converter orçamento em pedido, o valor já pago e as cobranças passam para o pedido.
- A taxa do MP entra no lucro estimado, como as taxas de cartão.
- Teste sem conta real: variável `EMISSOR3D_MP_API` aponta para um servidor simulado.
