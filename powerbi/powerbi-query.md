# Power BI — Protect4

## Consultas

| Consulta do Power BI | SQL-fonte | Uso |
|---|---|---|
| `consulta_protect4_faia_farc_power_bi.m` | `queries/consulta_protect4_faia_farc.sql` | tabela da página Apuração |
| `consulta_protect4_registrados_encerrados_power_bi.m` | `queries/consulta_protect4_registrados_encerrados.sql` | Visão Geral, Movimentação, Por Tipo, Por Categoria |

Os `.m` são gerados por `tools/gerar_powerbi_m.ps1` e não devem ser editados à mão.

- **Calendário.** Cada `.m` lê o calendário `feriados.txt` no SharePoint, a mesma configuração `SharePointFeriadosLink` dos outros painéis, e o envia ao SQL como `@Feriados`.
- **Período.** Só o bloco de período muda em relação à consulta de referência. Desde 14/12/2026 (versão 4 do PBIX), o Power BI carrega **todos os ciclos 25–24 desde 25/11/2026** até o ciclo em andamento, sem limite móvel: é o histórico físico, guardado nas tabelas ocultas `Apuracao Particionada` e `Volumetria Particionada`. O painel **mostra** até 12 ciclos, incluindo o em andamento: essa janela lógica vem da tabela `Ciclo` (`QuantidadeCiclos = 12` no M dela) e é aplicada nas tabelas calculadas `Apuracao` e `Volumetria` (seção "Histórico físico e janela de 12 ciclos"). Nas duas consultas, só entra chamado com abertura original (`open_date`) a partir de 25/11/2026 00:00 (Brasília); o corte fica fora do bloco de período e vale igual na referência e no Power BI.
- **Competência.** As duas consultas trazem `Competência`, `Competência (mês)` e `Situação da Competência` (mês-calendário do contrato). É uma visão separada do seletor de ciclo 25–24: só uma competência `Completa` tem o total do mês, e nenhuma das duas é valor de faturamento (`docs/protect4-calculation.md`, seção 4).
- **Consulta nativa.** A primeira atualização pede a aprovação da consulta nativa. Aprove só se o texto for idêntico ao do `.m` do repositório.

## Atualização incremental

A política vale para as tabelas físicas ocultas `Apuracao Particionada` e `Volumetria Particionada`, que guardam o histórico. `Apuracao` e `Volumetria`, usadas pelo painel, são tabelas calculadas sobre elas (seção seguinte). `Ciclo`, `Atualizacao` e `Documentacao` são pequenas e continuam com carga completa.

| | `Apuracao Particionada` | `Volumetria Particionada` |
|---|---|---|
| Coluna da partição | `Início do Ciclo` | `Início do Ciclo` |
| Data que define o ciclo da linha | encerramento total do chamado (`close_date`) | data do evento: registro (abertura no grupo ou primeira entrada) ou encerramento |
| Granularidade | mês: cada partição tem um ciclo 25–24 inteiro, o que começa no dia 25 daquele mês | igual |
| Arquivar | 60 meses | 60 meses |
| Atualizar | 3 meses | 3 meses |
| Detectar alterações | não | não |

- **Parâmetros.**
  - `RangeStart` e `RangeEnd`, tipo Data/Hora, em horário de Brasília, com intervalo semiaberto [RangeStart, RangeEnd).
  - No Desktop, valem 01/01/2020 e 01/01/2100, isto é, todo o histórico desde 25/11/2026.
  - Crie os dois em Gerenciar Parâmetros antes de colar o `.m`.
- **Como o filtro chega ao SQL Server.**
  - A consulta é nativa, com tabelas temporárias, e não dobra (`EnableFolding = false`). Por isso o `.m` passa `RangeStart` e `RangeEnd` como parâmetros de `Value.NativeQuery`, e eles chegam ao SQL Server como `@RangeStart` e `@RangeEnd`.
  - O bloco de período do Power BI converte cada parâmetro no primeiro dia 25, 00:00, igual ou posterior a ele (`@ParticaoInicio` e `@ParticaoFim`), e com isso restringe `@DataInicio` e `@DataFim`.
  - A conversão de Brasília para o epoch UTC do SDM continua no SQL (+3 h), como antes.
  - Depois, o `.m` filtra de novo `Início do Ciclo` no mesmo intervalo, para que nenhuma linha caia em duas partições.
  - A linha `-- COLUNA DA PARTICAO:` do SQL-fonte indica ao gerador a coluna desse filtro.
