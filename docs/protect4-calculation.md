# Apuração FAIA e FARC e volumetria — Protect4 (Contrato nº 44/2026 SEGEDAM)

Regras das consultas deste repositório:

- [`queries/consulta_protect4_faia_farc.sql`](../queries/consulta_protect4_faia_farc.sql): apuração FAIA e FARC por chamado (página Apuração);
- [`queries/consulta_protect4_registrados_encerrados.sql`](../queries/consulta_protect4_registrados_encerrados.sql): população canônica de chamados registrados e encerrados (páginas Visão Geral, Movimentação, Por Tipo e Por Categoria).

As duas leem só o SDM (`mdb`, somente leitura, apenas tabelas `#`). Os feriados vêm de [`docs/feriados.txt`](feriados.txt), idêntico ao dos repositórios A2B, Decision e Virtual TI.

---

## Índice

1. [Identificação do contrato](#1-identificação-do-contrato)
2. [Fontes oficiais e validação dos links](#2-fontes-oficiais-e-validação-dos-links)
3. [Separação A2B × Protect4](#3-separação-a2b--protect4)
4. [Ciclo de apuração](#4-ciclo-de-apuração)
5. [Matriz de SLA (nove combinações)](#5-matriz-de-sla-nove-combinações)
6. [Indicadores do contrato e o que é calculado](#6-indicadores-do-contrato-e-o-que-é-calculado)
7. [Mecânica de cálculo por chamado](#7-mecânica-de-cálculo-por-chamado)
8. [Registrados e encerrados](#8-registrados-e-encerrados)
9. [Colunas da apuração: Decision × Protect4](#9-colunas-da-apuração-decision--protect4)
10. [Matriz comparativa: Contrato 34/2020 (A2B) × Contrato 44/2026 (Protect4)](#10-matriz-comparativa-contrato-342020-a2b--contrato-442026-protect4)
11. [Diferenças em relação ao texto do contrato](#11-diferenças-em-relação-ao-texto-do-contrato)
12. [O que não foi herdado do COI](#12-o-que-não-foi-herdado-do-coi)
13. [Validações executadas](#13-validações-executadas)
14. [Limitações e pendências](#14-limitações-e-pendências)
15. [Matriz de rastreabilidade do FAIA/FARC](#15-matriz-de-rastreabilidade-do-faiafarc)

---

## 1. Identificação do contrato

| Campo | Valor | Fonte |
|---|---|---|
| Painel | Protect4 | decisão do usuário |
| Contrato | CONTRATO nº 44/2026 SEGEDAM | Termo de Contrato 44/2026, p. 1 |
| Contratada | PROTECT4 SERVIÇOS EM TECNOLOGIA DA INFORMAÇÃO LTDA., CNPJ 06.266.214/0001-90 | Termo de Contrato, item 2; PNCP |
| Objeto | Solução integrada e completa para a proteção de dados do TCU (software de backup, backup para Microsoft Office 365 e serviços técnicos especializados) | Termo de Contrato, item 10 |
| Processo | TC 010.381/2025-2 | Termo de Contrato, item 8; PNCP |
| Licitação | Pregão Eletrônico nº 63/2026 no PNCP; nº 90063/2026 no Termo de Contrato (numeração do Compras.gov.br) | PNCP compra 292/2026; Termo de Contrato, item 9 |
| UASG | 30001 (030001 no PNCP, "TCU-TRIBUNAL DE CONTAS DA UNIAO/DF") | PNCP |
| **Unidade gestora** | **Secretaria-Geral de Administração – Segedam** | **Termo de Contrato 44/2026, item 5 (p. 1)** |
| Unidade fiscalizadora | Secretaria de Tecnologia da Informação e Evolução Digital – Setid | Termo de Contrato, item 4 |
| Unidade central de apoio à gestão contratual | Secretaria Especializada em Compras Públicas – SecCompras | Termo de Contrato, item 3 |
| Unidade compradora | TCU, UASG 030001 | PNCP |
| Assinatura | 10/11/2026 (PNCP); assinatura digital da contratada em 05/11/2026 | PNCP; Termo de Contrato, p. 19 |
| Vigência | 24 meses contados da assinatura: 10/11/2026 a 09/11/2028 | Termo de Contrato, 13.1 e cláusula 19; PNCP |
| Início da prestação dos serviços técnicos | **não consta dos documentos públicos** (o Edital, Anexo I, 5.104, conta a vigência dos serviços técnicos "a partir do início da prestação dos serviços") | pendência |
| Edital | documento e-TCU 081.048.659-9, autenticidade 81048659 | Edital, rodapé |
| Termo de Contrato | autenticidade 81370044 | Termo de Contrato, rodapé |
| Fonte dos dados operacionais | CA Service Desk Manager (SDM) | Edital, Anexo III, 2.2.1 e 3.1.3 |

A unidade gestora vem do Termo de Contrato assinado. Na minuta do Edital (Anexo VII, p. 134) o campo é um marcador
(`[unidade gestora – inciso XXI do art. 2º da Portaria-TCU n. 122/2023]`); por isso a minuta não serve de prova.
Não confundir unidade gestora (Segedam), unidade fiscalizadora (Setid) e unidade compradora (UASG 030001).

## 2. Fontes oficiais e validação dos links

Validação feita em 11/12/2026 (leitura das páginas e das APIs públicas do PNCP; o PDF do contrato foi baixado do PNCP e lido).

| Documento | Endereço | Estado |
|---|---|---|
| Edital — PNCP | <https://pncp.gov.br/app/editais/00414607000118/2026/292> | **Confirmado** pela API pública (`/api/consulta/v1/orgaos/00414607000118/compras/2026/292`): compra 63/2026, Pregão Eletrônico, processo 010.381/2025-2, UASG 030001, objeto de proteção de dados. A página web é um aplicativo JavaScript e não pôde ser lida diretamente. |
| Acompanhamento — Compras.gov.br | <https://cnetmobile.estaleiro.serpro.gov.br/comprasnet-web/public/compras/acompanhamento-compra?compra=03000105000632026> | **Não verificado** pelo conteúdo (página JavaScript sem texto). É o `linkSistemaOrigem` informado pelo próprio PNCP para a compra 292/2026, o que indica correspondência, mas o conteúdo não foi lido. |
| Registro do contrato — PNCP | <https://pncp.gov.br/app/contratos/00414607000118/2026/405> | **Confirmado** pela API (`/api/pncp/v1/orgaos/00414607000118/contratos/2026/405`): contrato 44/2026, PROTECT4, CNPJ 06266214000190, processo 010.381/2025-2, vigência 10/11/2026 a 09/11/2028, controle PNCP 00414607000118-2-000405/2026. |
| Termo de Contrato — PDF no PNCP | <https://pncp.gov.br/pncp-api/v1/orgaos/00414607000118/contratos/2026/405/arquivos/1> | **Confirmado**: PDF "Contrato 44-2026", Termo de Contrato n. 44/2026, lido integralmente (19 páginas). |
| Contrato anterior (A2B) — Contrata TCU | <https://contas.tcu.gov.br/contrata2/web/externo/consultaPublicaTermoContratual.xhtml?code=15942> | **Confirmado**: CONTRATO nº 34/2020 SEGEDAM, fornecedor PROTECT4 (mesmo CNPJ), "Prestação de serviços gerenciados de proteção de dados", vigência 25/11/2020 a 24/11/2025, vigência máxima 24/11/2026, unidade fiscalizadora Setid, Pregão Eletrônico 56/2020. |
| Contrata TCU do Contrato 44/2026 | — | **Não encontrado.** A página do termo 15942 não revela como os códigos são atribuídos; nenhum endereço específico foi confirmado e nenhum código foi adivinhado. |

A página Documentação do painel deve usar os quatro endereços confirmados (edital e contrato no PNCP, PDF do contrato e Contrata TCU do contrato anterior) e indicar o do Compras.gov.br como "acompanhamento da licitação", sem afirmar conteúdo não lido.

## 3. Separação A2B × Protect4

- O grupo operacional é o **mesmo**: `Fornecedores - A2B`, UUID `0xCE4FDD26D5053545BF4A11332BB07485`, por determinação do usuário.
  - Valor confirmado em quatro lugares do repositório A2B: as três consultas de `queries/` e o `.m`.
  - Confirmado também no SDM, pela consulta [`support/consulta_codigos_fornecedores.sql`](../support/consulta_codigos_fornecedores.sql): grupo ativo, userid `FornecedoresA2B`, 15 membros em 11/12/2026.
  - Não existe grupo "Protect4" no SDM.
  - Nos registros de transferência do `act_log` dos chamados do grupo, o nome de destino é sempre `Fornecedores - A2B`; não há nome histórico alternativo.
- Os dois contratos são da mesma pessoa jurídica (CNPJ 06.266.214/0001-90). O CNPJ, o nome comercial, a categoria e a conta de abertura **não** são usados para separar contratos.
- A separação é **temporal, pela abertura original do chamado** (`call_req.open_date`): `@InicioApuracaoProtect4 = 2026-11-25 00:00` (horário de Brasília), nas duas consultas, desde 11/12/2026. Só é elegível o chamado com `open_date >= 25/11/2026 00:00` que também atenda aos critérios de grupo. Evidências da data:
  - o Contrato 34/2020 tem vigência máxima até 24/11/2026 (Contrata TCU);
  - o Contrato 44/2026 foi assinado em 10/11/2026;
  - 25/11/2026 é o início do primeiro ciclo 25–24 integralmente posterior ao contrato anterior.
- **Período de sobreposição.** Entre 10/11/2026 e 24/11/2026 os dois contratos estavam vigentes. Os eventos desse intervalo ficam com a A2B. Isso é uma decisão técnica documentada, **pendente de confirmação pelo fiscal**, assim como a data efetiva de início da prestação dos serviços. Se essa data mudar, basta alterar a declaração `@InicioApuracaoProtect4` nas duas consultas.
- **Exemplos de pertencimento** (todos conferidos no SDM, seção 13, validação 14):

  | Caso | Contrato | Nos painéis |
  |---|---|---|
  | aberto em 24/11/2026 23:59:59 | 34/2020 (A2B) | fora da Protect4 |
  | aberto em 25/11/2026 00:00:00 | 44/2026 (Protect4) | elegível |
  | aberto em 23/11/2026 e encerrado em 27/11/2026 | 34/2020 (A2B) | o encerramento fica fora dos dois painéis (o da A2B está congelado em 24/11/2026) |
  | aberto depois do corte em outro núcleo e transferido para o grupo | 44/2026 | elegível (ex.: 1751064) |
  | aberto depois do corte e nunca no grupo | — | excluído (4 362 chamados conferidos, nenhum na saída) |
  | reentrada no grupo | o da abertura | reentrar não muda o contrato nem reinicia o relógio |

- **Chamado aberto no contrato anterior e encerrado no novo.** Pertence à A2B. Não entra na Protect4: nem o encerramento, nem parte do tempo. O tempo não é dividido entre contratos.
  - Até 10/12/2026 esses chamados entravam na apuração pelo fechamento (31 dos 104 do ciclo 25/11–24/12/2026, marcados por `Posse antes do início da apuração`). Desde 11/12/2026 ficam fora; a lista está em diagnóstico separado, fora do Git.
  - A coluna `Posse antes do início da apuração` continua na saída e agora vale sempre `Não`: quem foi aberto depois do corte não pode ter tido posse antes dele.
- **Registrado.** O ciclo é o da **primeira** entrada no grupo, e o chamado só é registro da Protect4 se a abertura original for a partir de 25/11/2026. Um chamado aberto antes do corte é do Contrato 34/2020, mesmo que entre no grupo pela primeira vez depois.
- **Painel A2B.** Congelado no histórico de 25/11/2025 a 24/11/2026, pela abertura e pelo fechamento (repositório `Extracao_de_dados_A2B`). Nenhum chamado sai de um painel para o outro.

## 4. Ciclo de apuração

| | A2B (Contrato 34/2020) | Protect4 (Contrato 44/2026) |
|---|---|---|
| Ciclo | dia 24 a dia 23 do mês seguinte | dia 25 a dia 24 do mês seguinte |
| Intervalo SQL | semiaberto | semiaberto: `DataEvento >= InicioCiclo AND DataEvento < InicioCicloSeguinte`, início às 00:00 do dia 25 (Brasília) |
| Quantidade no Power BI | 12 ciclos completos; ciclo em andamento excluído | o painel mostra até 12 ciclos **incluindo o ciclo em andamento**, nunca antes de 25/11/2026; desde 14/12/2026 o modelo guarda todos os ciclos desde 25/11/2026 (`powerbi/powerbi-query.md`, Histórico físico e janela de 12 ciclos) |
| Data que define o ciclo | `close_date` | apuração: `close_date` (`@DataReferencia = FECHAMENTO`); volumetria: data do evento (primeira entrada ou fechamento) |

Por que a Protect4 inclui o ciclo em andamento: o primeiro ciclo do contrato (25/11/2026 a 24/12/2026) ainda estava em andamento em 11/12/2026. Com a regra da A2B, o painel ficaria vazio até 25/12/2026. As linhas trazem `Situação do Ciclo` = `Em andamento` ou `Encerrado`, para que o painel distinga um resultado parcial de um fechado. É uma decisão técnica, reversível pela cláusula `DATEADD(MONTH, 1, @InicioCicloAtual)` do bloco PERIODO POWER BI.

**Mês de referência do contrato × ciclo do painel.** O contrato mede pelo mês-calendário:
- Edital, Anexo III, 2.2: "desde o primeiro dia às 00:00:00 até o último dia às 23:59:59 do mês";
- Termo de Contrato, 46.3, p. 10: marco periódico de adimplemento no último dia de cada mês-calendário.

O ciclo 25–24 é a convenção de acompanhamento definida pelo usuário. **Os totais por ciclo do painel não são, portanto, os valores do mês de referência do faturamento.** A divergência está registrada e não foi resolvida silenciosamente.

**Competência financeira, em visão separada (desde 11/12/2026).** As duas consultas trazem, além do ciclo, três colunas de mês-calendário, pela mesma data do ciclo (fechamento na apuração; data do evento na volumetria):

| Coluna | Conteúdo |
|---|---|
| `Competência` | primeiro dia do mês-calendário (data) |
| `Competência (mês)` | rótulo `MM/AAAA` |
| `Situação da Competência` | `Completa`; `Em andamento`; `Parcial: apuração começa em 25/11/2026`; `Parcial: início fora do período carregado`; `Parcial: fim fora do período carregado` |

- O seletor operacional continua sendo o ciclo 25–24. A competência é uma visão à parte, para conferência com o mês de referência do contrato.
- **Só uma competência `Completa` tem o total do mês inteiro.** O período carregado é feito de ciclos 25–24, então os meses das pontas podem estar incompletos, e a coluna diz por quê.
- **11/2026 nunca será completa nesta apuração.** Pela regra do usuário, só entram chamados abertos a partir de 25/11/2026. O Contrato 44/2026 foi assinado em 10/11/2026: se a fiscalização atribuir financeiramente ao novo contrato algum evento de 10/11 a 24/11/2026, essa atribuição diverge da regra operacional do painel. A divergência fica registrada aqui e não foi resolvida.
- Nem a competência nem o ciclo são o **valor a faturar**: o painel não calcula FADI, FAVR, ordens de serviço, teto de 30% nem IRAMD/IRAMS (seção 6).
- Ciclo 25/11–24/12/2026, conferido em 11/12/2026: apuração com 18 chamados em 11/2026 (parcial) e 55 em 12/2026 (em andamento); volumetria com 33 + 72 registrados e 18 + 55 encerrados. As demais colunas ficaram idênticas.

Casos testados (seção 13): virada de mês, de ano, fevereiro, 29/02/2028, conversão UTC→Brasília (UTC 00:30 do dia 25 ainda é dia 24 em Brasília) e janela de 12 ciclos limitada a 25/11/2026. Brasília é UTC−3 fixo desde 2019 (sem horário de verão).

## 5. Matriz de SLA (nove combinações)

Fonte: Edital, **Anexo III — Níveis Mínimos de Serviço**:
- **Tabela 1** "Acordos a ser atendidos pela contratada" (p. 60);
- **Tabela 2** "Fatores de abatimento" (p. 62).

A referência dada no pedido ("seção 16, Quadro 28") não foi localizada com esse nome no edital local. Os valores da matriz informada pelo usuário são **idênticos** aos da Tabela 1, combinação a combinação, inclusive a cobertura. Não há divergência de conteúdo, só de rótulo.

| Tipo SDM | Prioridade | Resposta inicial (meta FAIA) | s | Resolução (meta FARC) | s | Cobertura (`Contagem`) | Fator FAIA (%/h) | Fator FARC (%/h) |
|---|---:|---|---:|---|---:|---|---:|---:|
| I | 1 | 15 min | 900 | 4 h | 14 400 | 24x7 | 0,4 | 0,4 |
| I | 2 | 15 min | 900 | 12 h | 43 200 | 24x7 | 0,4 | 0,4 |
| I | 3 | 4 h | 14 400 | 24 h | 86 400 | Horário TCU | 0,4 | 0,2 |
| I | 4 | 8 h | 28 800 | 36 h | 129 600 | Horário TCU | 0,4 | 0,2 |
| R | 1 | 15 min | 900 | 12 h | 43 200 | 24x7 | 0,4 | 0,4 |
| R | 2 | 15 min | 900 | 12 h | 43 200 | Horário TCU | 0,4 | 0,4 |
| R | 3 | 8 h | 28 800 | 24 h | 86 400 | Horário TCU | 0,4 | 0,2 |
| R | 4 | 12 h | 43 200 | 180 h | 648 000 | Horário TCU | 0,4 | 0,2 |
| R | 5 | 24 h | 86 400 | 360 h | 1 296 000 | Horário TCU | 0,4 | 0,2 |

- Cadastro em `#P4_Parametros`, chave primária (Tipo, Prioridade): uma linha por combinação, JOIN sem multiplicação.
- **Incidente P2 = 24x7; Solicitação P2 = Horário TCU** (mesmas metas, coberturas diferentes). Incidente P4 resolve em 36 h; Solicitação P4 em 180 h; Solicitação P5 em 360 h.
- **Horário TCU** (Anexo III 1.2.4 e 3.1.13): 08:00 às 20:00, segunda a sexta, dias úteis. Feriados e pontos facultativos vêm de `docs/feriados.txt`. O edital não define a lista de feriados: ela é o calendário do TCU já usado nos outros painéis.
- **24x7** (3.1.14): 00:00:00 a 23:59:59, ininterrupto, inclusive fins de semana e feriados.
- **Sem SLA contratual**: Incidente P5, prioridade fora de 1–5 e Problema não constam da Tabela 1.
  - Na apuração, I/R sem linha na tabela saem com `Meta Resposta (h)`, `Meta Resolução (h)` e `Contagem` = `Sem SLA contratual`. Excesso, nHR, FAIA e FARC ficam **nulos**: nunca zero, nunca herdados da A2B.
  - Problema não tem meta e fica fora da apuração, mas continua na volumetria.
  - No período testado houve 1 chamado sem SLA (Solicitação com prioridade 0) e nenhum Incidente P5.
- A Tabela 2 também traz "Ordem de Serviço" (FAIA 4%, FARC 2%) e FADI (4%). Ordens de serviço não são chamados do SDM e não são apuradas aqui.
- **Durações**: texto `[h]:mm:ss` sem virar o dia (`180:00:00`, `360:00:00`); valores numéricos em segundos nas colunas auxiliares `(s)`.

## 6. Indicadores do contrato e o que é calculado

| Indicador | Definição (Anexo III) | Calculável pelo SDM? | Nesta implementação |
|---|---|---|---|
| FAIA | 1.3.1, Eq. 1–3: Σ(Max(Tin, Tm) − Tm) × fator, por item, tipo e prioridade | sim | por chamado: `Primeiro Atendimento Excedido`, `nHR_FAIA`, `FAIA` |
| FARC | 1.3.2, Eq. 4–6: Σ(Max(Tsol, Tm) − Tm) × fator | sim | por chamado: `Tempo Atendimento Excedido`, `nHR_FARC`, `FARC` |
| FADI | 1.3.3, Eq. 8–10: indisponibilidade × fator, teto 30% | **não**: depende do Zabbix (2.2.2, 4) | não calculado |
| FAVR | 1.3.4, Eq. 7, item 5: violações aplicadas pelos fiscais por e-mail | **não**: depende das notificações dos fiscais (2.2.3) | não calculado |
| Ordem de Serviço | Tabela 2 | **não**: não é chamado do SDM | não calculado |
| Abatimento por item, total, teto de 30%, VMA | 2.6–2.7, Eq. 11–16 | **não**: depende de valores mensais por item e dos demais indicadores | não calculado |
| IRAMD / IRAMS | 2.8–2.11, Eq. 17–22 | **não**: dependem do FADI e dos índices por item | não calculado |

O painel mostra **índices por chamado e somas por ciclo**. Ele não calcula o valor a pagar nem o teto de 30%.

## 7. Mecânica de cálculo por chamado

É a mesma da Virtual TI, aprovada pelo usuário para o mesmo modelo de NMS do TCU. A Virtual TI usa o motor da Decision adaptado à posse do grupo: ver `Extracao_de_dados_Virtual/docs/virtual-calculation.md`, seções 4 a 7. Aqui só a posse muda: grupo `Fornecedores - A2B`.

- **Escopo da apuração**: tipos I e R, `close_date` no período, status terminal pelo código (`CL`, `CLD`, `CLUNRSLV`, `CNCL`, `ATGR`, `END`, `PC`, `RE`, `VARES`), grupo **no fechamento** = A2B.
- **Posse**: janelas em que o chamado esteve no grupo, pela linha do tempo de transferências. Reentrada religa; tempo em outro grupo não conta.
- **Primeiro atendimento (`Data Captura`)**: primeira passagem para "Em andamento" na posse. Sem ela, a primeira atividade na posse; sem atividade, a entrada.
- **`Tempo Primeiro Atendimento`**: posse até a captura, menos o tempo em "Agendado".
- **`Tempo de Atendimento`**: posse até a resolução, só em status ativos ("Em andamento", "Aberto, aguarda atendimento", "Reaberto"). Os demais pausam e vão para `Tempo Suspenso`.
- **Excesso**: 24x7 sobre o tempo corrido; Horário TCU sobre as horas dentro do Horário TCU. `nHR` = excesso/3600 com 2 casas; `FAIA`/`FARC` = quociente cheio × fator, com 2 casas, no padrão decimal da Decision.

## 8. Registrados e encerrados

Uma única população canônica, `consulta_protect4_registrados_encerrados.sql`, com uma linha por SDM em cada população. Todas as páginas de volumetria leem essas linhas.

- **Registrado**: primeira entrada no grupo.
  - Se o chamado foi aberto diretamente no grupo, vale a data de abertura. O grupo inicial é a origem da primeira transferência de grupo; sem transferência, o grupo atual.
  - Se foi transferido para o grupo, vale a data da primeira transferência para ele.
  - Reentrada nunca gera novo registro.
  - Não depende de o chamado continuar no grupo nem de ter sido encerrado.
- **Encerrado**: `close_date` no ciclo, status terminal (mesma lista da apuração) e grupo **no fechamento** = A2B. Ter passado pelo grupo não basta, e o registro não precisa ter sido no mesmo ciclo.
- **Datas preservadas**: `Data de Abertura` (abertura original), `Data Entrada Grupo` (primeira entrada), `Data de Encerramento Total do Chamado` (`close_date`) e `Data do Evento` (a data que define a população e o ciclo).
- **Movimentação**: `Chamados` (= 1 por linha) conta chamados. `Transferências para o grupo no período` conta **eventos** de entrada no ciclo. Os dois números não se confundem.
- **Tipos**: todos os do SDM, sem exclusão (Incidente, Solicitação, Problema; outro tipo aparece como "Outro/Não mapeado").
- **Categorias**: nome original do SDM; sem categoria aparece como `(Sem categoria)`.
- **Coerência**: os encerrados I/R da volumetria são exatamente a população da apuração (104 = 104 no ciclo 25/11–24/12/2026, mesmos SDM).

## 9. Colunas da apuração: Decision × Protect4

Referência estrutural: a tabela visível da página Apuração do painel Decision (visual `fd8c74a2d452a6b57ea3`, extraído do PBIP vigente). **A Decision tem uma única tabela**, com o bloco FAIA seguido do bloco FARC, e não duas. A Protect4 segue a mesma estrutura. Os nomes e a semântica vêm de `Extracao_de_dados_Decision/queries/consulta_faia_farc_painel.sql`, seção [11].

Colunas acrescentadas, com os nomes reais da Virtual TI (`Extracao_de_dados_Virtual/queries/consulta_virtual_ti_faia_farc.sql`, seção [12]):
- `Meta Resposta (h)` e `Contagem` (a "Cobertura" da Tabela 1), logo depois de `Tempo Primeiro Atendimento`;
- `Meta Resolução (h)`, logo depois de `Tempo de Atendimento`.

`Contagem` aparece uma única vez porque a tabela é única e a cobertura é a mesma para FAIA e FARC (chave Tipo + Prioridade). A Decision já tinha `Meta Primeiro Atendimento` e `Meta Atendimento`, mas elas trazem a **situação** (`Atende`/`Não Atende`), não a duração. Por isso foram mantidas e as metas em horas foram acrescentadas sem duplicá-las.

| Ordem | Coluna na Decision | Coluna na Protect4 | Fonte na Protect4 | Tipo |
|---:|---|---|---|---|
| 1 | SDM | SDM | `call_req.ref_num` | texto |
| 2 | Categoria | Categoria | `prob_ctg.sym` | texto |
| 3 | Resumo | Resumo | `call_req.summary` | texto |
| 4 | Item de Configuração | Item de Configuração | `ca_owned_resource.resource_name` | texto |
| 5 | Tipo Chamado | Tipo Chamado | `call_req.type` (Incidente/Solicitação) | texto |
| 6 | Responsável Abertura | Responsável Abertura | `call_req.log_agent` → `ca_contact` | texto |
| 7 | Responsável Atendimento | Responsável Atendimento | `call_req.assignee` → `ca_contact` | texto |
| 8 | Severidade | Severidade | `call_req.priority` ("1 - Máxima"…) | texto |
| 9 | Status | Status | `cr_stat.sym` | texto |
| 10 | Indicador Reabertura | Indicador Reabertura | `act_log` (reabertura) | texto |
| 11 | Data de Abertura | Data de Abertura | `call_req.open_date` (Brasília) | data/hora |
| 12 | Data Entrada Grupo Decision | Data Entrada Grupo Protect4 ✎ | primeira entrada no grupo A2B | data/hora |
| 13 | Data Captura | Data Captura | primeiro atendimento na posse | data/hora |
| 14 | Tempo Primeiro Atendimento | Tempo Primeiro Atendimento | Tini | texto [h]:mm:ss |
| — | — | **Meta Resposta (h)** (adicional, Virtual TI) | Tabela 1, resposta inicial | texto [h]:mm:ss |
| — | — | **Contagem** (adicional, Virtual TI; "Cobertura") | Tabela 1, cobertura | texto |
| 15 | Meta Primeiro Atendimento | Meta Primeiro Atendimento | Atende / Não Atende / N/A / Sem SLA contratual | texto |
| 16 | Primeiro Atendimento Excedido | Primeiro Atendimento Excedido | excesso de resposta | texto [h]:mm:ss |
| 17 | nHR_FAIA | nHR_FAIA | excesso/3600 | decimal(18,2) |
| 18 | FAIA | FAIA | quociente × fator FAIA | decimal(18,2) |
| 19 | Data de Encerramento Decision | Data de Encerramento Protect4 ✎ | último encerramento (homologação/SOLN) na posse do grupo | data/hora |
| 20 | Data Resolução | Data Resolução | `resolve_date` (ou último RE) | data/hora |
| 21 | Data de Encerramento Total do Chamado | Data de Encerramento Total do Chamado | `close_date` | data/hora |
| 22 | Tempo Total Decision | Tempo Total Protect4 ✎ | posse total até a resolução | texto [h]:mm:ss |
| 23 | Tempo Suspenso | Tempo Suspenso | posse em status que pausam | texto [h]:mm:ss |
| 24 | Tempo de Atendimento | Tempo de Atendimento | Tsol | texto [h]:mm:ss |
| — | — | **Meta Resolução (h)** (adicional, Virtual TI) | Tabela 1, resolução | texto [h]:mm:ss |
| 25 | Meta Atendimento | Meta Atendimento | Atende / Não Atende / N/A / Sem SLA contratual | texto |
| 26 | Tempo Atendimento Excedido | Tempo Atendimento Excedido | excesso de resolução | texto [h]:mm:ss |
| 27 | nHR_FARC | nHR_FARC | excesso/3600 | decimal(18,2) |
| 28 | FARC | FARC | quociente × fator FARC | decimal(18,2) |
| 29 | Acordo Prazo | Acordo Prazo | `-` (como na Decision) | texto |
| 30 | Acordo Qualidade | Acordo Qualidade | `-` | texto |
| 31 | Justificativa | Justificativa | `-` | texto |

As 31 colunas da Decision estão presentes, na mesma ordem relativa e com os mesmos nomes, exceto as três marcadas com ✎; nenhuma foi perdida (conferido no resultado executado: 51 colunas = 31 + 3 adicionais + 17 auxiliares).

Colunas auxiliares no fim do resultado, que não vão para a tabela visível:
- ciclo: `Início do Ciclo`, `Fim do Ciclo`, `Ciclo`, `Situação do Ciclo`;
- competência (mês-calendário, seção 4): `Competência`, `Competência (mês)`, `Situação da Competência`;
- `Prioridade (número)`, `Fator FAIA`, `Fator FARC`;
- durações em segundos: `Tempo Primeiro Atendimento (s)`, `Meta Resposta (s)`, `Primeiro Atendimento Excedido (s)`, `Tempo de Atendimento (s)`, `Meta Resolução (s)`, `Tempo Atendimento Excedido (s)`;
- `Posse antes do início da apuração`.

✎ **Colunas renomeadas por decisão do usuário (11/12/2026).** Os três nomes da Decision que continham a palavra "Decision" saem com "Protect4": `Data Entrada Grupo Decision` → `Data Entrada Grupo Protect4`, `Data de Encerramento Decision` → `Data de Encerramento Protect4` e `Tempo Total Decision` → `Tempo Total Protect4`. Só o nome mudou; fonte, regra e tipo continuam os mesmos. A renomeação vale para o SQL, o `.m`, o modelo, os visuais e a documentação.

Na Virtual TI os nomes equivalentes são outros (`ID Chamado`, `Tini (h)`, `Tsol (h)` etc.). Para a Protect4 valeu a regra do pedido: estrutura e nomes da Decision, e da Virtual TI só as colunas de meta e cobertura.

## 10. Matriz comparativa: Contrato 34/2020 (A2B) × Contrato 44/2026 (Protect4)

As regras da A2B foram lidas das consultas vigentes de `Extracao_de_dados_A2B` (seção [S.1] de `consulta_faia_farc_painel.sql`). A origem documental anotada nelas é "SLA por Severidade.png"; o contrato de 2020 não está na pasta local.

| Regra | A2B (34/2020) — implementação vigente | Protect4 (44/2026) | Fundamento Protect4 |
|---|---|---|---|
| Chave do SLA | só severidade (P1–P5); Problema usa a mesma meta | Tipo + Prioridade (9 combinações); Problema e Incidente P5 sem SLA | Anexo III, Tabela 1, p. 60 |
| Resposta inicial | P1 15 min; P2 60 min; P3/P4 4 h; P5 12 h | I: 15 min/15 min/4 h/8 h; R: 15 min/15 min/8 h/12 h/24 h | Tabela 1 |
| Resolução | P1 12 h; P2 24 h; P3/P4 36 h; P5 360 h | I: 4/12/24/36 h; R: 12/12/24/180/360 h | Tabela 1 |
| Cobertura | P1/P2 corrida; P3–P5 comercial | I1, I2, R1: 24x7; demais: Horário TCU | Tabela 1; 1.2.4 |
| Horário comercial | 08–20, dias úteis | 08–20, segunda a sexta, dias úteis | 1.2.4; 3.1.13 |
| Fator FAIA | 0,1 por hora | 0,4 por hora (todas) | Tabela 2, p. 62 |
| Fator FARC | 0,3 por hora | 0,4 (P1/P2); 0,2 (P3–P5) | Tabela 2 |
| Fração de hora | proporcional, 2 casas | proporcional, 2 casas ("até duas casas decimais") | 1.3.1; 1.3.2 |
| Teto de abatimento | — | 30% do valor mensal (não calculado no painel) | 2.7, Eq. 14–16, p. 68 |
| FADI / FAVR / IRAMD / IRAMS | — | previstos; não calculáveis só pelo SDM | 1.3.3–1.3.4; 2.8–2.11 |
| Ciclo | 24 a 23 | 25 a 24 (painel); mês-calendário no contrato | decisão do usuário; 2.2; contrato 46.3 |
| Tipos apurados | I, R, P | I, R | Tabela 1 |
| Marcos (texto do contrato) | — | T0 registro; T1 analista no campo "responsável"; T2 resolução | 3.1.6–3.1.8, p. 70–71 |
| Marcos implementados | entrada no grupo; 1º "Em andamento"; motores de rotina A2B | posse do grupo; 1º "Em andamento"; tempo ativo (mecânica da Virtual TI) | ver seção 11 |
| Rotinas especiais | Passagem de turno / Job Summary Report: abertura→fechamento | **não** (sem previsão no Anexo III) | — |
| Suspensão | pausas operacionais | homologação e suspensão justificada não contam (3.1.8); suspensão só com anuência do TCU (3.4) | 3.1.8 |
| Reabertura | linha do tempo operacional | reaberto pelos fiscais; prioridade +1 e prazos recontados (3.8.3) | 3.8, p. 78 |
| Reclassificação | prioridade gravada | só pelo TCU; chamado original suspenso até o novo (3.5) | 3.5, p. 77 |

As regras do Contrato 34/2020 **não** foram copiadas para a Protect4.

## 11. Diferenças em relação ao texto do contrato

São decisões operacionais herdadas da Virtual TI, para o mesmo modelo de NMS do TCU, e **pendentes de validação do usuário/fiscal** para a Protect4:

| Ponto | Texto do Anexo III | Consulta |
|---|---|---|
| Primeiro atendimento (T1) | horário em que o chamado foi assinado por analista da contratada no campo "responsável" (3.1.6 ii); resposta = T1 − T0 (3.1.7) | 1º "Em andamento" na posse do grupo; `Tempo Primeiro Atendimento` = posse até ele, sem o "Agendado" |
| Início da contagem | registro do chamado, T0 (3.1.6 i) | primeira entrada no grupo; tempo em outro grupo não conta |
| Tempo de resolução | T0 a T2, sem homologação e suspensão justificada (3.1.8) | posse do grupo em status ativo até a resolução |
| Reclassificação | 3.5 | prioridade gravada no chamado |
| Reabertura | prioridade +1 e prazos recontados (3.8.3) | linha do tempo operacional; prioridade gravada |
| Período de medição | mês-calendário (2.2) | ciclo 25–24 (decisão do usuário) |

## 12. O que não foi herdado do COI

Nenhuma regra do COI foi transplantada. As consultas da Protect4 **não** contêm:
- roster ou membros;
- `TipoAutomacaoCOI` ou `AUTOMACAO_TASK_SCHEDULER`;
- `#GrupoTaskSched` ou as classificações Task Scheduler / SESUC, Zabbix Monitor, Robô COI / Copilot Studio e "Não automatizado";
- filtro por `log_agent`, filtro `NOT IN` de contas técnicas ou tratamento especial de `ServiceDesk`, `usr_automacoes` ou `sesuc_auto`.

O `act_log` só é usado para a linha do tempo de grupo e de status, que é o uso legítimo. Testes executados na seção 13.

## 13. Validações executadas

Todas executadas no SQL Server `bdados-14r`/`mdb` (somente leitura) em 11/12/2026. Os resultados ficaram fora do repositório.

| # | Validação | Resultado |
|---|---|---|
| 1 | Apuração, ciclo 25/11–24/12/2026 | 104 linhas, 104 SDM distintos, 48 colunas |
| 2 | Matriz de SLA na saída (metas, cobertura, fatores por Tipo + Prioridade) | 0 erros no ciclo; 0 erros em 2 643 chamados de uma cópia de teste com 12 ciclos (25/11/2025–24/12/2026, só para exercitar as 9 combinações; essa cópia não muda o marco real do contrato) |
| 3 | Excesso recalculado: 24x7 sobre o tempo corrido; Horário TCU sobre as horas comerciais | 0 divergências em 2 643 chamados |
| 4 | Cobertura: Solicitação P2 (Horário TCU) × Incidente P2 (24x7) | SDM 1667426 (Solicitação P2): entrada 01/01/2026 00:00 (feriado), captura 06:02. Tempo corrido 6h02, Horário TCU 0 s, excesso 0. Como Incidente P2 (24x7), o mesmo tempo daria 5h47 de excesso. SDM 1660806: entrada segunda-feira 00:00, captura 06:19, Horário TCU 0 s. Incidentes P1/P2 em fim de semana e feriado contam o tempo corrido (ex.: 1651013, 1663364). |
| 5 | Metas acima de 24 h | `180:00:00` e `360:00:00` exibidas sem virar o dia (Solicitação P4/P5) |
| 6 | Sem SLA | 1 chamado (prioridade 0): `Sem SLA contratual`, FAIA/FARC nulos |
| 7 | Volumetria do ciclo | 105 registrados e 104 encerrados, uma linha por SDM em cada população |
| 8 | Encerrados I/R × apuração | conjuntos idênticos (104 = 104) |
| 9 | Pertencimento independente da conta | `ServiceDesk` aberto direto no grupo: entra (57). `usr_automacoes`, `sesuc_auto` e `ServiceDesk` transferidos para o grupo: entram na primeira entrada. 1 363 chamados de contas técnicas em outras filas, sem entrada na A2B: 0 incluídos. Reentradas (1753799 com 2 entradas, 1738877 com 6): uma linha por população. |
| 10 | Ciclos | 8/8 casos (virada de mês e de ano, fevereiro, 29/02/2028, UTC→Brasília); janela de 12 ciclos limitada a 25/11/2026 |
| 11 | Variante Power BI (blocos de período trocados como no gerador) | resultado idêntico à referência nas duas consultas; janela efetiva [25/11/2026, 25/12/2026) |
| 12 | `tools/verificar_feriados.ps1` | calendário válido e idêntico aos 3 repositórios irmãos; `.m` em dia com o SQL |
| 13 | `support/consulta_codigos_fornecedores.sql` antes e depois da renomeação | mesmo hash de conteúdo e resultado idêntico (142 linhas) |
| 15 | T1 do edital (atribuição no campo "responsável", log `TR` "Transferir Responsável de '' para '…'" na posse) × T1 implementado (1º "Em andamento") | ciclo 25/11–24/12/2026, 73 chamados: 61 no mesmo segundo; 11 com a atribuição 1 s depois; 1 (1751789) com a atribuição 7 min antes. Só o excesso de 1751851 muda (+1 s). FAIA total 1,13 nos dois critérios. |
| 16 | Nove combinações em dados reais | cópia de teste com 12 ciclos (2 643 chamados): I1 40, I2 883, I3 82, I4 1, R1 35, R2 33, R3 1 492, R4 53, R5 23, sem SLA 1. Há excessos de FAIA em I2 e R2 e de FARC em I1, I2, R1, R2 e R3. Ciclo atual: I2 16, I3 2, R2 3, R3 52. |
| 17 | Suspensão | 57 de 73 chamados têm `Tempo Suspenso` > 0. O SDM registra 73 `SLADELAY` e 35 `SLARESUME` nesses chamados, mas não registra se a suspensão foi justificada e aceita pelo TCU (3.4). |
| 18 | Competência (mês-calendário) | apuração 73 = 18 (11/2026, parcial) + 55 (12/2026, em andamento); volumetria 105 registrados = 33 + 72, 73 encerrados = 18 + 55; demais colunas idênticas. |
| 14 | Corte pela abertura original (11/12/2026) | Apuração do ciclo 25/11–24/12/2026: 104 → 73 linhas; os 31 que saem são todos `Posse antes = Sim`; as 73 restantes ficam idênticas em todas as colunas. FAIA total 1,31 → 1,13; FARC total 8,24 → 0,15. Volumetria: Registrado 105 → 105, Encerrado 104 → 73; encerrados I/R = apuração (73). Borda sintética: 23:59:59 → A2B; 00:00:00 e 00:00:01 → Protect4. Casos reais: 1750575 e 1750589 (abertos em 24/11) fora; 1750602 e 1750685 (25/11) dentro; 1750083 (aberto 23/11, encerrado 27/11) fora; 1753799 (reentrada) uma linha por população; 1738877 fora. 33 chamados do grupo abertos antes e encerrados depois do corte: nenhum na saída. |
| 19 | Painel no Power BI Desktop | Primeira atualização igual às consultas: 73 linhas na apuração, 105 registrados e 73 encerrados, FAIA 1,13, nenhuma abertura antes do corte. Marcadores aplicados no Desktop: Por Categoria nos dois sentidos, Visão Geral de Gráfico para Tabela (`powerbi/powerbi-query.md`). |
| 20 | Atualização incremental (partição por `Início do Ciclo`) | Referência em 4 partições pela data do evento: união = carga completa em todas as colunas (apuração 78, volumetria 184), sem linha fora da partição; partição sem dados volta vazia. Variante Power BI com `@RangeStart`/`@RangeEnd`: [2020, 2100) e novembro/2026 = completa; outubro e dezembro/2026 vazias; bordas 25/11 00:00 (dentro) e 26/11 00:00 (fora). Cópia de teste com o corte em 25/08/2026 (4 ciclos): cada mês trouxe um ciclo inteiro; união = completa (707 e 1 463 linhas). Referência idêntica, byte a byte, à versão anterior. Desktop com parâmetros e política: 78 e 184 linhas, iguais ao SQL (`powerbi/powerbi-query.md`). |

**Não executado**:
- clique dos botões no Desktop (Ctrl+clique): a ligação de cada botão a página ou marcador foi conferida só nos arquivos do projeto;
- publicação no serviço;
- criação das partições pela política de atualização incremental, que só roda no serviço. No Desktop, aplicar a política pelo ponto XMLA local falha quando a partição usa fonte com credencial.

Ver a seção 14.

## 14. Limitações e pendências

1. ~~Painel Power BI e Figma da Protect4 não construídos~~: construídos em 11/12/2026. São os sete frames da página Protect4 do Figma e as sete páginas no Power BI, descritas em `powerbi/powerbi-query.md`. PBIP e PBIX ficam fora do Git. Falta testar o clique dos botões no Desktop e publicar no serviço; publicar depende de autorização.
2. **Início efetivo da prestação dos serviços** e tratamento do período de sobreposição (10/11–24/11/2026): confirmar com o fiscal (seção 3).
3. **Mês-calendário × ciclo 25–24**: os totais por ciclo não equivalem ao mês de referência do faturamento. A competência está disponível em visão separada (seção 4).
4. **Marcos T0/T1/T2, suspensão, reclassificação e reabertura**: a mecânica operacional diverge do texto literal (seções 11 e 15). A diferença de T1 foi medida e não muda o FAIA no ciclo atual.
5. **Calendário de feriados**: `docs/feriados.txt` só tem datas com ano para 2025 e 2026. Os feriados móveis e pontos facultativos de 2027 e 2028 (o contrato vai até 09/11/2028) precisam ser incluídos no calendário compartilhado antes que os ciclos alcancem essas datas. Em 14/12/2026 a Portaria-TCU de 2027 ainda não estava publicada (busca no Boletim do TCU); nenhuma data foi cadastrada por estimativa. A Portaria-TCU nº 152/2026 (BTCU Administrativo nº 182, 01/10/2026) mudou o ponto facultativo do Dia do Servidor de 2026 de 28/10 para 30/10; o calendário ainda tem 28/10. A Protect4 começa em 25/11/2026 e não é afetada; a correção do arquivo compartilhado depende de decisão do usuário, porque muda Virtual TI, Decision e a consulta de referência da A2B.
6. ~~Conflito de nomenclatura das três colunas com "Decision"~~: resolvido em 11/12/2026 (seção 9).
7. **Data de corte.** A data de 25/11/2026 00:00 é decisão do usuário. Se o fiscal indicar outra data de início da prestação dos serviços, basta alterar `@InicioApuracaoProtect4` nas duas consultas (seção 3).
8. **FADI, FAVR, ordens de serviço, teto de 30%, IRAMD/IRAMS**: dependem de fontes fora do SDM e não são calculados.
9. **Link do Compras.gov.br**: conteúdo não verificado (seção 2). **Contrata TCU do Contrato 44/2026**: não localizado.
10. **Atualização incremental.** Partições arquivadas não são recalculadas: `Status`, `Grupo Atual` e as colunas de situação ficam como na última atualização da partição, e um chamado reaberto e encerrado de novo em outro ciclo fica nos dois ciclos até uma atualização completa. Recomenda-se uma atualização completa depois de cada ciclo fechado (`powerbi/powerbi-query.md`, Atualização incremental). Desde 14/12/2026, `tools/reconciliar_particoes.ps1` compara cada partição com o SQL e indica quais atualizar. Na versão 4 do PBIX (14/12/2026), o modelo guarda o histórico inteiro (60 meses de retenção) e o painel mostra até 12 ciclos; as colunas de situação e a contagem de transferências são recalculadas para essa janela a cada atualização (mesma seção).

## 15. Matriz de rastreabilidade do FAIA/FARC

Edital do Pregão 63/2026 (90063/2026), Anexo III (a partir da p. 59 do PDF do edital), e Termo de Contrato 44/2026. As páginas são as do PDF do edital, conferidas em 11/12/2026. "Conforme" quer dizer que a implementação segue o texto. "Divergente" quer dizer que a implementação usa uma decisão operacional e depende de validação do fiscal.

| # | Item do edital/contrato | Página | Implementação (bloco SQL → coluna) | Evidência | Situação |
|---|---|---|---|---|---|
| 1 | Tabela 1 — metas por Tipo + Prioridade (9 combinações) | Anexo III, p. 60 | `#P4_Parametros` → `Meta Resposta (h)`, `Meta Resolução (h)` | validações 2 e 16 | conforme |
| 2 | Tabela 1 — cobertura 24x7 × Horário TCU | p. 60 | `#P4_Parametros.contagem` → `Contagem` | validações 3 e 4 | conforme |
| 3 | Tabela 2 — fatores FAIA 0,4; FARC 0,4 (P1/P2) e 0,2 (P3–P5) | p. 62 | `#P4_Parametros` → `Fator FAIA`, `Fator FARC` | validação 2 | conforme |
| 4 | 1.3.1, Eq. 1–3 — FAIA = Σ(Max(Tin, Tm) − Tm) × fator | p. 60 | `[11]` → `Primeiro Atendimento Excedido`, `nHR_FAIA`, `FAIA` | validações 3 e 5 | conforme |
| 5 | 1.3.2, Eq. 4–6 — FARC = Σ(Max(Tsol, Tm) − Tm) × fator | p. 61 | `[11]` → `Tempo Atendimento Excedido`, `nHR_FARC`, `FARC` | validações 3 e 5 | conforme |
| 6 | Fração de hora — "até duas casas decimais" | p. 60–61 | `nHR` com 2 casas; FAIA/FARC = quociente cheio × fator, 2 casas | validação 5 | conforme |
| 7 | 1.2.4 e 3.1.13 — Horário TCU: 08–20, segunda a sexta, dias úteis | p. 60; p. 72 | motor de horas úteis + `docs/feriados.txt` | validação 4; `verificar_feriados.ps1` | conforme; feriados de 2027–2028 pendentes (seção 14, item 5) |
| 8 | 3.1.14 — 24x7 ininterrupto | p. 72 | tempo corrido | validação 4 | conforme |
| 9 | 3.1.6 (i) — T0 = registro do chamado | p. 70 | primeira entrada no grupo (`Data Entrada Grupo Protect4`) | validação 9 | **divergente** para chamados transferidos de outro grupo: o tempo em outro grupo não conta (seção 11) |
| 10 | 3.1.6 (ii) e 3.1.7 — T1 = atribuição a analista no campo "responsável" | p. 70 | 1º "Em andamento" na posse (`Data Captura`) | validação 15 | **divergente** no texto, **equivalente** nos dados de 11/12/2026: 61 de 73 no mesmo segundo, 11 com 1 s de diferença, 1 com 7 min; FAIA total igual (1,13) |
| 11 | 3.1.8 — T2 = resolução; homologação e suspensão justificada não contam | p. 71 | tempo ativo até a resolução; status não ativos vão para `Tempo Suspenso` | validação 17 | **divergente**: o SDM não registra se a suspensão foi justificada e aceita pelo TCU (3.4); toda pausa de status é descontada |
| 12 | 3.4 — suspensão só com anuência do TCU | p. 76 | não verificável no SDM | validação 17 | pendente de fiscalização |
| 13 | 3.5 — reclassificação só pelo TCU; original suspenso | p. 77 | prioridade gravada no chamado | — | **divergente**; pendente de fiscalização |
| 14 | 3.8.3 — reabertura: prioridade +1 e prazos recontados | p. 79 | linha do tempo operacional; prioridade gravada | validação 9 (reentradas); 0 reaberturas no ciclo 25/11–24/12/2026 | **divergente**; pendente de fiscalização |
| 15 | Tipos sem SLA (Incidente P5, prioridade fora de 1–5, Problema) | Tabela 1 | `Sem SLA contratual`; excesso, nHR, FAIA e FARC nulos; Problema só na volumetria | validação 6 | conforme |
| 16 | 2.2 e Termo 46.3 — período de medição = mês-calendário | p. 63; Termo p. 10 | ciclo 25–24 (operacional) + `Competência` (visão separada) | validação 18 | ciclo divergente por decisão do usuário; competência disponível em visão separada |
| 17 | 1.3.3, 1.3.4, 2.6–2.11 — FADI, FAVR, OS, teto 30%, IRAMD/IRAMS | p. 61; p. 67–70 | não calculados | — | fora do SDM |
| 18 | Vigência e início da prestação (Termo 13.1; Edital Anexo I 5.104) | Termo, 13.1 | `@InicioApuracaoProtect4 = 25/11/2026`, pela abertura original | validação 14 | decisão do usuário; pendente de confirmação do fiscal |

**Divergências corrigidas nesta etapa:** separação de contratos pela abertura original (item 18; antes, chamados abertos no contrato anterior entravam pela data de fechamento) e nomes de coluna (seção 9). Nenhuma fórmula de FAIA/FARC foi alterada: as divergências 9 a 14 dependem de decisão da fiscalização e estão quantificadas acima.
