# Protect4 — histórico e contexto mestre

Projeto `Extracao_de_dados_Protect4`: painel do **CONTRATO nº 44/2026 SEGEDAM** (PROTECT4 SERVIÇOS EM TECNOLOGIA DA INFORMAÇÃO LTDA.).

As regras vigentes estão em [`docs/protect4-calculation.md`](../docs/protect4-calculation.md). Este arquivo registra decisões e histórico. Seções anteriores não são reescritas.

---

## 2026-12-11 — criação do projeto e separação A2B × Protect4

### Motivação

- O painel que até 10/12/2026 se chamava "Protect4" (repositório `Extracao_de_dados_A2B`) acompanha o contrato anterior, **CONTRATO nº 34/2020 SEGEDAM**, e passa a ser identificado como **A2B**.
- O novo painel **Protect4** acompanha o **CONTRATO nº 44/2026 SEGEDAM**, assinado em 10/11/2026.
- Os dois contratos são da mesma pessoa jurídica (CNPJ 06.266.214/0001-90) e usam o mesmo grupo operacional do SDM, mas são contratos, ciclos e regras distintos.
- O histórico da A2B continua registrando que aquele painel se chamava Protect4 até esta data.

### Fontes contratuais

- **Edital**: documento e-TCU 081.048.659-9, autenticidade 81048659. Cópia local, não versionada: `Documentos e Relatórios/Protect4/idSisdoc_33725777v2-20 - …010.381-2025-2.pdf`. Lido integralmente; regras em Anexo III (NMS), Tabelas 1 e 2.
- **Termo de Contrato nº 44/2026**: autenticidade 81370044. Obtido do PNCP (contrato 405/2026, arquivo 1).
  - Unidade gestora: **Segedam** (item 5); unidade fiscalizadora: **Setid** (item 4).
  - Vigência de 24 meses a partir da assinatura: 10/11/2026 a 09/11/2028.
- **Links**: estado de validação em `docs/protect4-calculation.md`, seção 2. Confirmados:
  - PNCP edital 292/2026;
  - PNCP contrato 405/2026 e o PDF do contrato;
  - Contrata TCU 15942 (Contrato 34/2020).

  Não verificado pelo conteúdo: Compras.gov.br. Não localizado: Contrata TCU do 44/2026.
- Referência "seção 16, Quadro 28" do pedido: não encontrada com esse rótulo. Os valores coincidem com a Tabela 1 do Anexo III.

### Decisões técnicas

- **Grupo.** Mesmo UUID da A2B (`0xCE4FDD26D5053545BF4A11332BB07485`, `Fornecedores - A2B`), por determinação do usuário. Conferido nas consultas A2B e no SDM. Não existe grupo "Protect4".
- **Segregação temporal.** `@InicioApuracaoProtect4 = 2026-11-25 00:00` (Brasília), porque a vigência máxima do Contrato 34/2020 vai até 24/11/2026. Pendente de confirmação pelo fiscal, junto com o início efetivo da prestação dos serviços.
- **Ciclo** 25–24, semiaberto. No Power BI, até 12 ciclos **incluindo o ciclo em andamento**, diferentemente da A2B: sem isso o primeiro ciclo do contrato não apareceria até 25/12/2026.
- **SLA.** Por Tipo + Prioridade, 9 combinações (Tabela 1) e fatores da Tabela 2. Problema, Incidente P5 e prioridade fora de 1–5 ficam como "Sem SLA contratual", com índices nulos.
- **Mecânica.** A mesma da Virtual TI: posse do grupo, primeiro "Em andamento", tempo ativo. A divergência em relação aos marcos T0/T1/T2 do texto contratual está registrada para validação.
- **Apuração.** Esquema da tabela única da Decision (31 colunas, mesma ordem), mais `Meta Resposta (h)`, `Contagem` e `Meta Resolução (h)` com os nomes da Virtual TI. Três nomes com "Decision" foram mantidos e registrados como conflito.
- **Volumetria canônica.** Registrado = primeira entrada no grupo (abertura no grupo ou primeira transferência). Encerrado = fechamento com o grupo A2B no fechamento. Uma linha por SDM; todos os tipos.
- **Sem regras do COI.** Nenhum roster, nenhuma conta técnica tratada à parte, nenhuma classificação de automação.