- **O que a partição não muda.**
  - O corte contratual pela abertura original (25/11/2026) continua valendo; a partição só restringe.
  - O período carregado começa em 25/11/2026. Uma partição anterior volta vazia, sem erro.
  - O histórico anterior à partição continua sendo lido: a linha do tempo de posse, a primeira entrada no grupo e as reentradas vêm do `act_log` desde a abertura do chamado.
  - Nas tabelas físicas, `Situação da Competência` e `Transferências para o grupo no período` usam o período carregado (`@JanelaInicio` e `@JanelaFim`), não a partição. Dão o mesmo valor na carga completa e na partição. O painel não usa esses valores: as tabelas calculadas recalculam as duas colunas e `Situação do Ciclo` com a janela de 12 ciclos.
- **Linhas que mudam depois de arquivadas.** O SQL só roda de novo nas três partições mais recentes. Numa partição arquivada:
  - `Status`, `Grupo Atual` e a lista `Entradas no grupo (dias)` ficam como estavam na última atualização daquela partição. `Situação do Ciclo`, `Situação da Competência` e `Transferências para o grupo no período` são recalculadas a cada atualização nas tabelas calculadas, então não ficam velhas, mas a contagem de transferências usa a lista guardada;
  - um chamado reaberto e encerrado de novo em ciclo posterior ganha uma linha no ciclo novo e mantém a linha antiga no ciclo arquivado. Na carga completa, só a nova aparece.
  - Para corrigir, faça uma atualização completa periódica, por exemplo depois de cada ciclo fechado, com a política desativada no ponto de extremidade XMLA, ou publique de novo. A conferência "Sem duplicidade" (página Documentação, item 7) aponta o caso.
- **Do dia 25 ao fim do mês.** Com o histórico físico, não existe mais "13º ciclo" carregado a mais: a tabela física tem todos os ciclos, e as tabelas calculadas têm só os ciclos da tabela `Ciclo`. O filtro de visual do gráfico da Visão Geral (`Ciclo (seletor)` não vazio) continua, sem efeito.
- **Fuso horário do serviço.** A janela de 12 ciclos é calculada no M da tabela `Ciclo` e o período físico no SQL, os dois em horário de Brasília, sem depender do relógio do serviço. O relógio do serviço só decide quando a política cria a partição de um mês novo e quando descarta a mais antiga: em UTC, isso acontece às 21h do último dia do mês em Brasília. Como a partição de um mês só recebe o ciclo que começa no dia 25 dele, a partição nova nasce vazia, e a retenção de 60 meses deixa folga de anos para o descarte. Mesmo assim, recomenda-se configurar o fuso (UTC−03:00) Brasília na atualização agendada, como nos outros painéis.

### Histórico físico e janela de 12 ciclos

Três coisas diferentes, que não se confundem:

| | O que é | Onde |
|---|---|---|
| Retenção física | quantos ciclos ficam guardados no modelo | política das tabelas `Apuracao Particionada` e `Volumetria Particionada`: 60 meses arquivados, 3 atualizados |
| Janela lógica | quais ciclos o painel mostra: até 12, contando o em andamento, nunca antes de 25/11/2026 | tabela `Ciclo` (M), aplicada nas tabelas calculadas `Apuracao` e `Volumetria` |
| Competência financeira | mês-calendário do faturamento (`Competência`, `Situação da Competência`) | colunas das duas tabelas; não muda a janela nem o ciclo |

