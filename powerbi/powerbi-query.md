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

## Atualização incremental

A política vale para as tabelas `Apuracao` e `Volumetria`. `Ciclo`, `Atualizacao` e `Documentacao` são pequenas e continuam com carga completa.

| | `Apuracao` | `Volumetria` |
|---|---|---|
| Coluna da partição | `Início do Ciclo` | `Início do Ciclo` |
| Data que define o ciclo da linha | encerramento total do chamado (`close_date`) | data do evento: registro (abertura no grupo ou primeira entrada) ou encerramento |
| Granularidade | mês: cada partição tem um ciclo 25–24 inteiro, o que começa no dia 25 daquele mês | igual |
| Arquivar | 12 meses | 12 meses |
| Atualizar | 3 meses | 3 meses |
| Detectar alterações | não | não |

- **Parâmetros.**
  - `RangeStart` e `RangeEnd`, tipo Data/Hora, em horário de Brasília, com intervalo semiaberto [RangeStart, RangeEnd).
  - No Desktop, valem 01/01/2020 e 01/01/2100, isto é, tudo o que a janela de 12 ciclos traz.
  - Crie os dois em Gerenciar Parâmetros antes de colar o `.m`.
- **Como o filtro chega ao SQL Server.**
  - A consulta é nativa, com tabelas temporárias, e não dobra (`EnableFolding = false`). Por isso o `.m` passa `RangeStart` e `RangeEnd` como parâmetros de `Value.NativeQuery`, e eles chegam ao SQL Server como `@RangeStart` e `@RangeEnd`.
  - O bloco de período do Power BI converte cada parâmetro no primeiro dia 25, 00:00, igual ou posterior a ele (`@ParticaoInicio` e `@ParticaoFim`), e com isso restringe `@DataInicio` e `@DataFim`.
  - A conversão de Brasília para o epoch UTC do SDM continua no SQL (+3 h), como antes.
  - Depois, o `.m` filtra de novo `Início do Ciclo` no mesmo intervalo, para que nenhuma linha caia em duas partições.
  - A linha `-- COLUNA DA PARTICAO:` do SQL-fonte indica ao gerador a coluna desse filtro.
- **O que a partição não muda.**
  - O corte contratual pela abertura original (25/11/2026) continua valendo; a partição só restringe.
  - A janela do painel, de até 12 ciclos, continua valendo. Uma partição fora dela volta vazia, sem erro.
  - O histórico anterior à partição continua sendo lido: a linha do tempo de posse, a primeira entrada no grupo e as reentradas vêm do `act_log` desde a abertura do chamado.
  - `Situação da Competência` e `Transferências para o grupo no período` usam a janela do painel (`@JanelaInicio` e `@JanelaFim`), não a partição. Dão o mesmo valor na carga completa e na partição.
- **Linhas que mudam depois de arquivadas.** O SQL só roda de novo nas três partições mais recentes. Numa partição arquivada:
  - `Status`, `Grupo Atual`, `Situação do Ciclo` e `Situação da Competência` ficam como estavam na última atualização daquela partição;
  - um chamado reaberto e encerrado de novo em ciclo posterior ganha uma linha no ciclo novo e mantém a linha antiga no ciclo arquivado. Na carga completa, só a nova aparece.
  - Para corrigir, faça uma atualização completa periódica, por exemplo depois de cada ciclo fechado, com a política desativada no ponto de extremidade XMLA, ou publique de novo. A conferência "Sem duplicidade" (página Documentação, item 7) aponta o caso.
- **Do dia 25 ao fim do mês.**
  - A janela da consulta anda no dia 25, mas o serviço só descarta a partição mais antiga na virada do mês. Nesses dias, pode ficar carregado um 13º ciclo, completo, que não está na tabela `Ciclo`.
  - Esse ciclo não aparece no seletor nem nos números do ciclo escolhido.
  - O gráfico da Visão Geral tem um filtro de visual (`Ciclo (seletor)` não vazio) para não mostrar uma barra em branco.
  - As medidas, os cartões e as tabelas das páginas filtram pelo ciclo escolhido em `Ciclo` (relacionamento). Sem ciclo escolhido, mostram o ciclo mais recente. A exportação de dados de um visual segue os mesmos filtros, então o 13º ciclo também não sai nas exportações.
