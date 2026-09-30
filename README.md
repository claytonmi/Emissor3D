# Emissor3D

Aplicativo desktop em Delphi para apoiar a criação de orçamentos de peças produzidas por impressão 3D. A base atual reúne cadastros de clientes e produtos, configurações de custo e uma tela para montar pedidos com itens cadastrados ou descritos manualmente.

## Objetivo do projeto

A ideia aparente é permitir que uma pequena operação de impressão 3D registre clientes e produtos e estime o preço de um pedido com base em material, tempo de máquina e custos adicionais. A partir desse orçamento, o próximo passo natural seria emitir uma proposta ou documento para o cliente.

O projeto é voltado à organização de pedidos e à estimativa de preços para serviços de impressão 3D.

## Funcionalidades presentes no código

- Cadastro e pesquisa de clientes, incluindo telefone, CPF e endereço.
- Cadastro de dados da empresa e seleção de um arquivo de logotipo.
- Cadastro e pesquisa de produtos com peso, tempo estimado, tipo de filamento, margem e observações.
- Configuração de parâmetros usados na estimativa de custos: preço do filamento, custo por grama, energia, custo por hora de máquina, embalagem, acabamento, custos fixos e margens.
- Criação de um pedido associado a um cliente, com data, status e observação.
- Inclusão de itens associados a produtos cadastrados ou descritos manualmente.
- Armazenamento local em SQLite, com criação inicial das tabelas e alguns dados de estados brasileiros.
- Tela inicial (*splash*) e formulários VCL para navegação pelos cadastros.

## Tecnologias

- Delphi, aplicação VCL para Windows.
- FireDAC para acesso a dados.
- SQLite para persistência local.

## Banco de dados

Na inicialização, o aplicativo cria o banco caso ainda não exista e abre a conexão SQLite no caminho:

```text
%LOCALAPPDATA%\DBEmissor3D\banco.db
```

O esquema definido no código inclui tabelas para empresa, configuração, pedidos, itens, produtos, clientes, endereços, estados e versão do sistema. O SQLite é configurado para usar chaves estrangeiras, modo WAL e espera de até cinco segundos em bloqueios.