### Consulta de códigos de fornecedores

- `support/Codigos de Fornecedores.sql` foi renomeada para `support/consulta_codigos_fornecedores.sql`, na convenção `consulta_<assunto>.sql` da pasta `support/`.
- O arquivo só existia nesta pasta, não versionado, sem referências em SQL, M, TMDL, scripts ou documentação.
- Conteúdo idêntico (mesmo SHA-256) e resultado idêntico no SDM (142 linhas) antes e depois.

### Validações

Executadas contra o SDM e listadas em `docs/protect4-calculation.md`, seção 13:
- matriz de SLA;
- coberturas 24x7 × Horário TCU;
- ausência de SLA;
- ciclos;
- uma linha por SDM;
- encerrados I/R = população da apuração;
- pertencimento independente da conta;
- variante Power BI idêntica à referência.

### Pendências

- Painel Power BI e os sete frames do Figma: não construídos. O arquivo do Figma ficou inacessível à conta conectada; botão padronizado da Etapa 1 também pendente.
- Confirmar com o fiscal:
  - o início efetivo da prestação dos serviços;
  - o tratamento do período de sobreposição (10/11–24/11/2026);
  - o tratamento do tempo anterior a 25/11/2026 nos chamados que já estavam no grupo.
- Ciclo 25–24 × mês-calendário do contrato (Anexo III 2.2; Termo de Contrato 46.3).
- Calendário de feriados de 2027–2028.
- Decisão sobre os três nomes de coluna com "Decision".

## 2026-12-11 — Etapa 1: botão Limpar filtros com ícone de funil com X

- **Figma** (arquivo original, sem arquivo paralelo): o componente
  `COI/Botão Limpar filtro` (`134:993`) virou o conjunto de variantes
  `Botão Limpar filtro` (`151:1119`): **Estilo=Com texto** (`134:993`, pílula
  113 × 24 com o texto, usada só no COI) e **Estilo=Circular** (`151:1113`,
  24 × 24, raio 12, fundo branco, borda `#DCDCDC` de 1 px, só o ícone, sem texto
  visível), usada nos painéis Decision, Virtual TI, A2B e Protect4. O ícone de
  borracha foi trocado por um **funil com X** 12 × 12, traço `#3A3A3A` (desenho do
  ícone *filter-x* da biblioteca aberta Lucide, licença ISC).
- **Fundos**: as páginas com o botão foram exportadas de novo do Figma em 4x
  (5120 × 2880) para `Painéis\<painel>\Assets\Layouts\` e para o PBIP. A
  diferença de pixels em relação ao fundo anterior ficou restrita à área do
  botão em todas as páginas (nenhuma outra parte do layout mudou).
- **Regras, consultas, medidas e filtros não mudaram.** Nada foi publicado no
  Power BI Service nem trocado no SharePoint. PBIX/PBIP continuam fora do Git.
- Cópias anteriores a esta etapa (fundos, recursos do PBIP e `visual.json` dos
  botões): `paineis-backup-2026-12-11\etapa1-botao\`. Os PBIX anteriores não
  foram alterados.
- O painel Protect4 (Contrato 44/2026) ainda não tem páginas no Power BI; quando
  forem criadas, usam a variante **Estilo=Circular** no canto direito da linha
  do título do bloco Filtros, com a ação nativa "Limpar todas as
  segmentações". `powerbi/powerbi-query.md` deixou de marcar o botão como
  pendente.

## 2026-12-11 — separação dos contratos pela abertura original

- **Regra.** Só é elegível o chamado com abertura original (`call_req.open_date`)
  a partir de 25/11/2026 00:00 (Brasília) que também atenda aos critérios de
  grupo. A data de corte é decisão do usuário.
  - Aberto antes é do Contrato 34/2020 (A2B), mesmo que seja encerrado ou
    transferido para o grupo depois.
  - O tempo nunca é dividido entre contratos e o relógio não é reiniciado.
- **SQL.**
  - `queries/consulta_protect4_faia_farc.sql`: `r.open_date >= @InicioApuracaoEpoch`
    na população de `#P4_Periodo`.
  - `queries/consulta_protect4_registrados_encerrados.sql`: nova
    `@InicioApuracaoEpoch` e o mesmo predicado nos dois ramos de candidatos.
  - Os `.m` foram gerados de novo e `verificar_feriados.ps1` não acusou
    divergências.
  - Fórmulas, SLA, calendário e escopo de grupo não mudaram.
