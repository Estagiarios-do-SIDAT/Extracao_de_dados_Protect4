# Power BI — Protect4

## Consultas

| Consulta do Power BI | SQL-fonte | Uso |
|---|---|---|
| `consulta_protect4_faia_farc_power_bi.m` | `queries/consulta_protect4_faia_farc.sql` | tabela da página Apuração |
| `consulta_protect4_registrados_encerrados_power_bi.m` | `queries/consulta_protect4_registrados_encerrados.sql` | Consolidado por Ciclo, Movimentação, Por Tipo, Por Categoria |

Os `.m` são gerados por `tools/gerar_powerbi_m.ps1` e não devem ser editados à mão.

- **Calendário.** Cada `.m` lê o calendário da consulta `FeriadosTCU` do PBIX (Consulta Nula, não carregada; cópia versionada em `powerbi/FeriadosTCU.m`) e o envia ao SQL como `@Feriados`. Nenhuma consulta lê arquivo, SharePoint ou endereço web. Os SQL de `queries/` rodam sozinhos no SSMS com o bloco `CALENDARIO PADRAO` embutido (`tools/atualizar_calendario_sql.ps1`). Regras do calendário e passo a passo de alteração: `Extracao_de_dados_Decision`, `powerbi/powerbi-query.md`, seção 14 (o mesmo texto vale aqui).
- **Período.** Só o bloco de período muda em relação à consulta de referência. O Power BI carrega **todos os ciclos 25–24 desde 25/11/2026** até o ciclo em andamento, sem limite móvel, a cada atualização (carga completa): é o histórico físico, nas tabelas ocultas `Apuracao Historico` e `Volumetria Historico`. O painel **mostra** só ciclos fechados, até 12 (enquanto nenhum fechou, o primeiro, parcial): a regra está na tabela calculada `Ciclo` (`QuantidadeCiclos = 12`) e é aplicada nas tabelas calculadas `Apuracao` e `Volumetria` (seção "Ciclos exibidos"). Nas duas consultas, só entra chamado com abertura original (`open_date`) a partir de 25/11/2026 00:00 (Brasília); o corte fica fora do bloco de período e vale igual na referência e no Power BI.
- **Competência.** As duas consultas trazem `Competência`, `Competência (mês)` e `Situação da Competência` (mês-calendário do contrato). É uma visão separada do seletor de ciclo 25–24: só uma competência `Completa` tem o total do mês, e nenhuma das duas é valor de faturamento (`docs/protect4-calculation.md`, seção 4).
- **Consulta nativa.** A primeira atualização pede a aprovação da consulta nativa. Aprove só se o texto for idêntico ao do `.m` do repositório.

## Carga completa e ciclos exibidos

Desde 15/12/2026 o modelo **não tem atualização incremental**: sem política de
atualização, sem os parâmetros `RangeStart` e `RangeEnd` e sem partições. As
tabelas físicas ocultas, renomeadas para **`Apuracao Historico`** e
**`Volumetria Historico`** (mesmos IDs das antigas `... Particionada`), têm uma
partição de importação cada, e **cada atualização relê todo o histórico desde
25/11/2026**. O texto do incremental, como estava, está em
[`docs/historico/atualizacao-incremental-ate-2026-12-15.md`](../docs/historico/atualizacao-incremental-ate-2026-12-15.md).

**Por quê.** Com política incremental, o Power BI Service não deixa baixar o
PBIX completo do modelo publicado. A carga completa devolve essa possibilidade
e elimina as diferenças de partições arquivadas (reabertura, encerramento
retroativo, troca de grupo, exclusão): não há mais reconciliação de partições
(o script foi para `tools/historico/`).

### Ciclos exibidos (regra única)

A tabela **`Ciclo`** é uma tabela calculada (DAX) e é a única fonte da regra.
As tabelas `Apuracao`, `Volumetria` e `Dia`, o seletor de ciclo, as medidas e
os totais seguem os ciclos dela.

- **Agora** = `Atualizacao[UltimaAtualizacao]`, o momento da atualização em
  horário de Brasília. O mesmo instante decide os ciclos e o "hoje" das colunas
  recalculadas: não há dois relógios.
