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

## Modelo e páginas

Construído em 11/12/2026 numa cópia de trabalho local. PBIP e PBIX ficam fora do Git.

| Tabela | Origem | Observação |
|---|---|---|
| `Apuracao` | `consulta_protect4_faia_farc_power_bi.m` | 51 colunas da consulta e a coluna calculada `Status das Metas` |
| `Volumetria` | `consulta_protect4_registrados_encerrados_power_bi.m` | 24 colunas da consulta |
| `Ciclo` | consulta M sem fonte externa | os mesmos ciclos 25–24 das consultas (até 12, nunca antes de 25/11/2026); `Ciclo (seletor)` marca o ciclo em andamento com "(parcial)" |
| `Atualizacao` | data e hora da atualização, em Brasília | cartão "Última atualização" |
| `Documentacao` | `powerbi/documentacao-powerbi-protect4.html` | visual HTML Content da página Documentação |

- **Relacionamentos.** `Apuracao[Início do Ciclo]` e `Volumetria[Início do Ciclo]` → `Ciclo[Início do Ciclo]`, muitos-para-um, filtro num só sentido. Sem tabelas automáticas de data.
- **Seletor de ciclo.** Coluna `Ciclo[Ciclo (seletor)]`, ordenada por `Início do Ciclo` (mais recente primeiro) e sincronizada entre as páginas. Sem ciclo escolhido, as medidas e as tabelas mostram o ciclo mais recente carregado, que é o ciclo em andamento.
- **Medidas.**
  - `Analisados`.
  - `Excedidos FAIA`: chamados com `Primeiro Atendimento Excedido (s)` > 0.
  - `Excedidos FARC`: chamados com `Tempo Atendimento Excedido (s)` > 0.
  - `Total FAIA` e `Total FARC`.
  - `Registrados` e `Encerrados`.
  - `Transferidos para o grupo`: registrados com `Origem` = "Transferido para o grupo".
  - `Registrados no ciclo` e `Encerrados no ciclo`: as mesmas contagens, com 0 em vez de vazio, para os cartões.
  - `Mostrar na Apuração` e `Mostrar na Volumetria`: filtros das tabelas.
- **`Status das Metas`.** "Sem SLA contratual" se uma das metas for sem SLA; senão "Não Atende" se uma das metas não for atendida; "Atende" se as duas forem atendidas; "N/A" nos demais casos.

| Página | Conteúdo |
|---|---|
| Início | seis cartões com navegação e o cartão "Última atualização" |
| Apuração | seletores Ciclo, Categoria, Tipo, Severidade e Atende/Não Atende; cartões Analisados, Excedidos FAIA e Excedidos FARC; tabela única com as 34 colunas visíveis (`docs/protect4-calculation.md`, seção 9) |
| Visão Geral | cartões Registrados e Encerrados do ciclo; botões Gráfico/Tabela. O gráfico mostra todos os ciclos carregados e não é filtrado pelo seletor; a tabela lista os chamados do ciclo, uma linha por SDM e população |
| Movimentação | colunas por `Dia do Evento`: Registrados, Encerrados e Transferidos para o grupo |
| Por Tipo | colunas por `Tipo Chamado`: Registrados e Encerrados. Problema aparece quando houver |
| Por Categoria | barras horizontais por `Categoria`; botões Registrados/Encerrados, cada gráfico em ordem decrescente da sua métrica. Sem Top N; rolagem para listas longas. Em empate, a ordem entre categorias é a do Power BI |
| Documentação | o HTML de `powerbi/documentacao-powerbi-protect4.html` |

- **Fundos.** Exportações 4× dos frames da página Protect4 do Figma.
- **Navegação.** Botões transparentes por cima dos botões desenhados.
- **Marcadores.** "Visão Geral – Gráfico", "Visão Geral – Tabela", "Por Categoria – Registrados" e "Por Categoria – Encerrados". Cada um só mostra e oculta os visuais e botões da própria página, sem mudar a página nem os dados.

### Conferência (11/12/2026)

- **Primeira atualização.** Os números foram iguais aos das consultas executadas no SQL:
  - apuração com 73 linhas e 73 SDM;
  - volumetria com 105 registrados e 73 encerrados;
  - FAIA total 1,13; Excedidos FAIA 3 e Excedidos FARC 1;
  - nenhuma abertura antes de 25/11/2026.
- **Segunda atualização, no mesmo dia.** Apuração com 76 linhas; volumetria com 106 registrados e 76 encerrados, por causa dos chamados encerrados no intervalo. Os encerrados continuam iguais à apuração.
- **Consultas nativas.** Foram aprovadas só depois de conferido que o texto era idêntico ao dos `.m`.
- **Marcadores.** Aplicados pelo painel de marcadores do Desktop, no modo de exibição. Os visuais e os botões trocaram como esperado: em Por Categoria, nos dois sentidos; em Visão Geral, de Gráfico para Tabela.
- **Não testado.** O clique nos botões, que no Desktop exige Ctrl+clique, não foi testado porque a janela não pôde receber entrada de mouse e teclado. A ligação de cada botão ao seu marcador e à sua página foi conferida nos arquivos do projeto. Nada foi publicado no serviço.

- **Botão de limpar filtros.** Variante **Estilo=Circular** do componente `Botão Limpar filtro` do Figma (`151:1119`): círculo 24 × 24, borda `#DCDCDC`, só o ícone de funil com X, sem texto visível, no canto direito da linha do título do bloco Filtros. No Power BI, botão transparente 24 × 24 por cima do desenho, com a ação nativa "Limpar todas as segmentações" e a dica "Limpar todas as segmentações de dados nesta página".