- **Tabelas calculadas.** `Apuracao` e `Volumetria` mantêm os nomes, as colunas, as medidas, o relacionamento com `Ciclo` e os visuais da versão 3. Cada uma é `SELECTCOLUMNS(FILTER(tabela física, Início do Ciclo entre o primeiro e o último ciclo de Ciclo))`. Todas as páginas, medidas, cartões, tabelas e exportações de visuais usam só elas; o histórico adicional não entra em nenhum número do painel.
- **Colunas recalculadas.** Três colunas dependem da janela ou de hoje e são recalculadas com a mesma regra do SQL, usando a janela da tabela `Ciclo` e o hoje (Brasília) da tabela `Atualizacao`:
  - `Situação do Ciclo`: "Em andamento" se o fim do ciclo for depois de hoje;
  - `Situação da Competência`: "Parcial: apuração começa em 25/11/2026", "Parcial: início fora do período carregado" (competência que começa antes do primeiro ciclo mostrado), "Em andamento", "Parcial: fim fora do período carregado" ou "Completa";
  - `Transferências para o grupo no período` (Volumetria): conta as entradas no grupo dentro da janela, a partir da coluna auxiliar `Entradas no grupo (dias)` (dias das entradas, AAAAMMDD, separados por `|`), que só existe na tabela física.
- **Quanto tempo o histórico fica.** A política guarda 60 meses a partir do mês da atualização. A partição de novembro de 2026, que tem o primeiro ciclo, fica guardada até as atualizações de novembro de 2031.
  - Vigência conhecida: 10/11/2026 a 09/11/2028, isto é, 24 ciclos, o último de 25/10/2028 a 24/11/2028. Com 24 meses de retenção, o primeiro ciclo sairia em dezembro de 2028, poucas semanas depois do fim da vigência; por isso não foram escolhidos 24.
  - 60 meses cobrem a vigência, prorrogações até cinco anos de contrato (até novembro de 2031) e a folga de fuso e calendário.
- **Ampliação antes de expirar.** Uma política móvel finita não guarda para sempre. Se o contrato for prorrogado além de novembro de 2031, ou se a auditoria pedir mais tempo, **antes de dezembro de 2031**:
  - aumentar `rollingWindowPeriods` das duas tabelas físicas (Desktop: Atualização incremental; ou TMSL/Tabular Editor no endpoint XMLA);
  - no Pro, republicar recarrega tudo do SDM; com Premium/PPU, alterar a política e atualizar com `applyRefreshPolicy` cria as partições novas sem perder as que existem.
  - Partição já descartada só volta com uma carga do SDM, que devolve o estado atual dos chamados, não o de quando foram apurados.
  - Nada disso está automatizado nem configurado no serviço; o lembrete é deste documento.
- **Fim do contrato.** Ao fim da vigência (e das prorrogações), congelar como foi feito com a A2B: janela fixa no SQL, versão com fotografia dos valores (dados gravados no PBIX, sem fonte), cópia somente leitura com hash e commit separado. A partir daí o histórico não depende da política.
- **Histórico integral para auditoria.** A navegação do painel não muda. Para ver todos os ciclos guardados:
  - Desktop: Exibição de consulta DAX (ou o endpoint XMLA, com Premium/PPU, por exemplo pelo Excel ou SSMS), `EVALUATE 'Apuracao Particionada'` ou `EVALUATE 'Volumetria Particionada'`, filtrando `Início do Ciclo`. Nessas tabelas, as três colunas recalculadas valem para o período inteiro carregado, não para a janela de 12 ciclos;
  - SQL: a consulta de referência (`queries/`), com `@DataInicio` e `@DataFim` digitados, executada por `tools/executar_consulta.ps1`. Ela relê o SDM no estado atual.

### Pertencimento contratual e janela de exibição

Duas regras separadas, que não se misturam:

| | Data usada | Regra | Decide |
|---|---|---|---|
| Pertencimento ao contrato | abertura original do chamado no SDM (`open_date`) | a partir de 25/11/2026 00:00 (Brasília): Contrato n° 44/2026, Protect4. Antes: Contrato n° 34/2020, A2B | se o chamado existe no painel |
| Janela de exibição | ciclo 25–24 da data de referência: encerramento total (Apuração) ou data do evento (Volumetria) | do ciclo `25/11/2026 a 24/12/2026` até o ciclo em andamento, no máximo 12 | em que ciclo o chamado aparece |
| Competência | mês-calendário | novembro de 2026 é parcial (só 25 a 30/11) | visão financeira, separada do ciclo |