- **Ciclo fechado:** o fim exclusivo (dia 25, 00:00:00) já passou, isto é, o
  dia 24 terminou antes da atualização.
- **Enquanto nenhum ciclo estiver fechado** (até 24/12/2026 23:59:59), o painel
  mostra só o primeiro ciclo, `25/11/2026 a 24/12/2026`, com **"(parcial)"** no
  seletor e `Situação do Ciclo` = "Em andamento".
- **A partir de 25/12/2026 00:00:00**, o painel mostra **só ciclos fechados**,
  os últimos 12, nunca antes de 25/11/2026. O ciclo em andamento não aparece em
  nenhum lugar (seletor, gráficos, tabelas, totais e cartões); o próximo ciclo
  entra na primeira atualização a partir do dia 25 seguinte.
- Os dados do ciclo em andamento continuam carregados nas tabelas físicas, mas
  não entram em nenhum número do painel.

**Teste das bordas (15/12/2026).** A expressão da tabela `Ciclo` foi executada
como consulta DAX no modelo, com "Agora" trocado por instantes fixos (sem mudar
o relógio do computador nem o modelo):

| Agora (Brasília) | Ciclos exibidos | Seletor |
|---|---|---|
| 15/12/2026 20:00:00 | 1 | `25/11/2026 a 24/12/2026 (parcial)` |
| 24/12/2026 23:59:59 | 1 | `25/11/2026 a 24/12/2026 (parcial)` |
| 25/12/2026 00:00:00 | 1 | `25/11/2026 a 24/12/2026` (fechado) |
| 24/01/2027 23:59:59 | 1 | `25/11/2026 a 24/12/2026` |
| 25/01/2027 00:00:00 | 2 | + `25/12/2026 a 24/01/2027` |
| 25/11/2027 00:00:00 | 12 | 25/11/2026 a 24/11/2027 |
| 25/12/2027 00:00:00 | 12 | 25/12/2026 a 24/12/2027 (o primeiro sai) |
| 10/03/2028 12:00:00 | 12 | 25/02/2027 a 24/02/2028 |

A tabela `Dia` (Movimentação) vai do início do primeiro ciclo exibido até o fim
do último ou até o dia da atualização, o que vier antes: nunca tem dia futuro.

### Tabelas calculadas e colunas recalculadas

- `Apuracao` e `Volumetria` são `SELECTCOLUMNS(FILTER(tabela física, Início do
  Ciclo entre o primeiro e o último ciclo de Ciclo))`. Todas as páginas,
  medidas, cartões, tabelas e exportações de visuais usam só elas.
- Três colunas dependem da janela ou de hoje e são recalculadas com a mesma
  regra do SQL, usando a tabela `Ciclo` e o hoje (Brasília) de `Atualizacao`:
  `Situação do Ciclo`, `Situação da Competência` e, na Volumetria,
  `Transferências para o grupo no período` (a partir da coluna auxiliar
  `Entradas no grupo (dias)`, que só existe na tabela física).
- **Histórico para auditoria:** `EVALUATE 'Apuracao Historico'` ou
  `EVALUATE 'Volumetria Historico'` na Exibição de consulta DAX do Desktop; ou a
  consulta de referência (`queries/`) com `@DataInicio` e `@DataFim`, por
  `tools/executar_consulta.ps1`.
- **Fim do contrato.** Ao fim da vigência (e das prorrogações), congelar como foi feito com a A2B: janela fixa no SQL, versão com fotografia dos valores (dados gravados no PBIX, sem fonte), cópia somente leitura com hash e commit separado. A partir daí o histórico não depende da política.

### Pertencimento contratual e janela de exibição

Duas regras separadas, que não se misturam:

| | Data usada | Regra | Decide |
|---|---|---|---|
| Pertencimento ao contrato | abertura original do chamado no SDM (`open_date`) | a partir de 25/11/2026 00:00 (Brasília): Contrato n° 44/2026, Protect4. Antes: Contrato n° 34/2020, A2B | se o chamado existe no painel |
| Janela de exibição | ciclo 25–24 da data de referência: encerramento total (Apuração) ou data do evento (Volumetria) | só ciclos fechados, no máximo 12; enquanto nenhum fechou, só o primeiro (`25/11/2026 a 24/12/2026`, parcial) | em que ciclo o chamado aparece |
| Competência | mês-calendário | novembro de 2026 é parcial (só 25 a 30/11) | visão financeira, separada do ciclo |

- **Mês anterior.** O primeiro ciclo começa em 25/11/2026, no mês anterior ao primeiro mês inteiro do contrato (dezembro). Por isso o primeiro ciclo já traz novembro, para compor o ciclo 25/11 a 24/12 inteiro. Isso não traz chamado do contrato antigo: a regra de pertencimento é aplicada antes, pela abertura original.
- **Histórico de posse.** Para os chamados da Protect4, o `act_log` é lido desde a abertura do chamado (entrada no grupo, transferências, posse). Isso não muda o pertencimento.
- **Chamado aberto antes de 25/11/2026 e tratado depois** (encerrado ou transferido ao grupo depois do corte): é da A2B, nunca da Protect4. A A2B mostra esses chamados se forem encerrados até 23/12/2026, no último ciclo da janela de 1 ano e 1 mês dela (`Extracao_de_dados_A2B`, `powerbi/powerbi-query.md`, seção 5). Exemplo: o SDM 1746333, aberto em 10/11/2026 e transferido ao grupo em 25/11/2026.
- **Sem sobreposição.** Conferido em 14/12/2026: nenhum SDM em comum entre a A2B (2.479 chamados) e a Protect4 (91 na apuração e 127 na volumetria).
- **Ciclos.** Protect4: do dia 25 ao dia 24 do mês seguinte (25/11 a 24/12, 25/12 a 24/01, ...). A2B: do dia 24 ao dia 23. Convenções confirmadas pelo usuário em 14/12/2026.

### Republicação no Power BI Service (roteiro; não executado)

Nenhuma publicação foi feita nesta etapa. Roteiro para a equipe que publica:

1. No Power BI Desktop, abra o PBIX de carga completa, **Atualizar** e confira
   os números (seção de conferência deste documento).
2. **Página Inicial → Publicar** no workspace do painel, **substituindo** o
   modelo semântico existente. O modelo publicado deixa de ter política
   incremental; as partições antigas do serviço são descartadas.
3. No serviço, *modelo semântico → Configurações → Credenciais da fonte de
   dados*: só o SQL Server (`bdados-14r`, `mdb`), pelo gateway, como hoje. Não há
   fonte SharePoint nem fonte de nuvem (se ainda aparecer uma credencial antiga
   de SharePoint, ela não é usada).
4. *Atualizar agora* e conferir o *Histórico de atualização* (*Concluído*). A
   primeira atualização já é a carga completa; o tempo esperado é o da medição
   abaixo, mais a latência do gateway.
5. Conferir que *Baixar este arquivo* (PBIX completo) está disponível.
6. Reativar o agendamento existente, se tiver sido pausado, e conferir o
   histórico depois da primeira execução agendada.

Validação no Service: **pendente** (só uma atualização real no serviço
confirma).

### Conferência (15/12/2026)

