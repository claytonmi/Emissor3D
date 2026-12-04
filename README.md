# Emissor3D

Sistema desktop (Delphi VCL) para quem vende peças impressas em 3D: calcula o preço justo de cada peça, emite orçamentos profissionais em PDF, envia pelo WhatsApp e acompanha pedidos até a entrega e o recebimento.

**Site e download:** https://claytonmi.github.io/Emissor3D/ · [baixar a versão 2.1 para Windows](docs/download/Emissor3D-2.1-windows.zip)

![Painel do Emissor3D](docs/assets/tela-painel.jpg)

## Download

Baixe o zip, extraia e abra `Emissor3D.exe` — não precisa instalar. Requer Windows 10 ou 11. Os dados ficam em `%LOCALAPPDATA%\DBEmissor3D`.

## Funcionalidades

- **Painel** – faturamento do mês, pedidos em andamento, orçamentos em aberto, valores a receber, gráfico dos últimos 6 meses, próximas entregas e últimos orçamentos.
- **Calculadora de preço** – informe peso e tempo do fatiador e veja na hora a composição do preço (material, energia, depreciação + manutenção da máquina, perdas/falhas, mão de obra, insumos, lucro e impostos). Gera um orçamento ou um produto de catálogo com um clique.
- **Orçamentos** – vários itens por documento, desconto, frete e embalagem, validade, status (Rascunho → Enviado → Aprovado/Recusado/Expirado), expiração automática, duplicação e **conversão em pedido**.
- **Pedidos** – prazo de entrega, status de produção (Aguardando → Em produção → Pós-processamento → Pronto → Entregue), valor recebido e situação do pagamento.
- **Documento para o cliente** – página A4 com logotipo, dados da empresa e do cliente, itens, totais, condições e termos; use *Imprimir / Salvar PDF*. Os arquivos ficam em `Documentos\Emissor3D`.
- **WhatsApp** – monta a mensagem com o resumo do orçamento/pedido, copia para a área de transferência e abre a conversa com o cliente.
- **Cadastros** – clientes (com histórico de compras), produtos (preço sugerido sempre atualizado), materiais (preço/kg, estoque) e impressoras (potência, valor, vida útil, manutenção → custo/hora).
- **Recebimentos** – Pix (chave, recebedor, cidade), transferência bancária, cartão de crédito (taxa, parcelas, link de pagamento), débito, dinheiro, boleto (emissor, custo, vencimento, multa/juros, instruções, link) e percentual de entrada.
- **Cobrança via Pix** – QR Code Pix com valor (BR Code padrão Banco Central) e código "copia e cola" no PDF, na mensagem de WhatsApp, no botão *Cobrar Pix* do pedido e na ação *Pix* das listas. Transferência e demais formas aceitas aparecem no bloco "Como pagar" do documento.
- **Taxas no lucro** – a taxa da forma de pagamento (cartão, boleto) é descontada do lucro estimado do pedido.
- **Configurações** – abas *Precificação e documentos*, *Empresa*, *Recebimentos* e *Dados e backup*.

Atalhos: **F2** novo orçamento · **F3** novo pedido · **F4** calculadora · **F5** atualizar.

### Boleto

Boleto bancário precisa ser **registrado** por um banco ou intermediador (Asaas, Mercado Pago, PagBank, Banco Inter, Cora...). O Emissor3D guarda o emissor, o link e as instruções e os imprime no documento; a emissão automática exige um contrato/API do provedor escolhido.

### Fórmula de preço

```
custo  = material + energia + máquina (depreciação + manutenção)
       + perdas% sobre (material + energia + máquina)
       + mão de obra + insumos extras
preço  = custo × (1 + margem%) ÷ (1 − impostos%)
```

Opcionalmente o preço é arredondado para cima em múltiplos de R$ 0,50, e cada item pode ter preço unitário manual.

## Estrutura do código

```text
src/
  core/      regras de negócio: banco (FireDAC/SQLite), cálculo, serviços, documento HTML, Pix (BR Code) e QR Code
  ui/        tema (cores, ícones, desenho GDI+) e componentes modernos (cards, botões, grade, inputs)
  dialogs/   janelas de cadastro, item e orçamento/pedido
  pages/     páginas do menu lateral (painel, calculadora, listas, configurações)
  forms/     janela principal e splash
  tests/     TestesNucleo.dpr – testes de console do cálculo e do banco
docs/        site de apresentação (GitHub Pages) e o pacote para download
```

### Publicar uma nova versão

1. Compile em **Release** (Project Manager › Build Configurations › Release, Shift+F9).
2. Renomeie `src/Win32/Release/uProjectEmissor3D.exe` para `Emissor3D.exe`, coloque junto com `distribuicao/LEIA-ME.txt` numa pasta `Emissor3D` e compacte como `Emissor3D-X.Y-windows.zip` em `docs/download/`.
3. Atualize o link, o tamanho e o SHA-256 (`Get-FileHash arquivo.zip`) em `docs/index.html` e faça o push: o GitHub Pages publica sozinho.

Toda a interface é construída em código (sem DFMs), com escala por DPI.

## Banco de dados

O banco SQLite fica em `%LOCALAPPDATA%\DBEmissor3D\banco.db` e é criado automaticamente. Bancos da versão anterior (v0.1) são migrados automaticamente para o esquema atual (versão 3), preservando clientes, produtos, pedidos e dados da empresa.

## Compilação

Abra `src/uProjectEmissor3D.dproj` no Delphi 12 e compile (Shift+F9). A edição Community não permite compilar pela linha de comando, então a compilação deve ser feita pela IDE. O executável é gerado em `src/Win32/Debug/`.

Requisitos: Delphi 12 (VCL, FireDAC com driver SQLite estático) e Windows 10/11 (ícones Segoe Fluent/MDL2).
