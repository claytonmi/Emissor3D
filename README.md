# Emissor3D

Sistema desktop (Delphi VCL) para quem vende peças impressas em 3D: calcula o preço justo de cada peça, emite orçamentos profissionais em PDF, envia pelo WhatsApp e acompanha pedidos até a entrega e o recebimento.

**Site e download:** https://claytonmi.github.io/Emissor3D/ · [baixar o instalador para Windows](https://claytonmi.github.io/Emissor3D/#download)

![Painel do Emissor3D](docs/assets/tela-painel.jpg)

## Download

Baixe o instalador `Emissor3D-Setup-X.Y.exe` no site e clique em *Instalar*. Ele instala só para o usuário atual (`%LOCALAPPDATA%\Programs\Emissor3D`), sem pedir administrador, e cria o atalho no menu Iniciar. Requer Windows 10 ou 11. Os dados ficam em `%LOCALAPPDATA%\DBEmissor3D` e não são tocados pelo instalador nem pela desinstalação.

### Atualização automática

Alguns segundos depois de abrir, o app consulta `https://claytonmi.github.io/Emissor3D/versao.json`. Se houver versão mais nova, aparece um aviso no canto da tela; em *Atualizar agora* ele baixa o instalador em segundo plano, confere o SHA-256, fecha, instala por cima em modo silencioso e abre de novo. Também há o botão *Verificar atualizações* em *Configurações › Dados e backup*. Sem internet, nada acontece.

Para testar com outro servidor, defina a variável de ambiente `EMISSOR3D_URL_ATUALIZACAO` com o endereço de um `versao.json` (o `url` do instalador precisa ser https).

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
docs/        site de apresentação (GitHub Pages), instalador para download e versao.json
instalador/  script do Inno Setup (Emissor3D.iss) e publicar.ps1
```

### Publicar uma nova versão

Requer o [Inno Setup 6](https://jrsoftware.org/isdl.php).

1. Aumente a versão em *Project › Options › Version Info* (ex.: 2.3.0.0) e em `VERSAO_SISTEMA` (`core/uBanco.pas`).
2. Compile em **Release** (Shift+F9).
3. Rode `.\instalador\publicar.ps1 -Versao 2.3 -Novidades "Novidade 1", "Novidade 2"`. Ele gera o instalador em `saida/`, copia para `docs/download/`, escreve `docs/versao.json` (versão, link, SHA-256, novidades) e atualiza versão, tamanho e hash no site.
4. Faça commit e push na `main`. Em 1–2 minutos o GitHub Pages publica e todos os usuários recebem o aviso de atualização.

Toda a interface é construída em código (sem DFMs), com escala por DPI.

## Banco de dados

O banco SQLite fica em `%LOCALAPPDATA%\DBEmissor3D\banco.db` e é criado automaticamente. Bancos da versão anterior (v0.1) são migrados automaticamente para o esquema atual (versão 3), preservando clientes, produtos, pedidos e dados da empresa.

## Compilação

Abra `src/uProjectEmissor3D.dproj` no Delphi 12 e compile (Shift+F9). A edição Community não permite compilar pela linha de comando, então a compilação deve ser feita pela IDE. O executável é gerado em `src/Win32/Debug/`.

Requisitos: Delphi 12 (VCL, FireDAC com driver SQLite estático) e Windows 10/11 (ícones Segoe Fluent/MDL2).