- **Sem política.** No PBIX salvo e reaberto: nenhuma política de atualização; `Apuracao Historico` e `Volumetria Historico` com uma partição de importação cada; `Apuracao`, `Volumetria`, `Ciclo` e `Dia` calculadas; sem `RangeStart`/`RangeEnd`; única expressão compartilhada: `FeriadosTCU`.
- **Atualização convencional no Desktop** (botão Atualizar, sem XMLA/TMSL): 16 a 17 s com as consultas já aprovadas.
- **Modelo × SQL:** `Apuracao` 97 linhas × 51 colunas e `Volumetria` 241 linhas × 37 colunas, iguais às consultas de `queries/` executadas à parte. Ciclo exibido: "25/11/2026 a 24/12/2026 (parcial)". Registrados 144 (144 SDM distintos: 72 criados por automação, 70 transferidos para o grupo, 2 criados no grupo) e Encerrados 97 (97 SDM); os totais das tabelas do Consolidado, da tabela diária e da tabela por tipo são os mesmos do gráfico.
- **Ciclos exibidos** (expressão de `Ciclo` com `Agora` fixado): 15/12/2026 e 24/12/2026 23:59:59 → 1 ciclo parcial; 25/12/2026 00:00 → 1 ciclo fechado; 25/01/2027 → 2; 25/11/2027 → 12 (25/11/2026 a 24/11/2027); 25/12/2027 → 12 (o primeiro sai); 10/03/2028 → 12 (a partir de 25/02/2027). O último dia da tabela `Dia` é o menor entre o fim do ciclo e hoje.
- **PBIX:** `Painéis/Protect4/painel-protect4-carga-completa-sem-incremental-2026-12-15.pbix`. O `painel-protect4.pbix` anterior não foi alterado.

## Modelo e páginas

Construído em 11/12/2026 numa cópia de trabalho local. PBIP e PBIX ficam fora do Git.

| Tabela | Origem | Observação |
|---|---|---|
| `Apuracao` | tabela calculada sobre `Apuracao Historico` | 51 colunas, as mesmas da consulta, nos ciclos da tabela `Ciclo`, e a coluna calculada `Status das Metas` |
| `Volumetria` | tabela calculada sobre `Volumetria Historico` | as colunas da consulta (sem a auxiliar `Entradas no grupo (dias)`), nos ciclos da tabela `Ciclo`; desde 15/12/2026 com as 12 colunas das listas do Consolidado por Ciclo |
| `Apuracao Historico` (oculta) | `consulta_protect4_faia_farc_power_bi.m` | histórico desde 25/11/2026, carga completa |
| `Volumetria Historico` (oculta) | `consulta_protect4_registrados_encerrados_power_bi.m` | idem, mais a coluna auxiliar `Entradas no grupo (dias)` |
| `Ciclo` | tabela calculada (DAX) sobre `Atualizacao` | ciclos exibidos (seção "Ciclos exibidos"); `Ciclo (seletor)` marca o primeiro ciclo com "(parcial)" enquanto ele não fecha |
| `Dia` | tabela calculada (DAX) | um dia por linha nos ciclos exibidos, sem dia futuro; base da tabela da Movimentação |
| `Atualizacao` | data e hora da atualização, em Brasília | cartão "Última atualização" |
| `Documentacao` | `powerbi/documentacao-powerbi-protect4.html` | visual HTML Content da página Documentação |
| `FeriadosTCU` | Consulta Nula, não carregada | calendário de feriados e pontos facultativos lido pelos dois `.m` |

- **Relacionamentos.** `Apuracao[Início do Ciclo]`, `Volumetria[Início do Ciclo]` e `Dia[Início do Ciclo]` → `Ciclo[Início do Ciclo]`, muitos-para-um, filtro num só sentido. Sem tabelas automáticas de data.
- **Seletor de ciclo.** Coluna `Ciclo[Ciclo (seletor)]`, ordenada por `Início do Ciclo` (mais recente primeiro) e sincronizada entre as páginas. Sem ciclo escolhido, as medidas e as tabelas mostram o ciclo mais recente exibido (o último fechado; até 24/12/2026, o primeiro, parcial).
- **Medidas.**
  - `Analisados`.
  - `Excedidos FAIA`: chamados com `Primeiro Atendimento Excedido (s)` > 0.
  - `Excedidos FARC`: chamados com `Tempo Atendimento Excedido (s)` > 0.
  - `Total FAIA` e `Total FARC`.
  - `Registrados` e `Encerrados`.
  - `Registrados no dia` e `Encerrados no dia` (tabela `Dia`): contagens por dia, com 0 nos dias sem evento; sem ciclo escolhido, só os dias do último ciclo exibido. `Mostrar no Dia`: filtro da tabela diária.
  - A medida `Transferidos para o grupo` saiu em 15/12/2026 (a Movimentação mostra só Registrados e Encerrados).
  - `Registrados no ciclo` e `Encerrados no ciclo`: as mesmas contagens, com 0 em vez de vazio, para os cartões.
  - `Mostrar na Apuração` e `Mostrar na Volumetria`: filtros das tabelas.