- **Efeito no ciclo 25/11–24/12/2026.**
  - Apuração: 104 → 73. Saem os 31 chamados com `Posse antes = Sim`; as 73
    restantes ficam idênticas.
  - FAIA total: 1,31 → 1,13. Sai 0,18, do SDM 1749745.
  - FARC total: 8,24 → 0,15. Sai 8,09, do SDM 1698486.
  - Volumetria: Registrado 105 → 105; Encerrado 104 → 73.
- **Os 31 "herdados".** Todos foram abertos entre 01/12/2025 e 24/11/2026 e
  encerrados entre 25/11 e 11/12/2026. São do Contrato 34/2020 e ficam fora dos
  dois painéis: o da A2B está congelado em 24/11/2026. A lista, com FAIA/FARC
  antes e depois, está fora do Git, em
  `Documentos e Relatórios\Auditorias\2026-12-11\`.
- **Testes de borda.** Detalhes em `docs/protect4-calculation.md`, seção 13,
  validação 14.
  - Borda sintética: 23:59:59 → A2B; 00:00:00 → Protect4.
  - Casos reais: abertura em 24/11 fica fora e em 25/11 entra.
  - Aberto em 23/11 e encerrado em 27/11: fora.
  - Transferido de outro núcleo depois do corte: dentro.
  - Nunca no grupo: fora.
  - Reentrada: uma linha por população.
- A pendência "tempo anterior a 25/11/2026 nos chamados que já estavam no
  grupo" deixou de existir.

## 2026-12-11 — colunas com "Decision" renomeadas para "Protect4"

- Por decisão do usuário, três colunas foram renomeadas:
  - `Data Entrada Grupo Decision` → `Data Entrada Grupo Protect4`;
  - `Data de Encerramento Decision` → `Data de Encerramento Protect4`;
  - `Tempo Total Decision` → `Tempo Total Protect4`.
- Só o nome mudou. Fonte, regra, tipo e ordem continuam os mesmos.
- Os nomes novos valem no SQL, no `.m`, no modelo, nos visuais e na
  documentação.
- Conferência: apuração do ciclo 25/11–24/12/2026 executada antes e depois.
  As 73 linhas são idênticas; só os três cabeçalhos mudaram.
- Corrigido também um comentário do bloco de feriados ("paro grupo A2B" →
  "da Virtual TI").

## 2026-12-11 — competência mensal e matriz de rastreabilidade do edital

- **Competência (mês-calendário).** As duas consultas ganharam três colunas
  auxiliares, calculadas pela mesma data do ciclo: `Competência`,
  `Competência (mês)` e `Situação da Competência`.
  - O seletor operacional continua sendo o ciclo 25–24.
  - Só uma competência `Completa` tem o total do mês.
  - 11/2026 é sempre parcial, porque a apuração começa em 25/11/2026.
  - Conferência: as demais colunas ficaram idênticas nas duas consultas.
    Apuração: 18 chamados em 11/2026 + 55 em 12/2026.
    Volumetria: 33 + 72 registrados; 18 + 55 encerrados.
- **T1 do edital × T1 implementado.** O edital (3.1.6 ii) define T1 como a
  atribuição a um analista no campo "responsável" (log `TR` "Transferir
  Responsável de '' para '…'"). A consulta usa a primeira ida para "Em
  andamento".
  - Nos 73 chamados do ciclo atual: 61 no mesmo segundo; 11 com 1 s de
    diferença; 1 com 7 min (1751789).
  - O FAIA total não muda (1,13). A regra não foi alterada; fica como
    divergência documental, pendente do fiscal.
- **Nove combinações** cobertas em dados reais (cópia de teste de 12 ciclos,
  2.643 chamados).
- **Suspensão.** 57 de 73 chamados têm tempo suspenso. O SDM não registra se a
  suspensão foi justificada e aceita pelo TCU (3.4).
- **Matriz de rastreabilidade** com 18 itens em
  `docs/protect4-calculation.md`, seção 15. As páginas citadas foram conferidas
  no PDF do edital.

## 2026-12-11 — painel Power BI e frames do Figma

- **Figma.** Sete frames na página Protect4 (`142:295`) do arquivo `vwvcSDSdcyjKSAKTcREl2w`, todos com:
  - o cabeçalho "CONTRATO n° 44/2026 SEGEDAM";
  - a navegação entre as sete páginas;
  - na tela inicial, "Unidade gestora: Secretaria-Geral de Administração — Segedam" e "Fonte de dados: SDM".
- **Power BI.**
  - Tabelas `Apuracao` e `Volumetria`, vindas dos `.m`; dimensão `Ciclo` em M; `Atualizacao`; `Documentacao`.
  - Medidas que usam o ciclo escolhido no seletor ou, sem seleção, o ciclo mais recente.
  - Marcadores para Gráfico/Tabela (Visão Geral) e Registrados/Encerrados (Por Categoria).
  - Descrição completa em `powerbi/powerbi-query.md`.
- **Documentação do painel.** Nova `powerbi/documentacao-powerbi-protect4.html`, com os links oficiais e as regras.
  - Registro do Contrato 44/2026 no Contrata TCU: não localizado.
  - Link do Compras.gov.br: conteúdo não verificado.
- **Conferência.** A primeira atualização bateu com as consultas: 73 linhas na apuração, 105 registrados e 73 encerrados, FAIA 1,13.
- **Não testado.**
  - Ctrl+clique nos botões do Desktop: a janela não pôde receber entrada de mouse e teclado.
  - Publicação no serviço.

## 2026-12-11 — atualização incremental

- **Consultas.** As duas consultas recebem `@RangeStart` e `@RangeEnd` do Power BI, como parâmetros de `Value.NativeQuery`.
  - O bloco de período do Power BI converte cada um no primeiro dia 25 igual ou posterior e restringe o período.
  - A janela do painel (`@JanelaInicio`/`@JanelaFim`) continua sendo a base da competência e das transferências no período.
  - O corte de 25/11/2026 não mudou.
  - A consulta de referência continua idêntica na saída.
- **Gerador.** `tools/gerar_powerbi_m.ps1` passa os parâmetros e filtra de novo a coluna indicada em `-- COLUNA DA PARTICAO:`.
  - Sem `@RangeStart` no SQL, a saída é a mesma de antes.
  - O mesmo arquivo foi copiado para os repositórios irmãos, só localmente, para manter a verificação de sincronia.
- **Partição.** Coluna `Início do Ciclo`, mensal: uma partição por ciclo 25–24.
  - Arquivar 12 meses; atualizar 3 meses; sem detecção de alterações.
  - A partição pela data do evento foi descartada: um ciclo ficaria em duas partições, e um ciclo antigo ficaria pela metade.
- **Validação.**
  - Partições do SQL iguais à carga completa, inclusive numa cópia de teste com 4 ciclos (corte em 25/08/2026).
  - Desktop com a política: 78 e 184 linhas, iguais ao SQL.
  - Aplicar a política no Desktop pelo XMLA local falha com fonte que exige credencial; a política só roda no serviço, que não foi usado.
- **Risco documentado.** Partições arquivadas não são recalculadas (status, grupo atual, reabertura). Recomenda-se uma atualização completa depois de cada ciclo fechado.

## 2026-12-14 — revisão da atualização incremental e alinhamento do botão

- **Botão de limpar filtros.**
  - Nas páginas Visão Geral, Movimentação, Por Tipo e Por Categoria, o círculo foi de x = 1124 para x = 1228. A borda direita dele fica em 1252, alinhada com a tabela e com o botão do COI.
  - Figma, fundos exportados e o gerador local do PBIP, que fica fora do Git, foram ajustados; os IDs dos visuais foram mantidos.
  - A Apuração já estava alinhada.
  - O clique está pendente de validação manual pelo usuário.
- **Versão 3 do painel**, PBIX fora do Git: atualizada no Desktop com 91 linhas na apuração e 217 na volumetria, iguais ao SQL linha a linha.
- **Reconciliação.** Novo `tools/reconciliar_particoes.ps1`: compara cada mês do SQL com a partição do modelo e imprime, sem executar, o TMSL das partições divergentes.
  - Testado na Protect4, no COI e na Decision.
  - Um teste de controle confirmou que acusa divergência.
  - Um erro na leitura de colunas binárias, corrigido antes do commit, foi achado nesse teste.
- **Documentado em `powerbi/powerbi-query.md`:**
  - retenção: guardar e mostrar são a mesma janela de 12 ciclos; há uma proposta, não implementada, para guardar os 24 ciclos do contrato;
  - o 13º ciclo nas medidas e exportações;
  - o fuso do serviço;
  - por que `DISTINCTCOUNT` e `detectDataChanges` não bastam;
  - Pro × Premium/XMLA e gateway.
- **Pendente:** publicação, gateway e agendamento, que dependem de autorização.

## 2026-12-14 — histórico físico, janela de 12 ciclos e pertencimento contratual

- **Retenção (versão 4 do PBIX, fora do Git).**
  - Tabelas físicas ocultas `Apuracao Particionada` e `Volumetria Particionada`, com política de 60 meses arquivados e 3 atualizados, alimentadas pela variante de armazenamento do SQL, sem limite de 12 ciclos.
  - `Apuracao` e `Volumetria` passam a ser tabelas calculadas com a janela lógica de 12 ciclos da tabela `Ciclo`; `Situação do Ciclo`, `Situação da Competência` e `Transferências para o grupo no período` são recalculadas.
  - Nova coluna auxiliar `Entradas no grupo (dias)` na volumetria.
  - Por que 60 meses e não 24, ampliação antes de expirar, congelamento no fim do contrato e consulta do histórico integral: `powerbi/powerbi-query.md`.
- **Testes.** Cópias isoladas com início simulado em 25/11/2024 (cerca de 25 ciclos), nunca no modelo final:
  - aniversário do primeiro ciclo, virada 24/25, fuso e mês de faturamento;
  - união das partições igual à carga completa;
  - Desktop no cenário B.
  - Única diferença: o status de um chamado alterado no SDM entre duas execuções.
- **Separação documentada** entre pertencimento contratual (abertura original a partir de 25/11/2026), janela de exibição (ciclos 25–24 desde 25/11/2026, que começa no mês anterior ao primeiro mês inteiro) e competência. Nenhum SDM em comum com a A2B.
- **Pendente:** publicação, gateway e agendamento (dependem de autorização) e o calendário de 2027 (sem portaria publicada).

## 2026-12-14 — bloco do filtro de ciclo (posição e divisor)

- Versão 3: o cartão foi alargado para 421, o que foi um erro.
- Versão 5: o cartão voltou a 317 × 65 e o bloco inteiro foi movido +104 (cartão, caixa do ciclo, segmentação e círculo). A borda direita, em 1267, coincide com a do COI.
- Versão 6: entrou a barra divisória do COI (1 × 40, `#E3E4E7`) entre a caixa do ciclo e o círculo. Ela fica centrada no vão de 14 pontos, com 6,5 de cada lado, porque o espaçamento de 14 + 14 do COI exigiria alargar o cartão.
- Botões, ações, indicadores e filtros sem mudança.
- O clique está pendente de validação manual pelo usuário.