- **Mês anterior.** O primeiro ciclo começa em 25/11/2026, no mês anterior ao primeiro mês inteiro do contrato (dezembro). Por isso a janela de exibição já traz novembro, para compor o ciclo 25/11 a 24/12 inteiro. Isso não traz chamado do contrato antigo: a regra de pertencimento é aplicada antes, pela abertura original.
- **Histórico de posse.** Para os chamados da Protect4, o `act_log` é lido desde a abertura do chamado (entrada no grupo, transferências, posse). Isso não muda o pertencimento.
- **Chamado aberto antes de 25/11/2026 e tratado depois** (encerrado ou transferido ao grupo depois do corte): é da A2B, nunca da Protect4. A A2B mostra esses chamados se forem encerrados até 23/12/2026, no último ciclo da janela de 1 ano e 1 mês dela (`Extracao_de_dados_A2B`, `powerbi/powerbi-query.md`, seção 5). Exemplo: o SDM 1746333, aberto em 10/11/2026 e transferido ao grupo em 25/11/2026.
- **Sem sobreposição.** Conferido em 14/12/2026: nenhum SDM em comum entre a A2B (2.479 chamados) e a Protect4 (91 na apuração e 127 na volumetria).
- **Ciclos.** Protect4: do dia 25 ao dia 24 do mês seguinte (25/11 a 24/12, 25/12 a 24/01, ...). A2B: do dia 24 ao dia 23. Convenções confirmadas pelo usuário em 14/12/2026.

### Reconciliação e atualização completa

- **Por que é preciso.** Uma partição arquivada não é lida de novo. O SDM pode mudar depois:
  - reabertura;
  - encerramento retroativo;
  - troca de grupo;
  - correção de log;
  - pesquisa respondida tarde;
  - exclusão.

  Quando isso acontece, a partição fica diferente de uma carga completa.
  - Contar SDM distintos (`DISTINCTCOUNT`) só acha a duplicidade. Não acha valor alterado, linha excluída nem linha que mudou de ciclo.
  - A detecção de alterações da política (`detectDataChanges`) relê uma partição quando muda o maior valor de uma coluna de data dela.
    - Ela não vê linhas excluídas.
    - Não vê a linha que saiu da partição: a linha some da consulta da partição antiga, cujo maior valor não muda.
    - As consultas também não devolvem uma coluna de última alteração. `call_req.last_mod_dt` existiria, mas não cobre as colunas que vêm do `act_log` e de outras tabelas.

    Por isso continua desligada.
