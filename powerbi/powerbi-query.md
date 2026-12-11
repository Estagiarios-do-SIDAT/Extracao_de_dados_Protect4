# Power BI — Protect4

## Consultas

| Consulta do Power BI | SQL-fonte | Uso |
|---|---|---|
| `consulta_protect4_faia_farc_power_bi.m` | `queries/consulta_protect4_faia_farc.sql` | tabela da página Apuração |
| `consulta_protect4_registrados_encerrados_power_bi.m` | `queries/consulta_protect4_registrados_encerrados.sql` | Visão Geral, Movimentação, Por Tipo, Por Categoria |

Os `.m` são gerados por `tools/gerar_powerbi_m.ps1` e não devem ser editados à mão.

- **Calendário.** Cada `.m` lê o calendário `feriados.txt` no SharePoint, a mesma configuração `SharePointFeriadosLink` dos outros painéis, e o envia ao SQL como `@Feriados`.
- **Período.** Só o bloco de período muda em relação à consulta de referência: até 12 ciclos 25–24, incluindo o ciclo em andamento, nunca antes de 25/11/2026. Nas duas consultas, só entra chamado com abertura original (`open_date`) a partir de 25/11/2026 00:00 (Brasília); o corte fica fora do bloco de período e vale igual na referência e no Power BI. Para mudar a quantidade de ciclos, altere `@QuantidadeCiclos` no SQL-fonte e gere o `.m` de novo.
- **Competência.** As duas consultas trazem `Competência`, `Competência (mês)` e `Situação da Competência` (mês-calendário do contrato). É uma visão separada do seletor de ciclo 25–24: só uma competência `Completa` tem o total do mês, e nenhuma das duas é valor de faturamento (`docs/protect4-calculation.md`, seção 4).
- **Consulta nativa.** A primeira atualização pede a aprovação da consulta nativa. Aprove só se o texto for idêntico ao do `.m` do repositório.

## Modelo e páginas (planejado; ainda não construído)

| Página (frame) | Referência visual | Dados |
|---|---|---|
| Início | Início da Virtual TI/Decision | identificação do contrato |
| Apuração | Apuração da Decision (tabela única) | apuração; colunas em `docs/protect4-calculation.md`, seção 9 |
| Visão Geral | Visão Geral do COI | volumetria (registrados × encerrados por ciclo) |
| Movimentação | Movimentação do COI | volumetria por `Dia do Evento`; `Chamados` × `Transferências para o grupo no período` |
| Por Tipo | Por Tipo do COI | volumetria por `Tipo Chamado` (inclui Problema) |
| Documentação | Documentação dos painéis de fornecedor | links e regras (`docs/protect4-calculation.md`, seções 1 e 2) |
| Por Categoria | nova; barras horizontais | volumetria por `Categoria`, alternando Registrados/Encerrados |

- **Seletor de ciclo.** Mesmo padrão da A2B, sobre a coluna `Ciclo`, ordenada por `Início do Ciclo`. As duas consultas trazem as duas colunas, que devem ser ligadas a uma única dimensão de ciclo.
- **Por Categoria.** Uma medida por população (`Registrados` = contagem de `SDM` com `População` = "Registrado"; `Encerrados`, idem), alternada pelos botões e com ordenação decrescente própria de cada métrica. Empate desempatado por `Categoria`. Sem Top N; rolagem para listas longas.
- **Botão de limpar filtros.** Variante **Estilo=Circular** do componente `Botão Limpar filtro` do Figma (`151:1119`): círculo 24 × 24, borda `#DCDCDC`, só o ícone de funil com X, sem texto visível, no canto direito da linha do título do bloco Filtros. No Power BI, botão transparente 24 × 24 por cima do desenho, com a ação nativa "Limpar todas as segmentações" e a dica "Limpar todas as segmentações de dados nesta página".