## 2026-12-15 — carga completa, ciclos fechados e páginas revistas

- **Incremental removido.** Tabelas físicas `Apuracao Historico` e `Volumetria Historico` (uma partição cada, todo o histórico desde 25/11/2026); `Apuracao`, `Volumetria`, `Ciclo` e `Dia` calculadas. Sem política, sem `RangeStart`/`RangeEnd`.
- **Ciclos exibidos.** Regra única na tabela `Ciclo`: enquanto nenhum ciclo fechou, o primeiro aparece como "(parcial)"; a partir de 25/12/2026 00:00 (Brasília), só ciclos fechados, até 12; o ciclo aberto não aparece em nenhuma página. Testes de borda (24/12 23:59:59, 25/12 00:00, 25/01/2027, 25/11/2027, 25/12/2027, 10/03/2028) corretos.
- **Páginas.** "Visão Geral" virou **Consolidado por Ciclo** (mesmo ID). Modo Tabela com os botões **Registrados** e **Encerrados**, iguais aos do COI (posição, tamanho, cores, fonte, estados), cada um com a sua tabela: Registrados (16 colunas, uma linha por SDM, as três formas de entrada: criado no grupo, por automação e transferido) e Encerrados (11 colunas); botões só no modo Tabela, uma tabela por vez, marcadores com `suppressData` (ciclo e filtros preservados). Movimentação: só Registrados e Encerrados, botões Gráfico/Tabela, tabela diária com zeros e total. Por Tipo: dois gráficos empilhados e tabela. Por Categoria: só tabela, métrica à direita, total, sem Top N. Fundos reexportados do Figma.
- **Conferência local.** Apuração 97 × 51 e Volumetria 241 × 37 iguais ao SQL; Registrados 144 (72 automação, 70 transferidos, 2 criados no grupo; 144 SDM distintos) e Encerrados 97; totais das tabelas iguais aos do gráfico. Atualização convencional de 16–17 s. O teste de clique dos botões fica com o usuário.
- **PBIX:** `Painéis/Protect4/painel-protect4-carga-completa-sem-incremental-2026-12-15.pbix` (o `painel-protect4.pbix` anterior não foi alterado).
- **Feriados no PBIX (FeriadosTCU).** O calendário saiu do SharePoint: cada PBIX tem a consulta Nula `FeriadosTCU` (não carregada) com o texto do calendário, enviado ao SQL no parâmetro `@Feriados`. Nenhuma consulta lê arquivo, pasta, SharePoint ou endereço web. Cópia versionada em `powerbi/FeriadosTCU.m`; os SQL de `queries/` têm o bloco `CALENDARIO PADRAO` (cópia para execução avulsa no SSMS, gravada por `tools/atualizar_calendario_sql.ps1`). `docs/feriados.txt` e o texto do SharePoint foram para `docs/historico/`. Calendário sem alteração de datas: a divergência da Portaria-TCU nº 152/2026 (28/10 → 30/10) e a falta de 2027–2028 continuam pendentes de decisão.
- **Equivalência.** Consulta antiga × nova (parâmetro) × avulsa (bloco embutido): iguais.
- **Testes do calendário (cópias fora do repositório, na Virtual TI).** Acrescentar um dia útil mudou só horas do Horário TCU (13 chamados, nenhum 24x7); retirar um dia mudou 2 chamados, só no Horário TCU; data inválida, repetida, seção desconhecida, calendário sem datas e arquivo ausente param com a linha do problema; num PBIP de teste, data inválida em `FeriadosTCU` falhou a atualização antes de consultar o banco. Nenhuma data de teste ficou em PBIX, SQL ou repositório.
- **Republicação no Service:** roteiro documentado em `powerbi/powerbi-query.md`; **não executada**.