- **Script.** `tools/reconciliar_particoes.ps1` compara, mês a mês, o que o SQL devolve hoje com o que está guardado no modelo.
  - Fonte: roda a consulta do `.m` com `@RangeStart`/`@RangeEnd` do mês, só leitura.
  - Destino: lê as linhas do mesmo mês na tabela, pelo endpoint XMLA.
  - Compara todas as colunas em comum, sem diferenciar maiúsculas nem espaço final, como o VertiPaq guarda.
  - Lista os meses divergentes e imprime o comando TMSL para atualizar só essas partições. O script não executa o comando.
  - Com `-Detalhe`, mostra até três linhas de cada lado.

  ```powershell
  .\tools\reconciliar_particoes.ps1 -ArquivoM .\powerbi\consulta_protect4_faia_farc_power_bi.m `
      -Xmla <endpoint> -Tabela 'Apuracao Particionada' -ColunaParticao 'Início do Ciclo' -Meses 2026-11,2026-12
  ```

  Desde a versão 4, a reconciliação é feita nas tabelas físicas (`Apuracao Particionada`, `Volumetria Particionada`). Depois de atualizar partições pelo XMLA, rode `{"refresh":{"type":"calculate",...}}` para recalcular as tabelas `Apuracao` e `Volumetria`, como o script lembra no fim.
- **Rotina recomendada.**
  - Depois de cada ciclo fechado, rodar a reconciliação nos meses guardados (pelo menos os 12 que o painel mostra) e atualizar as partições divergentes.
  - Ou fazer uma atualização completa.
  - O agendamento não foi configurado: depende da publicação, que não foi feita.
- **Licença e serviço.**
  - Premium, PPU ou Fabric: o endpoint XMLA de leitura e gravação permite ler as partições e atualizar uma partição ou o modelo inteiro com `applyRefreshPolicy: false`.
  - Pro: não há endpoint XMLA. A reconciliação só pode ler o modelo no Desktop. A correção é publicar de novo e atualizar, o que recria todas as partições, ou seja, uma carga completa.
  - Nos dois casos, o SQL Server `bdados-14r` exige gateway de dados local com credencial de leitura. O arquivo de feriados no SharePoint usa a credencial de nuvem.
  - Publicação, gateway e agendamento são um roteiro pendente: nada foi publicado.

### Conferência da atualização incremental (11/12/2026)

- **SQL, somente leitura.**
  - Consulta de referência dividida em quatro partições pela data do evento: a união foi igual à carga completa em todas as colunas (apuração 78 linhas, volumetria 184), sem linha fora da própria partição.
  - Partição sem dados (outubro de 2026): voltou vazia, com as mesmas colunas.
  - Variante do Power BI com `@RangeStart`/`@RangeEnd`:
    - [01/01/2020, 01/01/2100) e novembro de 2026 iguais à carga completa;
    - outubro e dezembro de 2026 vazias;
    - bordas conferidas: o intervalo que começa em 25/11 00:00 traz o ciclo de 25/11, e o que começa em 26/11 00:00 não traz;
    - conversão para o dia 25 conferida em nove valores (por exemplo, 25/11 00:00:00 → 25/11 e 25/11 00:00:01 → 25/12).
  - Teste com vários ciclos, numa cópia de teste com o corte em 25/08/2026, só para exercitar a partição: cada mês trouxe exatamente um ciclo, e a união foi igual à carga completa (707 linhas na apuração e 1 463 na volumetria).
  - A consulta de referência continuou idêntica, byte a byte, à versão anterior.
- **Desktop.**
  - O modelo com os parâmetros e a política abriu e atualizou com 78 e 184 linhas, os mesmos números do SQL no mesmo momento.
  - As consultas nativas foram aprovadas só com texto idêntico ao dos `.m`.
- **Não testado.**
  - A criação das partições pela política. No Desktop, aplicar a política pelo ponto XMLA local falha ("Número não-negativo necessário. Nome do parâmetro: length") quando a partição usa uma fonte com credencial.
  - Uma tabela de teste sem fonte externa gerou as partições mensais, e cada linha caiu numa só.
  - A política só roda no serviço, que não foi usado: nada foi publicado.

## Modelo e páginas

Construído em 11/12/2026 numa cópia de trabalho local. PBIP e PBIX ficam fora do Git.

| Tabela | Origem | Observação |
|---|---|---|
| `Apuracao` | tabela calculada sobre `Apuracao Particionada` (desde a versão 4) | 51 colunas, as mesmas da consulta, nos ciclos da tabela `Ciclo`, e a coluna calculada `Status das Metas` |
| `Volumetria` | tabela calculada sobre `Volumetria Particionada` (desde a versão 4) | 24 colunas, as mesmas da consulta, nos ciclos da tabela `Ciclo` |
| `Apuracao Particionada` (oculta) | `consulta_protect4_faia_farc_power_bi.m` | histórico desde 25/11/2026, com a política de atualização incremental |
| `Volumetria Particionada` (oculta) | `consulta_protect4_registrados_encerrados_power_bi.m` | idem, mais a coluna auxiliar `Entradas no grupo (dias)` |
| `Ciclo` | consulta M sem fonte externa | os mesmos ciclos 25–24 das consultas (até 12, nunca antes de 25/11/2026); `Ciclo (seletor)` marca o ciclo em andamento com "(parcial)" |
| `Atualizacao` | data e hora da atualização, em Brasília | cartão "Última atualização" |
| `Documentacao` | `powerbi/documentacao-powerbi-protect4.html` | visual HTML Content da página Documentação |
| `RangeStart`, `RangeEnd` | parâmetros Data/Hora | atualização incremental das tabelas físicas (seção anterior) |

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
- **Bloco do filtro de ciclo (14/12/2026).**
  - Páginas: Visão Geral, Movimentação, Por Tipo e Por Categoria, as quatro com o bloco "Filtro Ciclo" herdado do COI. A Apuração não tem esse bloco e não mudou.
  - **Versão 3 (errada):** o frame "Filtro Ciclo" do Figma foi alargado de 317 para 421 e só o círculo foi movido (x 1124 → 1228). O bloco ficou esticado.
  - **Versão 5 (correção):** o bloco inteiro foi **movido**, sem mudar de tamanho. No Figma, o frame voltou à largura original de 317 × 65 e passou de x = 846 para x = 950 (+104), com o mesmo padding (14/9), o mesmo espaçamento e o mesmo estilo; a caixa do ciclo e o círculo vão junto (+104). No Power BI, a segmentação de ciclo passou de x = 856 para x = 960, com a mesma largura (259) e altura (32); o botão transparente 24 × 24 fica em x = 1228 (o v2 tinha 1124: também +104), com o mesmo ID, a mesma ação e a mesma dica.
  - A borda direita do cartão fica em 1267, a mesma do cartão do COI (x 846 + largura 421); a borda direita do círculo, em 1252, a mesma do botão do COI.
  - Fundos: exportados de novo do Figma (4×). Fora da área do bloco, cada fundo é idêntico, pixel a pixel, ao da versão 2; dentro dela, o bloco é o da versão 2 deslocado 104 pontos (um pixel de antialiasing difere em 9 de 255).
  - **Versão 6 (divisor):** entre a caixa do ciclo e o círculo entrou a barra vertical do COI: retângulo 1 × 40, cor `#E3E4E7`, opacidade 100%, centrado na altura do cartão (y 12,5 no cartão, 78,5 a 118,5 na página), como o `Divisor` do componente `COI/Filtro Mês-Ano`. O cartão continua 317 × 65 em x = 950; a caixa do ciclo (x 965, largura 249) e o círculo (x 1228, 24 × 24, circular) não se moveram.
    - **Diferença em relação ao COI, por falta de espaço:** no COI há 14 pontos de cada lado da barra. No cartão da Protect4, sem alargar o cartão nem estreitar a caixa do ciclo, o vão entre a caixa e o círculo é de 14 pontos; a barra ficou no meio dele (x 1220,5 na página), com 6,5 pontos de cada lado. Espessura, altura, cor e opacidade são as do COI.
    - No Power BI a barra faz parte do fundo; a segmentação (x 960 a 1219) e o botão (x 1228) não a cobrem. Nenhum visual, ação, indicador ou filtro mudou.
  - Conferido por coordenadas, pelos fundos (a versão 6 difere da 5 só nos 640 pixels da barra, 1 × 40 pontos a 4×) e por captura de tela do Desktop. O clique está pendente de validação manual pelo usuário.