- **`Status das Metas`.** "Sem SLA contratual" se uma das metas for sem SLA; senão "Não Atende" se uma das metas não for atendida; "Atende" se as duas forem atendidas; "N/A" nos demais casos.

| Página | Conteúdo |
|---|---|
| Início | seis cartões com navegação e o cartão "Última atualização" |
| Apuração | seletores Ciclo, Categoria, Tipo, Severidade e Atende/Não Atende; cartões Analisados, Excedidos FAIA e Excedidos FARC; tabela única com as 34 colunas visíveis (`docs/protect4-calculation.md`, seção 9) |
| Consolidado por Ciclo (antes "Visão Geral"; mesmo ID de página) | cartões Registrados e Encerrados do ciclo; botões Gráfico/Tabela. O gráfico mostra todos os ciclos exibidos e não é filtrado pelo seletor. No modo Tabela, botões **Registrados** e **Encerrados**, mutuamente exclusivos, como no COI: lista de registrados (16 colunas: SDM, Tipo, Categoria, Resumo, Item de Configuração, Data de Abertura, Data de Registro na Protect4, Data da 1ª Transferência para a Protect4, Aberto por, Origem da 1ª Transferência, Destino da 1ª Transferência, Grupo Atual, Forma de Registro na Protect4, Tipo de Automação, Código da Evidência, Grupo Informado na Criação), da data de registro mais recente para a mais antiga; lista de encerrados (11 colunas: SDM, Tipo, Categoria, Resumo, Item de Configuração, Prioridade, Status, Data de Abertura, Data de Encerramento, Data de Resolução, Responsável), do encerramento mais recente para o mais antigo. As duas seguem o seletor de ciclo. Os botões Registrados/Encerrados só aparecem no modo Tabela, e só uma tabela fica visível por vez; a exportação de dados sai da tabela visível. A lista de registrados tem uma linha por chamado (SDM) e reúne as três formas de entrada: criado no grupo, criado por automação e transferido para o grupo. Os totais das tabelas são os mesmos do gráfico para o mesmo ciclo |
| Movimentação | botões Gráfico/Tabela. Gráfico: colunas por `Dia do Evento`, Registrados (verde `#008C44`) e Encerrados (azul `#25247B`). Tabela: Dia, Registrados e Encerrados, um dia por linha do ciclo (dias sem evento com 0, sem dia futuro), com total |
| Por Tipo | botões Gráfico/Tabela. Gráfico: dois gráficos empilhados, Registrados (verde) em cima e Encerrados (azul) embaixo, por `Tipo Chamado`. Tabela: Tipo, Registrados e Encerrados, com total. Problema aparece quando houver |
| Por Categoria | só tabela: `Categoria` e a métrica escolhida nos botões Registrados/Encerrados, à direita, em ordem decrescente da métrica, com total. Sem Top N; rolagem para listas longas. Em empate, a ordem entre categorias é a do Power BI |
| Documentação | o HTML de `powerbi/documentacao-powerbi-protect4.html` |

- **Fundos.** Exportações 4× dos frames da página Protect4 do Figma.
- **Navegação.** Botões transparentes por cima dos botões desenhados.
- **Marcadores.** "Consolidado por Ciclo – Gráfico", "Consolidado por Ciclo – Tabela – Registrados", "Consolidado por Ciclo – Tabela – Encerrados", "Movimentação – Gráfico", "Movimentação – Tabela", "Por Tipo – Gráfico", "Por Tipo – Tabela", "Por Categoria – Registrados" e "Por Categoria – Encerrados". Cada um só mostra e oculta os visuais e botões da própria página (`suppressData`, só os visuais-alvo), sem mudar a página, o ciclo escolhido nem os filtros. Os IDs dos marcadores antigos da Visão Geral foram mantidos (Gráfico e Tabela – Registrados).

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