- **Fuso horário do serviço.** A janela de 12 ciclos é calculada no SQL, em horário de Brasília, e não depende do relógio do serviço. Se a atualização agendada ficar em UTC, entre 21h e 24h do último dia do mês o serviço já considera o mês seguinte. Ele cria a partição do mês seguinte, vazia porque o ciclo dela ainda não começou, e descarta a partição mais antiga, que nesse dia já é o 13º ciclo. O painel não muda. Mesmo assim, recomenda-se configurar o fuso (UTC−03:00) Brasília na atualização agendada, como nos outros painéis.

### Retenção: quantos ciclos ficam guardados

- **Hoje.** O SQL traz no máximo 12 ciclos, e a política guarda 12 meses, o que dá um ciclo por partição. Guardar e mostrar são a mesma janela: nenhum ciclo que o painel mostra é descartado pela política, e nenhum ciclo é descartado sem aviso. O 13º ciclo, entre o dia 25 e o fim do mês, é o caso descrito acima.
- **Quando um ciclo sai.** O contrato começou em 25/11/2026, então só existe um ciclo. O primeiro a sair será o de 25/11/2026 a 24/12/2026, a partir de 25/11/2027. Ele sai porque deixa a janela de 12 ciclos do SQL, e não por causa da política.
- **Proposta, não implementada.** Se for preciso guardar todos os ciclos do contrato (vigência até 09/11/2028, isto é, 24 ciclos até 24/11/2028) sem mudar o que o painel mostra:
  - aumentar a janela de carga do SQL (`@QuantidadeCiclos`) e o período arquivado da política para 24 meses ou mais;
  - manter a tabela `Ciclo` com os 12 ciclos mais recentes. O seletor, as medidas, os cartões e o gráfico da Visão Geral, que já tem o filtro `Ciclo (seletor)` não vazio, continuam mostrando 12 ciclos;
  - para isso, a tabela `Ciclo` passa a ter regra própria, separada de `@QuantidadeCiclos`.
  - Os ciclos antigos ficariam no modelo para conferência e para uma eventual página de histórico, que hoje não existe.
  - A mudança depende de decisão do usuário e do fiscal. Ela aumenta o modelo e o tempo da atualização completa.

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
      -Xmla <endpoint> -Tabela Apuracao -ColunaParticao 'Início do Ciclo' -Meses 2026-11,2026-12
  ```
- **Rotina recomendada.**
  - Depois de cada ciclo fechado, rodar a reconciliação nos 12 meses guardados e atualizar as partições divergentes.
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
| `Apuracao` | `consulta_protect4_faia_farc_power_bi.m` | 51 colunas da consulta e a coluna calculada `Status das Metas` |
| `Volumetria` | `consulta_protect4_registrados_encerrados_power_bi.m` | 24 colunas da consulta |
| `Ciclo` | consulta M sem fonte externa | os mesmos ciclos 25–24 das consultas (até 12, nunca antes de 25/11/2026); `Ciclo (seletor)` marca o ciclo em andamento com "(parcial)" |
| `Atualizacao` | data e hora da atualização, em Brasília | cartão "Última atualização" |
| `Documentacao` | `powerbi/documentacao-powerbi-protect4.html` | visual HTML Content da página Documentação |
| `RangeStart`, `RangeEnd` | parâmetros Data/Hora | atualização incremental de `Apuracao` e `Volumetria` (seção anterior) |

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
- **Alinhamento do botão (14/12/2026).**
  - Mudaram as quatro páginas com o bloco "Filtro Ciclo": Visão Geral, Movimentação, Por Tipo e Por Categoria.
    - O círculo passou de x = 1124 para x = 1228. A borda direita dele fica em 1252, a mesma da tabela da Visão Geral (x 58 + largura 1194) e a mesma do botão "Limpar filtros" do COI.
    - No Figma, os frames "Filtro Ciclo" foram alargados para 421 e os fundos foram exportados de novo.
    - Os botões do Power BI mantiveram os mesmos IDs.
  - A Apuração já estava alinhada (x = 650) e não mudou.
  - Conferido por coordenadas no projeto e na captura de tela do Desktop: a borda direita do círculo e a do botão do COI ficam no mesmo ponto da página, e o cartão de fundo fica 15 pontos depois, nos dois painéis.
  - O clique está pendente de validação manual pelo usuário.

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
