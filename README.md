# Extracao_de_dados_Protect4

Extração dos dados do painel **Protect4 — CONTRATO nº 44/2026 SEGEDAM** a partir do CA Service Desk Manager (SDM).

- Contratada: PROTECT4 SERVIÇOS EM TECNOLOGIA DA INFORMAÇÃO LTDA., CNPJ 06.266.214/0001-90.
- Processo: TC 010.381/2025-2.
- Licitação: Pregão Eletrônico nº 63/2026 (PNCP; 90063/2026 no Compras.gov.br), UASG 30001.
- Unidade gestora: Secretaria-Geral de Administração – Segedam.
- Unidade fiscalizadora: Setid.
- Vigência: 10/11/2026 a 09/11/2028.

> **Não confundir com a A2B.** O painel antes chamado "Protect4" no repositório `Extracao_de_dados_A2B` é o do contrato anterior, **CONTRATO nº 34/2020 SEGEDAM**, e passa a se chamar **A2B**. Os dois contratos são da mesma pessoa jurídica e usam o mesmo grupo operacional do SDM (`Fornecedores - A2B`, `0xCE4FDD26D5053545BF4A11332BB07485`), mas são painéis, ciclos e regras distintos. A separação entre eles é temporal (a partir de 25/11/2026). Ver [`docs/protect4-calculation.md`](docs/protect4-calculation.md), seção 3.

## Estrutura

| Caminho | Conteúdo |
|---|---|
| [`queries/consulta_protect4_faia_farc.sql`](queries/consulta_protect4_faia_farc.sql) | Apuração FAIA e FARC por chamado (página Apuração). Matriz de SLA da Tabela 1 e fatores da Tabela 2 do Anexo III do Edital, por Tipo + Prioridade. |
| [`queries/consulta_protect4_registrados_encerrados.sql`](queries/consulta_protect4_registrados_encerrados.sql) | População canônica de registrados e encerrados (Consolidado por Ciclo, Movimentação, Por Tipo, Por Categoria). |
| [`powerbi/`](powerbi/) | Consultas do Power BI (`.m`) geradas a partir do SQL, o guia [`powerbi-query.md`](powerbi/powerbi-query.md) e o HTML da página Documentação ([`documentacao-powerbi-protect4.html`](powerbi/documentacao-powerbi-protect4.html)). |
| [`docs/protect4-calculation.md`](docs/protect4-calculation.md) | Regras, fontes contratuais, links oficiais, matriz de SLA, colunas, comparação com a A2B, validações e pendências. |
| [`powerbi/FeriadosTCU.m`](powerbi/FeriadosTCU.m) | Calendário de feriados e pontos facultativos do TCU: cópia da consulta `FeriadosTCU` do PBIX (o mesmo calendário da A2B, Decision e Virtual TI, com uma cópia em cada PBIX). O `feriados.txt` antigo está em [`docs/historico/`](docs/historico/). |
| [`support/`](support/) | Consultas auxiliares, entre elas [`consulta_codigos_fornecedores.sql`](support/consulta_codigos_fornecedores.sql) (grupos de fornecedores e seus códigos no SDM). |
| [`tools/`](tools/) | `executar_consulta.ps1` (executa uma consulta com o calendário), `gerar_powerbi_m.ps1` (gera o `.m`), `verificar_feriados.ps1` (valida o calendário e os `.m`), `atualizar_calendario_sql.ps1` (copia o calendário para o bloco `CALENDARIO PADRAO` do SQL). |
| [`project-context/PROTECT4-HISTORICO-CONTEXTO-MESTRE.md`](project-context/PROTECT4-HISTORICO-CONTEXTO-MESTRE.md) | Histórico mestre do projeto. |

## Uso

```powershell
# Executar a consulta de referência (somente leitura) com o calendário
.\tools\executar_consulta.ps1 -Consulta .\queries\consulta_protect4_faia_farc.sql -Saida C:\temp\protect4_apuracao

# Gerar de novo a consulta do Power BI depois de alterar o SQL
.\tools\gerar_powerbi_m.ps1 -Consulta .\queries\consulta_protect4_faia_farc.sql -Saida .\powerbi\consulta_protect4_faia_farc_power_bi.m

# Conferir o calendário e se os .m estão em dia
.\tools\verificar_feriados.ps1
```

As consultas só leem o banco `mdb` e só criam tabelas temporárias (`#`).

## Ciclo

O ciclo vai do dia 25 às 00:00 (Brasília) até o dia 25 do mês seguinte às 00:00, exclusivo. A A2B usa 24 a 23. Nenhum ciclo anterior a 25/11/2026 é apresentado.

O contrato do chamado é definido pela **abertura original**: só entra chamado aberto a partir de 25/11/2026 00:00 (Brasília). Um chamado aberto antes, mesmo que encerrado ou transferido para o grupo depois, é do Contrato 34/2020 (A2B) e não aparece aqui ([`docs/protect4-calculation.md`](docs/protect4-calculation.md), seção 3).

## O que não vai para este repositório

Ficam fora (ver [`.gitignore`](.gitignore)):
- arquivos de painel (`.pbix`/`.pbip`);
- exportações e resultados do SDM (`.csv`, `.xlsx`);
- logs;
- credenciais;
- cópias locais dos documentos contratuais.

Os documentos oficiais são referenciados pelos links públicos, em [`docs/protect4-calculation.md`](docs/protect4-calculation.md), seção 2.

## Estado

As consultas foram validadas contra o SDM. O painel Power BI (sete páginas) e os frames do Figma foram construídos em 11/12/2026; o modelo e as páginas estão descritos em [`powerbi/powerbi-query.md`](powerbi/powerbi-query.md). Desde 15/12/2026 não há atualização incremental: cada atualização carrega todo o histórico desde 25/11/2026 (tabelas `Apuracao Historico` e `Volumetria Historico`, uma partição cada); o painel mostra só ciclos fechados, até 12, e o primeiro ciclo como "(parcial)" enquanto nenhum fechou ([`powerbi/powerbi-query.md`](powerbi/powerbi-query.md#carga-completa-e-ciclos-exibidos)). PBIP e PBIX ficam fora do Git. Pendências em [`docs/protect4-calculation.md`](docs/protect4-calculation.md), seção 14.
