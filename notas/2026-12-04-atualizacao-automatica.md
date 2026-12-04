# Atualização automática — desenho (aprovado em 04/12/2026)

## Por quê
Clientes leigos não devem precisar voltar ao site para atualizar. O app avisa, baixa e instala sozinho.

## Abordagens consideradas
1. **Instalador Inno Setup + `versao.json` no GitHub Pages** (escolhida): instala por usuário (sem admin),
   cria atalhos e desinstalador; atualização = rodar o novo setup em modo silencioso por cima.
2. Trocar o `.exe` portátil: simples, mas sem atalhos/desinstalador e não é "instalação".
3. API de Releases do GitHub: limite de 60 consultas/hora por IP e exige criar Release a cada versão.

## Como funciona
- `docs/versao.json` (servido pelo Pages): `versao`, `url`, `sha256`, `tamanho`, `data`, `novidades[]`.
- Ao abrir (após ~4 s, em segundo plano) o app consulta o JSON. Sem internet ou erro → silêncio.
- Versão maior que a do executável → aviso pequeno no canto inferior direito: "Versão X disponível" +
  novidades + [Atualizar] [Depois]. "Depois" esconde até a próxima abertura.
- [Atualizar] → download em segundo plano para `%TEMP%` com barra de progresso no próprio aviso.
- Fim do download → confere SHA-256; divergente → descarta e avisa. Correto → mensagem
  "O Emissor3D vai fechar para instalar a versão X e abrirá novamente" → roda
  `setup.exe /SILENT /SUPPRESSMSGBOXES /NORESTART /ATUALIZAR=1` e fecha o app.
- O setup espera o app fechar (mutex `Emissor3D.Instancia`), instala por cima e reabre o app
  (entrada `[Run]` condicionada a `/ATUALIZAR=1`).
- Configurações › Dados e backup: versão atual + botão "Verificar atualizações" (manual, com resposta).
- Variável de ambiente `EMISSOR3D_URL_ATUALIZACAO` substitui a URL (só para testes).

## Fora do escopo
- Assinatura de código (certificado pago) — avaliar depois.
- Atualização delta / rollback.

## Plano
1. `core/uAtualizacao.pas`: versão do executável, comparação, consulta, download com progresso, SHA-256, instalar.
2. `ui`: aviso (toast) no `TFrmPrincipal`; botão em Configurações.
3. Mutex de instância única no `.dpr`.
4. `instalador/Emissor3D.iss` + `instalador/publicar.ps1` (gera setup, hash, `versao.json`, atualiza site).
5. Versão 2.2, compilar Release, gerar setup.
6. Testar: instalar 2.2; servidor local com `versao.json` → 2.3 apontando para o setup; fluxo completo.
7. Site: botão de download → instalador; commit e publicação.