### Conferência da versão 3 (14/12/2026)

- PBIX `painel-protect4-contrato-44-2026-v3-incremental.pbix`, fora do Git, construído de uma cópia do v2 com os fundos e os botões novos.
- **Atualização no Desktop**, com a política desativada no comando:
  - `Apuracao` com 91 linhas e `Volumetria` com 217;
  - as duas iguais, linha a linha e em todas as colunas, às consultas executadas no SQL logo em seguida.
  - As consultas nativas não pediram aprovação de novo: o Desktop guarda a aprovação de texto idêntico, já conferido no v2.
- **Reconciliação**, nos meses 10/2026, 11/2026 e 12/2026:
  - as duas tabelas deram "igual";
  - um teste de controle, com a tabela trocada de propósito, deu "DIVERGENTE" e imprimiu o comando TMSL.
- **Script nos outros painéis.** Também conferido, sem divergência:
  - em cinco das seis tabelas do COI (`-ArquivoSql`): Encerrados, Satisfação, Diária, por Hora e por Membro. Registrados não foi rodada;
  - na tabela física da Decision (`Consulta Particionada`).
- **Não testado:** a política no serviço, o agendamento e o clique dos botões.

### Conferência da versão 4 (14/12/2026)

- PBIX `painel-protect4-contrato-44-2026-v4-historico.pbix`, fora do Git: tabelas físicas com retenção de 60 meses e tabelas calculadas com a janela de 12 ciclos. Página e visuais iguais aos da versão 3.
- **SQL de armazenamento × SQL antigo de 12 ciclos**, com os dados reais (um ciclo): Apuração 91 e Volumetria 218 linhas, iguais em todas as colunas; a coluna nova `Entradas no grupo (dias)` tem tantos dias quanto `Transferências para o grupo no período`.
- **Cópias de teste, fora do modelo final**, com o início da apuração simulado em 25/11/2024 (cerca de 25 ciclos de dados reais) e "hoje" simulado:

| Cenário | Hoje (Brasília) | Apuração: janela lógica × SQL de 12 ciclos | Volumetria |
|---|---|---|---|
| A | 24/11/2025 23:59 (véspera do aniversário do 1º ciclo) | 2.286 linhas, iguais | não rodado (cerca de 9 minutos por consulta; A e B diferem em um segundo, coberto pela Apuração) |
| B | 25/11/2025 00:00 (aniversário, virada 24/25) | 2.316 linhas, iguais | 4.732 linhas, iguais |
| C | 01/12/2025 (virada do mês de faturamento) | 2.316 linhas, iguais | 4.732 linhas, iguais |
| D | 14/12/2026 (hoje real) | 2.453 linhas, iguais | 4.930 linhas; 4.929 iguais; o SDM 1727318 difere só em `Status`, alterado no SDM às 16:27:42 de 14/12/2026, entre as duas execuções (16:19 e 16:54) |

  - A janela lógica de cada cenário foi aplicada sobre a tabela física completa pela mesma regra do DAX.
  - União das partições (ano, trimestres, meses e partição futura vazia) = carga completa: Apuração 4.933 linhas, Volumetria 10.032, 25 ciclos, sem linha repetida.
  - Desktop, cenário B (atualização de 1.178 s): `Ciclo` com 12 ciclos (25/12/2024 a 25/11/2025); `Apuracao Particionada` 2.480 linhas e 13 ciclos; `Apuracao` 2.316 linhas, igual ao SQL de 12 ciclos nas 51 colunas; `Volumetria Particionada` 5.102; `Volumetria` 4.732, igual nas 24 colunas.
  - Fuso: os cenários A e B diferem por um segundo em UTC (02:59:59 e 03:00:00 de 25/11/2025), que em Brasília é a virada de 24 para 25.
- **Modelo final** (sem dado simulado; atualização de 183 s; consultas nativas aprovadas só depois de conferidas idênticas ao `.m`): `Apuracao` 91 e `Volumetria` 218, iguais ao SQL de 12 ciclos; tabelas físicas iguais ao SQL de armazenamento (51 e 25 colunas). Medidas: Analisados 91, Excedidos FAIA 3, Excedidos FARC 1, Total FAIA 1,13, Total FARC 0,15, Registrados 127, Encerrados 91, Transferidos 58. Reconciliação das tabelas físicas, 10/2026 a 12/2026: igual.

### Conferência da versão 5 (14/12/2026)

- PBIX `painel-protect4-contrato-44-2026-v5-bloco-filtro.pbix`, fora do Git, construído de uma cópia do projeto da versão 4. Mudam só os quatro fundos e a posição `x` das quatro segmentações de ciclo (856 → 960); modelo, medidas, consultas, botões, indicadores e filtros iguais (comparação do JSON do projeto, campo a campo).
- Atualização no Desktop (política desativada no comando): as quatro tabelas e as medidas iguais às da versão 4.

### Conferência da versão 6 (14/12/2026)

- PBIX `painel-protect4-contrato-44-2026-v6-divisor.pbix`, fora do Git, construído de uma cópia do projeto da versão 5. Mudam só os quatro fundos (a barra divisória); o JSON do relatório e o modelo são iguais aos da versão 5.
- Atualização no Desktop às 18:13 (política desativada no comando): `Apuracao` e `Apuracao Particionada` iguais às da versão 4, e as medidas de FAIA e FARC também (Analisados 91, Excedidos FAIA 3, Excedidos FARC 1, Total FAIA 1,13, Total FARC 0,15). `Volumetria` passou de 218 para 219 linhas e Registrados de 127 para 128 por movimento real do SDM entre 16:28 e 18:13: o SDM 1756031, aberto às 18:00 de 14/12/2026, e a troca de status de três chamados abertos (1753699, 1754830 e 1755029). Nenhuma diferença vem da mudança visual.
