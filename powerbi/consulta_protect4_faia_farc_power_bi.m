// =============================================================================
// Power BI - consulta do relatorio (unica), com feriados do SharePoint
// Fonte SQL: queries/consulta_protect4_faia_farc.sql
//
// GERADO por tools/gerar_powerbi_m.ps1 a partir de queries/consulta_protect4_faia_farc.sql.
// Nao edite este arquivo: altere o SQL-fonte e gere de novo.
//
// Uso (uma vez): Power Query > Pagina Inicial > Nova Fonte > Consulta Nula >
// Editor Avancado > colar este arquivo inteiro. Credenciais: SharePoint com
// Conta organizacional; SQL Server como hoje.
//
// Feriados: a cada atualizacao o arquivo feriados.txt e lido de novo no
// SharePoint (SharePoint.Files, site fixo), localizado pela pasta e pelo nome
// tirados de SharePointFeriadosLink, logo abaixo de "let". Ele e o mesmo para
// Virtual TI, Decision e Protect4
// (calendario do TCU). Qualquer problema (arquivo nao encontrado na pasta, mais
// de um arquivo, codificacao invalida, data invalida ou repetida, secao
// desconhecida, arquivo sem datas) FALHA a atualizacao com mensagem; o
// relatorio nunca e calculado com zero feriados.
//
// Privacidade: SharePoint e SQL Server como Organizacional. Tudo fica num
// unico passo (Fonte) para o firewall de privacidade avaliar as duas fontes na
// mesma particao; nao separe os passos, senao volta o erro Formula.Firewall.
//
// Atualizacao incremental: este .m usa os parametros RangeStart e RangeEnd
// (Gerenciar Parametros > Novo, tipo Data/Hora). Crie os dois ANTES de colar.
// Coluna da particao: Início do Ciclo.
// =============================================================================
let
    // ============================================================================
    // CONFIGURACAO - SHAREPOINT (calendario de feriados)
    // Unico valor a editar: o link do feriados.txt copiado do SharePoint
    // (Copiar link, ou o endereco com o arquivo aberto). O link NAO e aberto:
    // dele saem so a pasta e o nome do arquivo. A leitura e feita por
    // SharePoint.Files no site https://tcucloud.sharepoint.com/sites/EstgioSidatTCU, com Conta organizacional;
    // link de outro site e erro.
    // ============================================================================
    SharePointFeriadosLink = "https://tcucloud.sharepoint.com/:t:/r/sites/EstgioSidatTCU/Documentos%20Compartilhados/Atividades%20Avulsas/Indicadores%20e%20Relat%C3%B3rios%20de%20Servi%C3%A7os/Documentos%20e%20Relat%C3%B3rios/feriados.txt?d=w3744a75ddc284a38890b5d9c4af44be3&csf=1&web=1&e=hwfUQM",

    Fonte =
        let
            // Servidor e banco da consulta SQL: os mesmos da fonte atual do
            // relatorio (conferir no PBIX; estao fixos no fim, em Sql.Database).

            // ---- Leitura do arquivo de feriados (feriados.txt) -------------
            // Mesmas regras de tools/feriados.ps1: so contam linhas que tem
            // apenas uma data; DD-MM na secao "## Feriados Fixos" e DD-MM-AAAA
            // nas secoes com ano; titulos, linhas vazias e paragrafos sao
            // ignorados. Saida para o SQL: MM-DD e AAAA-MM-DD.
            Falha = (mensagem as text) => error Error.Record("Feriados", mensagem),

            // ---- Localizacao do arquivo no SharePoint ------------------------
            // Site de conexao FIXO: o primeiro argumento de SharePoint.Files e
            // literal (requisito da atualizacao agendada no Power BI Service).
            SiteConexao = "https://tcucloud.sharepoint.com/sites/EstgioSidatTCU",
            ArquivosSite = SharePoint.Files("https://tcucloud.sharepoint.com/sites/EstgioSidatTCU", [ApiVersion = 15]),

            // Pasta e nome saem de SharePointFeriadosLink, que nunca e aberto.
            // Uri.Parts separa o caminho (sem "?..."), mas nao decodifica %XX:
            // DecodificarUrl junta os bytes de cada %XX e le tudo como UTF-8.
            DecodificarUrl = (s as text) as text =>
                let
                    Pedacos = Text.Split(s, "%"),
                    Bytes = List.Transform(List.Positions(Pedacos), (i) =>
                        let p = Pedacos{i}, h = Text.Upper(Text.Start(p, 2)) in
                        if i = 0 then Text.ToBinary(p, TextEncoding.Utf8)
                        else if Text.Length(h) = 2 and Text.Length(Text.Select(h, {"0".."9", "A".."F"})) = 2 then
                            Binary.Combine({Binary.FromText(h, BinaryEncoding.Hex), Text.ToBinary(Text.Range(p, 2), TextEncoding.Utf8)})
                        else Falha("SharePointFeriadosLink tem um codigo %XX invalido.")),
                    Texto = Text.FromBinary(Binary.Combine(Bytes), TextEncoding.Utf8)
                in
                    if Text.Contains(Texto, "#(FFFD)") then Falha("SharePointFeriadosLink tem caracteres codificados invalidos.") else Texto,
            NormPasta = (p as text) as text =>
                let t = Text.Lower(Text.Replace(Text.Trim(p), "%20", " ")) in
                if Text.EndsWith(t, "/") then t else t & "/",
            LocalDoLink =
                let
                    Partes = try Uri.Parts(Text.Trim(SharePointFeriadosLink)) otherwise null,
                    SiteParte = Uri.Parts(SiteConexao),
                    Segs0 = if Partes = null or Partes[Host] = "" then
                                Falha("SharePointFeriadosLink nao e um endereco valido. Copie o link do feriados.txt no SharePoint.")
                            else List.Select(Text.Split(DecodificarUrl(Partes[Path]), "/"), each _ <> ""),
                    // Prefixo de compartilhamento "/:t:/r/" (t = tipo do arquivo, r = caminho).
                    Compart = List.Count(Segs0) > 0 and Text.StartsWith(Segs0{0}, ":") and Text.EndsWith(Segs0{0}, ":"),
                    Segs =
                        if Compart and (List.Count(Segs0) < 2 or Text.Lower(Segs0{1}) <> "r") then
                            Falha("SharePointFeriadosLink e um link de compartilhamento sem o caminho do arquivo (formato /" & Segs0{0}
                                & "/" & (if List.Count(Segs0) > 1 then Segs0{1} else "") & "/...). Esse formato nao permite saber a pasta;"
                                & " use o link com /:t:/r/sites/... ou o endereco do arquivo aberto no SharePoint.")
                        else if Compart then List.Skip(Segs0, 2) else Segs0,
                    SiteDoLink = Text.Lower(Partes[Scheme] & "://" & Partes[Host] & "/"
                        & Text.Combine(List.FirstN(Segs, 2), "/")),
                    SiteEsperado = Text.Lower(SiteParte[Scheme] & "://" & SiteParte[Host] & SiteParte[Path])
                in
                    if List.Count(Segs) < 4 then
                        Falha("SharePointFeriadosLink nao traz o caminho completo do arquivo (site, biblioteca, pastas e nome).")
                    else if SiteDoLink <> SiteEsperado then
                        Falha("SharePointFeriadosLink aponta para outro site (" & SiteDoLink & "). O calendario so e lido do site "
                            & SiteConexao & "; para usar outro site, altere o gerador (tools/gerar_powerbi_m.ps1) e gere o .m de novo.")
                    else [
                        Site = SiteConexao,
                        Pasta = Partes[Scheme] & "://" & Partes[Host] & "/" & Text.Combine(List.RemoveLastN(Segs, 1), "/") & "/",
                        Nome = List.Last(Segs)
                    ],

            // Fica o UNICO arquivo com o nome E a pasta do link; nenhum, ou mais
            // de um, e erro (nunca se escolhe a primeira linha). A pasta e
            // comparada sem diferenca de maiusculas e da barra final.
            MesmoNome = Table.SelectRows(ArquivosSite, each Text.Lower([Name]) = Text.Lower(LocalDoLink[Nome])),
            NaPasta = Table.SelectRows(MesmoNome, each NormPasta([Folder Path]) = NormPasta(LocalDoLink[Pasta])),
            QtdNaPasta = Table.RowCount(NaPasta),
            PastasComONome = Text.Combine(List.Transform(Table.Column(MesmoNome, "Folder Path"), each "[" & _ & "]"), " "),
            Conteudo =
                if QtdNaPasta = 0 then
                    Falha("Arquivo '" & LocalDoLink[Nome] & "' nao encontrado na pasta do link [" & LocalDoLink[Pasta]
                        & "]. Pastas do site com um arquivo desse nome: "
                        & (if PastasComONome = "" then "nenhuma" else PastasComONome) & ".")
                else if QtdNaPasta > 1 then
                    Falha("Ha " & Text.From(QtdNaPasta) & " arquivos '" & LocalDoLink[Nome] & "' na pasta do link ["
                        & LocalDoLink[Pasta] & "]; deve haver exatamente um.")
                else Binary.Buffer(NaPasta{0}[Content]),

            // ---- Interpretacao do arquivo (feriados.txt) ---------------------
            Utf16 = List.Contains({#binary({255, 254}), #binary({254, 255})}, Binary.Range(Conteudo, 0, 2)),
            TextoBruto =
                if Utf16 then Falha("Arquivo de feriados com codificacao invalida (salve em UTF-8, nao UTF-16).")
                else Text.Replace(Text.FromBinary(Conteudo, TextEncoding.Utf8), "#(FEFF)", ""),
            Texto =
                if Text.Contains(TextoBruto, "#(FFFD)") or Text.Contains(TextoBruto, "#(0000)") then
                    Falha("Arquivo de feriados com codificacao invalida (salve em UTF-8).")
                else if Text.Trim(TextoBruto) = "" then Falha("Arquivo de feriados vazio.")
                else TextoBruto,
            SemAcento = (s as text) as text => List.Accumulate(
                {{"#(00E1)", "a"}, {"#(00E0)", "a"}, {"#(00E2)", "a"}, {"#(00E3)", "a"}, {"#(00E9)", "e"}, {"#(00EA)", "e"},
                 {"#(00ED)", "i"}, {"#(00F3)", "o"}, {"#(00F4)", "o"}, {"#(00F5)", "o"}, {"#(00FA)", "u"}, {"#(00E7)", "c"}},
                s, (acc, par) => Text.Replace(acc, par{0}, par{1})),
            NomeSecao = (s as text) as text =>
                Text.Combine(List.Select(Text.SplitAny(SemAcento(Text.Lower(Text.Trim(s))), " #(tab)"), each _ <> ""), " "),
            // Formato novo: "Feriados Fixos" e "Feriados moveis/diferenciados e
            // pontos facultativos". Formato antigo (retrocompatibilidade): as
            // duas ultimas separadas. Misturar os formatos, ou repetir uma
            // secao, e erro.
            Secoes = [
                #"feriados fixos" = "Feriado fixo",
                #"feriados moveis/diferenciados e pontos facultativos" = "Feriado m#(00F3)vel/diferenciado ou ponto facultativo",
                #"feriados moveis/diferenciados" = "Feriado m#(00F3)vel/diferenciado",
                #"pontos facultativos" = "Ponto facultativo"
            ],
            SoDigitos = (s as text) => Text.Length(s) > 0 and Text.Length(Text.Select(s, {"0".."9"})) = Text.Length(s),
            Dois = (n as number) => Text.PadStart(Text.From(n), 2, "0"),
            EhFixo = (s as text) => Text.Length(s) = 5 and Text.At(s, 2) = "-" and SoDigitos(Text.Start(s, 2) & Text.End(s, 2)),
            EhDatada = (s as text) => Text.Length(s) = 10 and Text.At(s, 2) = "-" and Text.At(s, 5) = "-"
                and SoDigitos(Text.Start(s, 2) & Text.Middle(s, 3, 2) & Text.End(s, 4)),
            PareceData = (s as text) => Text.Length(s) > 0 and SoDigitos(Text.Start(s, 1))
                and Text.Select(s, {"0".."9", "-", "/", ".", " ", "#(tab)"}) = s,
            Erro = (e as record, n as number, msg as text) => e & [erros = e[erros] & {"linha " & Text.From(n) & ": " & msg}],
            Item = (e as record, n as number, original as text, data as text) =>
                let anterior = List.Select(e[itens], each _[data] = data) in
                if List.IsEmpty(anterior) then e & [itens = e[itens] & {[data = data, descricao = Record.Field(Secoes, e[secao]), linha = n]}]
                else Erro(e, n, "data '" & original & "' repetida (ja na linha " & Text.From(anterior{0}[linha]) & ")"),
            Linhas = List.Buffer(Lines.FromText(Texto)),
            Estado = List.Accumulate(List.Positions(Linhas), [secao = null, itens = {}, erros = {}, vistas = []], (e, i) =>
                let
                    n = i + 1,
                    t = Text.Trim(Linhas{i}),
                    titulo = if Text.StartsWith(t, "##") and Text.Trim(Text.Range(t, 2)) <> "" then NomeSecao(Text.Range(t, 2)) else null
                in
                    if titulo <> null then
                        (if not Record.HasFields(Secoes, titulo) then Erro(e & [secao = null], n, "secao desconhecida '" & t & "'")
                         else if Record.HasFields(e[vistas], titulo) then
                            Erro(e & [secao = titulo], n, "secao repetida '" & t & "' (ja na linha " & Text.From(Record.Field(e[vistas], titulo)) & ")")
                         else e & [secao = titulo, vistas = e[vistas] & Record.AddField([], titulo, n)])
                    else if EhFixo(t) then
                        (if e[secao] <> "feriados fixos" then Erro(e, n, "feriado fixo '" & t & "' fora da secao '## Feriados Fixos'")
                         else
                            let d = try #date(2000, Number.From(Text.End(t, 2)), Number.From(Text.Start(t, 2))) otherwise null in
                            if d = null then Erro(e, n, "data invalida '" & t & "' (use DD-MM)")
                            else Item(e, n, t, Dois(Date.Month(d)) & "-" & Dois(Date.Day(d))))
                    else if EhDatada(t) then
                        (if e[secao] = null or e[secao] = "feriados fixos" then
                            Erro(e, n, "data '" & t & "' fora das secoes de datas com ano")
                         else
                            let d = try #date(Number.From(Text.End(t, 4)), Number.From(Text.Middle(t, 3, 2)), Number.From(Text.Start(t, 2))) otherwise null in
                            if d = null then Erro(e, n, "data invalida '" & t & "' (use DD-MM-AAAA)")
                            else Item(e, n, t, Text.PadStart(Text.From(Date.Year(d)), 4, "0") & "-" & Dois(Date.Month(d)) & "-" & Dois(Date.Day(d))))
                    else if PareceData(t) then Erro(e, n, "formato invalido '" & t & "' (use DD-MM ou DD-MM-AAAA)")
                    else e),
            Mistura = Record.HasFields(Estado[vistas], "feriados moveis/diferenciados e pontos facultativos")
                and (Record.HasFields(Estado[vistas], "feriados moveis/diferenciados") or Record.HasFields(Estado[vistas], "pontos facultativos")),
            ErrosFinais = Estado[erros] & (if Mistura then {"secoes do formato novo e do antigo no mesmo arquivo: use so '## Feriados moveis/diferenciados e pontos facultativos' (ou, no formato antigo, '## Feriados moveis/diferenciados' e '## Pontos Facultativos')"} else {}),
            // Forca a validacao de TODAS as linhas antes de chamar o SQL.
            Validas =
                if not List.IsEmpty(ErrosFinais) then Falha("Arquivo de feriados invalido: " & Text.Combine(ErrosFinais, "; "))
                else if List.IsEmpty(Estado[itens]) then Falha("Arquivo de feriados sem nenhuma data.")
                else Estado[itens],
            ParaSql = List.Transform(Validas, each [data = _[data], descricao = _[descricao]]),
            FeriadosJson = Text.FromBinary(Json.FromValue(ParaSql), TextEncoding.Utf8),

            // ---- Consulta SQL (queries/consulta_protect4_faia_farc.sql) ----------------------------
            SqlTexto = "USE mdb;
SET NOCOUNT ON;
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

--------------------------------------------------------------------------------
-- Consulta de referencia FAIA + FARC - Protect4 (CONTRATO n. 44/2026 SEGEDAM)
--
-- Este arquivo e tambem a fonte da consulta do Power BI
-- (powerbi/consulta_protect4_faia_farc_power_bi.m, gerada por
-- tools/gerar_powerbi_m.ps1): so o bloco de periodo muda.
--
-- Contrato: PROTECT4 SERVICOS EM TECNOLOGIA DA INFORMACAO LTDA, CNPJ
-- 06.266.214/0001-90, TC 010.381/2025-2, Pregao Eletronico 63/2026 (90063/2026
-- no Compras.gov.br), UASG 30001. Unidade gestora: Secretaria-Geral de
-- Administracao - Segedam (Termo de Contrato 44/2026, item 5).
--
-- Regras contratuais (e so elas) vem do Edital (documento e-TCU 081.048.659-9,
-- autenticidade 81048659), Anexo III - Niveis Minimos de Servico:
--   Tabela 1  metas de resposta inicial e de resolucao e a cobertura (24x7 ou
--             Horario TCU) por Tipo + Prioridade: NOVE combinacoes (bloco [1]);
--   Tabela 2  fatores FAIA e FARC por Tipo + Prioridade (bloco [1]);
--   1.2.4 e 3.1.13  Horario TCU = 08:00 as 20:00, segunda a sexta, dias uteis;
--   3.1.14    24x7 = 00:00:00 as 23:59:59, ininterrupto;
--   Eq. 1/4   excesso = Max(T | Meta) - Meta, por chamado;
--   Eq. 2/5   indice = excesso em horas x fator.
-- Nada foi herdado das tabelas do Contrato 34/2020 (A2B), da Decision nem da
-- Virtual TI.
--
-- Mecanica operacional (posse, primeiro atendimento, Tempo de Atendimento,
-- pausas, Agendado) e a MESMA da Virtual TI (Extracao_de_dados_Virtual, motor
-- da Decision adaptado a posse do grupo), sem nenhuma regra especial do COI.
-- Ela NAO segue a leitura literal dos marcos T0/T1/T2 do Anexo III (3.1.6 a
-- 3.1.8): ver docs/protect4-calculation.md, secao ""Diferencas em relacao ao
-- texto do contrato"". E pendencia de validacao do usuario/fiscal.
--
-- Grupo operacional: o MESMO codigo de fornecedor/grupo da A2B no SDM,
-- 0xCE4FDD26D5053545BF4A11332BB07485 ('Fornecedores - A2B'), por determinacao
-- expressa do usuario. Protect4 e o nome do painel e do contrato, nao de um
-- grupo do SDM. A separacao entre o Contrato 34/2020 (A2B) e o 44/2026 e
-- pela ABERTURA ORIGINAL do chamado (call_req.open_date): so entram chamados
-- abertos a partir de @InicioApuracaoProtect4 (25/11/2026 00:00, Brasilia),
-- alem do criterio de grupo. Aberto antes do corte e sempre da A2B, mesmo que
-- feche, reabra, seja transferido ou volte ao grupo depois; o tempo de um
-- chamado nunca e dividido entre os contratos nem o relogio e reiniciado.
-- O periodo (ciclo) continua sendo escolhido pela data de fechamento.
--
-- Ciclo de apuracao: dia 25 de um mes 00:00 ate o dia 25 do mes seguinte 00:00
-- (exclusivo), horario de Brasilia (UTC-3, sem horario de verao desde 2019).
-- Intervalo semiaberto: DataEvento >= InicioCiclo AND DataEvento < InicioCicloSeguinte.
-- A2B usa 24 a 23; nao mudar a A2B.
--
-- Tipos: so Incidente (I) e Solicitacao (R), os itens da Tabela 1. Problema
-- nao tem meta na Tabela 1 e fica fora da apuracao (continua na volumetria:
-- queries/consulta_protect4_registrados_encerrados.sql). Combinacao I/R sem
-- linha na Tabela 1 (ex.: Incidente P5) entra com 'Sem SLA contratual':
-- metas, excesso, nHR, FAIA e FARC ficam nulos (nunca zero).
--
-- Unidades: as colunas de duracao saem como texto [h]:mm:ss (horas acima de 24
-- sem virar o dia, ex. 180:00:00); o calculo e feito em segundos e as colunas
-- ""(s)"" auxiliares trazem os valores numericos para ordenar e comparar.
-- nHR = excesso / 3600 com 2 casas; FAIA/FARC = quociente cheio x fator, 2
-- casas (padrao da Decision).
--
-- Execute o arquivo INTEIRO. Banco somente leitura: so cria tabelas #.
--------------------------------------------------------------------------------


-- >>> PERIODO POWER BI --------------------------------------------------------
-- Periodo da consulta do Power BI (powerbi/consulta_protect4_faia_farc_power_bi.m).
-- Aqui fica comentado e nao e executado: tools/gerar_powerbi_m.ps1 tira o
-- bloco PERIODO REFERENCIA acima e ativa este.
-- VARIANTE DE ARMAZENAMENTO (atualizacao incremental): TODOS os ciclos 25-24
-- desde @InicioApuracaoProtect4 (25/11/2026) ate o ciclo em andamento, sem
-- limite movel. O historico do contrato fica nas tabelas fisicas ocultas do
-- modelo ('Apuracao Particionada' e 'Volumetria Particionada'). A janela de
-- 12 ciclos que o painel MOSTRA nao e mais aplicada aqui: ela vem da tabela
-- Ciclo, e as tabelas calculadas Apuracao e Volumetria filtram o historico
-- por ela. Ver powerbi/powerbi-query.md, ""Retencao"".

DECLARE @DataReferencia nvarchar(20) = N'FECHAMENTO';

-- Ciclo em andamento: comeca no dia 25 deste mes (hoje >= 25) ou do mes
-- anterior. DATEADD(MONTH) sobre um dia 25 sempre cai em outro dia 25 (todo
-- mes tem 25 dias), inclusive em fevereiro e na virada do ano.
DECLARE @HojeBrasilPbi date = CONVERT(date, DATEADD(HOUR, -3, SYSUTCDATETIME()));
DECLARE @InicioCicloAtual date =
    CASE WHEN DAY(@HojeBrasilPbi) >= 25
         THEN DATEFROMPARTS(YEAR(@HojeBrasilPbi), MONTH(@HojeBrasilPbi), 25)
         ELSE DATEADD(MONTH, -1, DATEFROMPARTS(YEAR(@HojeBrasilPbi), MONTH(@HojeBrasilPbi), 25))
    END;
-- Inicio: o do contrato. O motor nunca vai antes de @InicioApuracaoProtect4.
DECLARE @DataInicio datetime2(0) = '2026-11-25 00:00:00';
DECLARE @DataFim    datetime2(0) = CONVERT(datetime2(0), DATEADD(MONTH, 1, @InicioCicloAtual));
-- Atualizacao incremental: o Power BI envia @RangeStart e @RangeEnd (horario
-- de Brasilia, intervalo semiaberto) para cada particao mensal. A particao e
-- pela coluna Início do Ciclo (sempre dia 25): cada particao tem um ciclo 25-24
-- inteiro. Os ciclos que comecam em [RangeStart, RangeEnd) sao os eventos de
-- [primeiro dia 25 >= RangeStart, primeiro dia 25 >= RangeEnd). Isso so
-- restringe o periodo acima; o corte contratual pela abertura original
-- continua valendo. Ver powerbi/powerbi-query.md.
-- COLUNA DA PARTICAO: Início do Ciclo
DECLARE @RangeInicio datetime2(0) = CONVERT(datetime2(0), @RangeStart);
DECLARE @RangeFim    datetime2(0) = CONVERT(datetime2(0), @RangeEnd);
DECLARE @ParticaoInicio datetime2(0) = DATEADD(MONTH,
    CASE WHEN @RangeInicio <= DATEFROMPARTS(YEAR(@RangeInicio), MONTH(@RangeInicio), 25) THEN 0 ELSE 1 END,
    CONVERT(datetime2(0), DATEFROMPARTS(YEAR(@RangeInicio), MONTH(@RangeInicio), 25)));
DECLARE @ParticaoFim    datetime2(0) = DATEADD(MONTH,
    CASE WHEN @RangeFim <= DATEFROMPARTS(YEAR(@RangeFim), MONTH(@RangeFim), 25) THEN 0 ELSE 1 END,
    CONVERT(datetime2(0), DATEFROMPARTS(YEAR(@RangeFim), MONTH(@RangeFim), 25)));
-- <<< PERIODO POWER BI --------------------------------------------------------

-- >>> MOTOR PROTECT4 ----------------------------------------------------------
-- Bloco de calculo, o mesmo na referencia e no Power BI. Usa so @DataInicio,
-- @DataFim e @DataReferencia (bloco de periodo) e entrega #P4_Saida.

IF @DataReferencia IS NULL OR @DataReferencia NOT IN (N'RESOLUCAO', N'FECHAMENTO')
BEGIN
    RAISERROR(N'Valor inválido para @DataReferencia. Use RESOLUCAO ou FECHAMENTO.', 16, 1);
    RETURN;
END;

-- Inicio da apuracao do Contrato 44/2026 (separacao em relacao ao Contrato
-- 34/2020 - A2B). Evidencias: o Contrato 34/2020 tem vigencia maxima ate
-- 24/11/2026 (Contrata TCU, termo 15942); o Contrato 44/2026 foi assinado em
-- 10/11/2026 com vigencia de 24 meses (PNCP 00414607000118-2-000405/2026) e o
-- primeiro ciclo 25-24 integralmente posterior ao contrato anterior comeca em
-- 25/11/2026. A data efetiva de inicio da prestacao dos servicos (Edital,
-- Anexo I, 5.104) NAO consta dos documentos publicos: pendencia de confirmacao
-- pelo fiscal. Se ela mudar, altere so esta linha.
DECLARE @InicioApuracaoProtect4 datetime2(0) = '2026-11-25 00:00:00';
IF @DataInicio < @InicioApuracaoProtect4 SET @DataInicio = @InicioApuracaoProtect4;
IF @DataFim <= @DataInicio
BEGIN
    RAISERROR(N'Período sem nenhum dia a partir de @InicioApuracaoProtect4.', 16, 1);
    RETURN;
END;

-- Janela do painel, antes da particao: base dos rotulos de competencia e das
-- contagens ""no periodo"", que assim nao mudam de uma particao para outra.
DECLARE @JanelaInicio datetime2(0) = @DataInicio;
DECLARE @JanelaFim    datetime2(0) = @DataFim;
-- Particao (atualizacao incremental): so restringe as linhas pelo eixo da
-- particao. Particao fora da janela devolve zero linhas, com as mesmas colunas.
IF @ParticaoInicio IS NOT NULL AND @ParticaoInicio > @DataInicio SET @DataInicio = @ParticaoInicio;
IF @ParticaoFim    IS NOT NULL AND @ParticaoFim    < @DataFim    SET @DataFim    = @ParticaoFim;
IF @DataFim < @DataInicio SET @DataFim = @DataInicio;

DECLARE @HojeBrasil date = CONVERT(date, DATEADD(HOUR, -3, SYSUTCDATETIME()));
DECLARE @HorasBrasilParaUTC int = 3;
DECLARE @Epoch datetime2(0) = '1970-01-01 00:00:00';
DECLARE @IniEpoch int = DATEDIFF(SECOND, @Epoch, DATEADD(HOUR, @HorasBrasilParaUTC, @DataInicio));
DECLARE @FimEpoch int = DATEDIFF(SECOND, @Epoch, DATEADD(HOUR, @HorasBrasilParaUTC, @DataFim));
DECLARE @InicioApuracaoEpoch int = DATEDIFF(SECOND, @Epoch, DATEADD(HOUR, @HorasBrasilParaUTC, @InicioApuracaoProtect4));

-- Identidade por UUID (o mesmo da A2B, confirmado em ca_contact e nas
-- consultas A2B vigentes); o nome do grupo e lido do cadastro porque o act_log
-- registra a transferencia pelo nome.
DECLARE @GrupoA2B   varbinary(16) = 0xCE4FDD26D5053545BF4A11332BB07485; -- Fornecedores - A2B
DECLARE @GrupoA2BNome nvarchar(200) =
    (SELECT LTRIM(RTRIM(c.last_name)) FROM dbo.ca_contact AS c WHERE c.contact_uuid = @GrupoA2B);

-- Horario TCU (Anexo III 1.2.4 e 3.1.13): das 8h as 20h.
DECLARE @HoraInicioComercial int = 8;
DECLARE @HoraFimComercial    int = 20;

--------------------------------------------------------------------------------
-- [1] Parametros da Protect4 por Tipo + Prioridade, transcritos do Edital do
--     Contrato 44/2026, Anexo III:
--     Tabela 1 (pagina 60): resposta inicial, resolucao e cobertura (Contagem);
--     Tabela 2 (pagina 62): fatores FAIA e FARC, % por hora ou fracao excedida.
--     Uma linha por Tipo + Prioridade (chave primaria): o JOIN nao multiplica.
--     Atencao: Incidente P2 e 24x7, Solicitacao P2 e Horario TCU; Incidente P4
--     resolve em 36 h, Solicitacao P4 em 180 h; Solicitacao P5 em 360 h.
--     Combinacao ausente (Incidente P5, Problema) = sem SLA contratual.
--------------------------------------------------------------------------------
IF OBJECT_ID('tempdb..#P4_Parametros') IS NOT NULL DROP TABLE #P4_Parametros;
CREATE TABLE #P4_Parametros (
    Tipo           nvarchar(20) COLLATE DATABASE_DEFAULT NOT NULL,
    Prioridade     int NOT NULL,
    MetaRespostaS  int NOT NULL,
    MetaResolucaoS int NOT NULL,
    Contagem       nvarchar(20) COLLATE DATABASE_DEFAULT NOT NULL,
    FatorFAIA      decimal(9,4) NOT NULL,
    FatorFARC      decimal(9,4) NOT NULL,
    PRIMARY KEY (Tipo, Prioridade)
);
INSERT INTO #P4_Parametros (Tipo, Prioridade, MetaRespostaS, MetaResolucaoS, Contagem, FatorFAIA, FatorFARC)
VALUES
    (N'Incidente',   1,   900,   14400, N'24x7',        0.4, 0.4),  -- 15 min /   4 h
    (N'Incidente',   2,   900,   43200, N'24x7',        0.4, 0.4),  -- 15 min /  12 h
    (N'Incidente',   3, 14400,   86400, N'Horário TCU', 0.4, 0.2),  --  4 h   /  24 h
    (N'Incidente',   4, 28800,  129600, N'Horário TCU', 0.4, 0.2),  --  8 h   /  36 h
    (N'Solicitação', 1,   900,   43200, N'24x7',        0.4, 0.4),  -- 15 min /  12 h
    (N'Solicitação', 2,   900,   43200, N'Horário TCU', 0.4, 0.4),  -- 15 min /  12 h
    (N'Solicitação', 3, 28800,   86400, N'Horário TCU', 0.4, 0.2),  --  8 h   /  24 h
    (N'Solicitação', 4, 43200,  648000, N'Horário TCU', 0.4, 0.2),  -- 12 h   / 180 h
    (N'Solicitação', 5, 86400, 1296000, N'Horário TCU', 0.4, 0.2);  -- 24 h   / 360 h
--------------------------------------------------------------------------------
-- [2] Feriados e pontos facultativos: datas fora do Horario TCU (dias nao
--     uteis).
--
-- A lista de feriados NAO fica mais neste arquivo. Ela vem do arquivo de
-- feriados (docs/feriados.txt; no Power BI, a copia no SharePoint), o mesmo
-- calendario do TCU da Virtual TI, Decision, A2B e Protect4, pelo parametro @Feriados
-- (JSON):
--   [{""data"":""12-25"",""descricao"":""Natal""},{""data"":""2026-04-03"",""descricao"":""...""}]
--   MM-DD      = feriado fixo, vale todo ano;
--   AAAA-MM-DD = data unica (feriado movel ou ponto facultativo).
-- Quem preenche @Feriados: tools/executar_consulta.ps1 (consultas de queries/)
-- e o codigo M de powerbi/*.m (Power BI). Sem @Feriados a consulta nem compila;
-- lista vazia, JSON ou data invalida param com erro: nunca se calcula com zero
-- feriados. Data repetida entra uma vez.
--------------------------------------------------------------------------------
IF OBJECT_ID('tempdb..#P4_FeriadoEntrada') IS NOT NULL DROP TABLE #P4_FeriadoEntrada;
CREATE TABLE #P4_FeriadoEntrada (data nvarchar(100) NULL, descricao nvarchar(200) NULL);
IF ISJSON(@Feriados) = 1
    INSERT INTO #P4_FeriadoEntrada (data, descricao)
    SELECT LTRIM(RTRIM(j.data)), LTRIM(RTRIM(j.descricao))
    FROM OPENJSON(@Feriados) WITH (data nvarchar(100) '$.data', descricao nvarchar(200) '$.descricao') AS j;
IF ISNULL(ISJSON(@Feriados), 0) = 0 OR NOT EXISTS (SELECT 1 FROM #P4_FeriadoEntrada)
BEGIN
    ;THROW 50001, N'Feriados: @Feriados vazio ou invalido. Execute pelo tools/executar_consulta.ps1 (queries/) ou pelo Power BI (powerbi/*.m).', 1;
END;
IF EXISTS (
    SELECT 1
    FROM #P4_FeriadoEntrada AS f
    WHERE f.data IS NULL
       OR NOT (   (LEN(f.data) = 10 AND f.data LIKE N'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]' AND TRY_CONVERT(date, f.data, 23) IS NOT NULL)
               OR (LEN(f.data) = 5  AND f.data LIKE N'[0-9][0-9]-[0-9][0-9]' AND TRY_CONVERT(date, N'2000-' + f.data, 23) IS NOT NULL))
)
BEGIN
    ;THROW 50002, N'Feriados: @Feriados tem data fora do formato AAAA-MM-DD ou MM-DD.', 1;
END;

IF OBJECT_ID('tempdb..#P4_Feriado') IS NOT NULL DROP TABLE #P4_Feriado;
CREATE TABLE #P4_Feriado (Data date NOT NULL PRIMARY KEY);
INSERT INTO #P4_Feriado (Data)
SELECT DISTINCT CONVERT(date, f.data, 23)
FROM #P4_FeriadoEntrada AS f
WHERE LEN(f.data) = 10;

IF OBJECT_ID('tempdb..#P4_FeriadoAnual') IS NOT NULL DROP TABLE #P4_FeriadoAnual;
CREATE TABLE #P4_FeriadoAnual (MesDia char(5) NOT NULL PRIMARY KEY);
INSERT INTO #P4_FeriadoAnual (MesDia)
SELECT DISTINCT f.data
FROM #P4_FeriadoEntrada AS f
WHERE LEN(f.data) = 5;

--------------------------------------------------------------------------------
-- [3] Candidatos do periodo, conforme @DataReferencia. Sem substituicao entre
--     as datas: se a data do modo estiver vazia, o chamado nao entra.
--     FECHAMENTO: close_date no periodo, I/R, status terminal (mesma lista da
--       Decision, por codigo), com grupo atual A2B ou alguma transferencia
--       de grupo para o grupo A2B. A exigencia de o grupo NO FECHAMENTO ser a
--       A2B (historico de transferencias) e aplicada em [5]/[6.2].
--     RESOLUCAO: resolve_date no periodo, I/R, com grupo atual A2B ou
--       alguma transferencia de grupo para o grupo A2B. A exigencia de a
--       resolucao ter ocorrido na posse do grupo A2B e aplicada em [6.2].
--------------------------------------------------------------------------------
IF OBJECT_ID('tempdb..#P4_Periodo') IS NOT NULL DROP TABLE #P4_Periodo;
SELECT
    r.id,
    r.persid,
    r.ref_num,
    r.[type],
    r.priority,
    r.status,
    r.category,
    r.group_id,
    r.log_agent,
    r.assignee,
    r.affected_rc,
    r.open_date,
    r.resolve_date,
    r.close_date,
    LTRIM(RTRIM(CONVERT(nvarchar(4000), r.summary))) AS resumo
INTO #P4_Periodo
FROM dbo.call_req AS r
WHERE r.[type] IN ('I', 'R')
  -- Corte contratual pela ABERTURA ORIGINAL (call_req.open_date, epoch UTC):
  -- so chamados abertos a partir de 25/11/2026 00:00 (Brasilia) sao do
  -- Contrato 44/2026. Aberto antes = Contrato 34/2020 (A2B), mesmo que feche,
  -- reabra ou volte ao grupo depois; o tempo nunca e dividido entre contratos.
  AND r.open_date >= @InicioApuracaoEpoch
  AND (
        (    @DataReferencia = N'FECHAMENTO'
         AND r.close_date IS NOT NULL
         AND r.close_date >= @IniEpoch
         AND r.close_date <  @FimEpoch
         AND (    r.group_id = @GrupoA2B
               OR EXISTS (
                      SELECT 1
                      FROM dbo.act_log AS al
                      WHERE al.call_req_id = r.persid
                        AND al.[type] = 'TR'
                        AND CONVERT(nvarchar(4000), al.[description])
                            LIKE N'%Transferir Grupo de %para ''' + @GrupoA2BNome + N'''%'
                  )
             )
         AND r.status IN (
                'CL',        -- Resolvido, concluido
                'CLD',       -- Fechado, Solucao Implantada
                'CLUNRSLV',  -- Nao resolvido, fechado
                'CNCL',      -- Cancelada
                'ATGR',      -- Cancelado
                'END',       -- Encerrado
                'PC',        -- Fechado, solucao nao implantada
                'RE',        -- Resolvido, Solucao Definida
                'VARES'      -- Resolvido pelo VA
             )
        )
     OR (    @DataReferencia = N'RESOLUCAO'
         AND r.resolve_date IS NOT NULL
         AND r.resolve_date >= @IniEpoch
         AND r.resolve_date <  @FimEpoch
         AND (    r.group_id = @GrupoA2B
               OR EXISTS (
                      SELECT 1
                      FROM dbo.act_log AS al
                      WHERE al.call_req_id = r.persid
                        AND al.[type] = 'TR'
                        AND CONVERT(nvarchar(4000), al.[description])
                            LIKE N'%Transferir Grupo de %para ''' + @GrupoA2BNome + N'''%'
                  )
             )
        )
      )
OPTION (RECOMPILE);
CREATE UNIQUE CLUSTERED INDEX IX_P4_Periodo ON #P4_Periodo (id);
CREATE UNIQUE INDEX IX_P4_Periodo_persid ON #P4_Periodo (persid);

--------------------------------------------------------------------------------
-- [4] Eventos de grupo e de status desses chamados, da abertura ao fechamento
--     (sem fechamento: todos os eventos registrados; o calculo termina nos
--     marcos, nunca na data atual), com os nomes extraidos do texto padrao do
--     act_log:
--       TR: ""Transferir Grupo de 'X' para 'Y'""
--       status: ""Status alterado de 'X' para 'Y'."", nos registros de status
--       do proprio chamado (ST, RE = ida para homologacao, RO = reabertura,
--       CL, CLREQ). O texto vem de description; quando ela traz so o
--       comentario do analista, de action_desc. Outros tipos (REL_TICKET de
--       mudanca relacionada, LOG...) nunca viram status do chamado.
--       SOLN: solucao registrada, que muda o status sem gravar a transicao
--     Transferencia so de responsavel nao tem grupo_de/grupo_para e nao muda a
--     posse.
--------------------------------------------------------------------------------
IF OBJECT_ID('tempdb..#P4_Log') IS NOT NULL DROP TABLE #P4_Log;
SELECT
    p.id,
    al.id AS log_id,
    al.system_time,
    al.[type],
    g.grupo_de,
    g.grupo_para,
    st.status_de,
    st.status_para
INTO #P4_Log
FROM #P4_Periodo AS p
JOIN dbo.act_log AS al
    ON al.call_req_id = p.persid
CROSS APPLY (SELECT txt = CONVERT(nvarchar(4000), al.[description])) AS t
CROSS APPLY (SELECT pg = CHARINDEX(N'Transferir Grupo de ''', t.txt)) AS pg
CROSS APPLY (
    SELECT resto = CASE WHEN al.[type] = 'TR' AND pg.pg > 0
                        THEN SUBSTRING(t.txt, pg.pg + 21, 4000) END
) AS rg
CROSS APPLY (
    SELECT
        grupo_de = CASE WHEN CHARINDEX(N'''', rg.resto) > 0
                        THEN LEFT(rg.resto, CHARINDEX(N'''', rg.resto) - 1) END,
        para     = CASE WHEN CHARINDEX(N''' para ''', rg.resto) > 0
                        THEN SUBSTRING(rg.resto, CHARINDEX(N''' para ''', rg.resto) + 8, 4000) END
) AS g0
CROSS APPLY (
    SELECT
        grupo_de   = g0.grupo_de,
        grupo_para = CASE WHEN CHARINDEX(N'''', g0.para) > 0
                          THEN LEFT(g0.para, CHARINDEX(N'''', g0.para) - 1) END
) AS g
CROSS APPLY (
    SELECT txt_st = CASE
        WHEN al.[type] NOT IN ('ST', 'RE', 'RO', 'CL', 'CLREQ') THEN NULL
        WHEN t.txt LIKE N'Status alterado de %' THEN t.txt
        WHEN CONVERT(nvarchar(4000), al.action_desc) LIKE N'Status alterado de %'
            THEN CONVERT(nvarchar(4000), al.action_desc)
    END
) AS ts
CROSS APPLY (
    SELECT ps = CASE WHEN ts.txt_st IS NOT NULL
                     THEN CHARINDEX(N''' para ''', ts.txt_st) ELSE 0 END
) AS ps
CROSS APPLY (
    SELECT status_resto = CASE WHEN ps.ps > 0 THEN SUBSTRING(ts.txt_st, ps.ps + 8, 4000) END
) AS sr
CROSS APPLY (
    SELECT
        -- ""Status alterado de '"" tem 20 caracteres: a origem comeca no 21o.
        status_de   = CASE WHEN ps.ps > 21 THEN SUBSTRING(ts.txt_st, 21, ps.ps - 21) END,
        status_para = CASE WHEN CHARINDEX(N'''', sr.status_resto) > 0
                           THEN LEFT(sr.status_resto, CHARINDEX(N'''', sr.status_resto) - 1) END
) AS st
WHERE (al.[type] IN ('TR', 'SOLN') OR ts.txt_st IS NOT NULL)
  AND al.system_time >= p.open_date
  AND (p.close_date IS NULL OR al.system_time <= p.close_date);
CREATE CLUSTERED INDEX IX_P4_Log ON #P4_Log (id, system_time, log_id);

--------------------------------------------------------------------------------
-- [5] Grupo inicial, encerramento no grupo A2B e movimentos de entrada/saida.
--     Nasceu no grupo = o grupo de origem da primeira transferencia de grupo e
--     o grupo A2B; sem transferencia de grupo, vale o grupo atual.
--     Encerrou no grupo A2B = sem transferencia de grupo (nasceu e ficou), ou a
--     ULTIMA transferencia de grupo ate o fechamento foi uma entrada no grupo A2B:
--     o grupo NO FECHAMENTO e o grupo A2B. Transferencia gravada no mesmo segundo
--     do fechamento conta antes dele, salvo se o registro CL desse segundo tiver
--     act_log.id menor (gravado antes da transferencia).
--------------------------------------------------------------------------------
IF OBJECT_ID('tempdb..#P4_GrupoInicial') IS NOT NULL DROP TABLE #P4_GrupoInicial;
SELECT
    p.id,
    COALESCE(prim.grupo_de, LTRIM(RTRIM(ga.last_name))) AS grupo_inicial,
    ult.grupo_para AS grupo_ultima_transferencia
INTO #P4_GrupoInicial
FROM #P4_Periodo AS p
OUTER APPLY (
    SELECT TOP (1) l.grupo_de
    FROM #P4_Log AS l
    WHERE l.id = p.id
      AND l.grupo_para IS NOT NULL
    ORDER BY l.system_time, l.log_id
) AS prim
OUTER APPLY (
    SELECT TOP (1) l.grupo_para
    FROM #P4_Log AS l
    WHERE l.id = p.id
      AND l.grupo_para IS NOT NULL
      AND NOT EXISTS (
            SELECT 1
            FROM #P4_Log AS f
            WHERE f.id = l.id
              AND f.[type] = 'CL'
              AND f.system_time = p.close_date
              AND l.system_time = p.close_date
              AND f.log_id < l.log_id
      )
    ORDER BY l.system_time DESC, l.log_id DESC
) AS ult
LEFT JOIN dbo.ca_contact AS ga
    ON ga.contact_uuid = p.group_id;
CREATE UNIQUE CLUSTERED INDEX IX_P4_GrupoInicial ON #P4_GrupoInicial (id);

IF OBJECT_ID('tempdb..#P4_Movimento') IS NOT NULL DROP TABLE #P4_Movimento;
CREATE TABLE #P4_Movimento (
    id          int NOT NULL,
    momento     int NOT NULL,
    movimento   char(1) NOT NULL  -- E = entrada, S = saida
);
INSERT INTO #P4_Movimento (id, momento, movimento)
SELECT p.id, p.open_date, 'E'
FROM #P4_Periodo AS p
JOIN #P4_GrupoInicial AS gi
    ON gi.id = p.id
WHERE gi.grupo_inicial = @GrupoA2BNome;

INSERT INTO #P4_Movimento (id, momento, movimento)
SELECT l.id, l.system_time, 'E'
FROM #P4_Log AS l
WHERE l.grupo_para = @GrupoA2BNome
  AND l.grupo_de <> @GrupoA2BNome;

INSERT INTO #P4_Movimento (id, momento, movimento)
SELECT l.id, l.system_time, 'S'
FROM #P4_Log AS l
WHERE l.grupo_de = @GrupoA2BNome
  AND l.grupo_para <> @GrupoA2BNome;
CREATE CLUSTERED INDEX IX_P4_Movimento ON #P4_Movimento (id, movimento, momento);

--------------------------------------------------------------------------------
-- [6] Candidatos com os marcos e o indicador de encerramento no grupo A2B.
--------------------------------------------------------------------------------
IF OBJECT_ID('tempdb..#P4_Candidato') IS NOT NULL DROP TABLE #P4_Candidato;
SELECT
    p.id,
    p.persid,
    p.ref_num,
    p.resumo,
    p.status,
    p.category,
    p.log_agent,
    p.assignee,
    p.affected_rc,
    p.group_id,
    CASE p.[type] WHEN 'I' THEN N'Incidente' WHEN 'R' THEN N'Solicitação' END AS tipo,
    p.priority AS prioridade,
    p.open_date AS abertura_epoch,
    ent.entrada_epoch,
    COALESCE(ini.inicio_epoch, atv.atividade_epoch, ent.entrada_epoch) AS inicio_epoch,
    COALESCE(
        p.resolve_date,
        CASE WHEN NOT (sa.resolved = 0 AND sa.hold = 0) THEN re.ultimo_re END
    ) AS resolucao_epoch,
    p.close_date AS fechamento_epoch,
    p.resolve_date AS resolve_date_sdm,
    -- Encerrou no grupo A2B: sem transferencia de grupo (nasceu e ficou nela) ou a
    -- ultima transferencia de grupo ate o fechamento foi uma entrada no grupo A2B.
    CASE WHEN (gi.grupo_ultima_transferencia IS NULL AND gi.grupo_inicial = @GrupoA2BNome)
           OR gi.grupo_ultima_transferencia = @GrupoA2BNome
         THEN 1 ELSE 0 END AS encerrou_grupo
INTO #P4_Candidato
FROM #P4_Periodo AS p
JOIN #P4_GrupoInicial AS gi
    ON gi.id = p.id
JOIN dbo.cr_stat AS sa
    ON sa.code = p.status
-- Primeira entrada no grupo A2B: a abertura, se nasceu nela; senao a primeira
-- transferencia para o grupo.
OUTER APPLY (
    SELECT MIN(m.momento) AS entrada_epoch
    FROM #P4_Movimento AS m
    WHERE m.id = p.id
      AND m.movimento = 'E'
) AS ent
-- Inicio (captura): primeira passagem para 'Em andamento', com o chamado dentro
-- de uma passagem pelo grupo A2B (entrada antes do evento e nenhuma saida
-- entre a entrada e o evento, inclusive no mesmo segundo).
OUTER APPLY (
    SELECT MIN(l.system_time) AS inicio_epoch
    FROM #P4_Log AS l
    JOIN dbo.cr_stat AS sd
        ON sd.sym = l.status_para COLLATE DATABASE_DEFAULT
    WHERE l.id = p.id
      AND l.[type] IN ('ST', 'RE')
      AND sd.code = 'FIP' -- Em andamento
      AND EXISTS (
            SELECT 1
            FROM #P4_Movimento AS e
            WHERE e.id = p.id
              AND e.movimento = 'E'
              AND e.momento < l.system_time
              AND NOT EXISTS (
                    SELECT 1
                    FROM #P4_Movimento AS s
                    WHERE s.id = p.id
                      AND s.movimento = 'S'
                      AND s.momento >= e.momento
                      AND s.momento <= l.system_time
              )
      )
) AS ini
-- Fallback da captura, como na Decision: sem 'Em andamento' na posse, a primeira
-- atividade registrada na posse (qualquer act_log, exceto transferencias), com
-- o mesmo criterio de posse do Inicio. Sem atividade, vale a entrada (Tini 0).
OUTER APPLY (
    SELECT MIN(al.system_time) AS atividade_epoch
    FROM dbo.act_log AS al
    WHERE ini.inicio_epoch IS NULL
      AND al.call_req_id = p.persid
      AND ISNULL(al.[type], '') <> 'TR'
      AND al.system_time >= p.open_date
      AND (p.close_date IS NULL OR al.system_time <= p.close_date)
      AND EXISTS (
            SELECT 1
            FROM #P4_Movimento AS e
            WHERE e.id = p.id
              AND e.movimento = 'E'
              AND e.momento < al.system_time
              AND NOT EXISTS (
                    SELECT 1
                    FROM #P4_Movimento AS s
                    WHERE s.id = p.id
                      AND s.movimento = 'S'
                      AND s.momento >= e.momento
                      AND s.momento <= al.system_time
              )
      )
) AS atv
OUTER APPLY (
    SELECT MAX(l.system_time) AS ultimo_re
    FROM #P4_Log AS l
    WHERE l.id = p.id
      AND l.[type] = 'RE'
) AS re;
CREATE UNIQUE CLUSTERED INDEX IX_P4_Candidato ON #P4_Candidato (id);

--------------------------------------------------------------------------------
-- [6.1] Janelas de posse do grupo A2B.
--     Linha do tempo de grupo: a abertura (no grupo inicial) e cada
--     transferencia de grupo, em ordem de system_time e act_log.id. Cada trecho
--     vai de um evento ao seguinte; ficam os trechos em que o grupo e o grupo A2B.
--     Fora do grupo A2B nao conta; saida para o relogio; reentrada o religa;
--     todas as janelas sao somadas. Quem nasceu no grupo A2B tem a primeira
--     janela iniciando na abertura. Janela sem fim (fim NULL) = o chamado
--     continuava no grupo A2B no ultimo evento lido.
--------------------------------------------------------------------------------
IF OBJECT_ID('tempdb..#P4_LinhaGrupo') IS NOT NULL DROP TABLE #P4_LinhaGrupo;
SELECT
    c.id,
    c.abertura_epoch AS momento,
    0 AS ordem,
    CASE WHEN gi.grupo_inicial = @GrupoA2BNome THEN 1 ELSE 0 END AS no_grupo
INTO #P4_LinhaGrupo
FROM #P4_Candidato AS c
JOIN #P4_GrupoInicial AS gi
    ON gi.id = c.id
UNION ALL
SELECT
    l.id,
    l.system_time,
    l.log_id,
    CASE WHEN l.grupo_para = @GrupoA2BNome THEN 1 ELSE 0 END
FROM #P4_Log AS l
JOIN #P4_Candidato AS c
    ON c.id = l.id
WHERE l.grupo_para IS NOT NULL;

IF OBJECT_ID('tempdb..#P4_Janela') IS NOT NULL DROP TABLE #P4_Janela;
SELECT
    x.id,
    ROW_NUMBER() OVER (PARTITION BY x.id ORDER BY x.momento, x.ordem) AS passagem,
    x.momento AS ini_epoch,
    x.proximo AS fim_epoch,
    DATEADD(HOUR, -@HorasBrasilParaUTC, DATEADD(SECOND, x.momento, @Epoch)) AS ini,
    DATEADD(HOUR, -@HorasBrasilParaUTC, DATEADD(SECOND, x.proximo, @Epoch)) AS fim -- NULL = ainda no grupo A2B
INTO #P4_Janela
FROM (
    SELECT
        g.id, g.momento, g.ordem, g.no_grupo,
        LEAD(g.momento) OVER (PARTITION BY g.id ORDER BY g.momento, g.ordem) AS proximo
    FROM #P4_LinhaGrupo AS g
) AS x
WHERE x.no_grupo = 1
  AND (x.proximo IS NULL OR x.proximo > x.momento);
CREATE CLUSTERED INDEX IX_P4_Janela ON #P4_Janela (id, passagem);

--------------------------------------------------------------------------------
-- [6.2] Chamados do grupo A2B: responsabilidade validada no marco escolhido.
--     FECHAMENTO: encerrou no grupo A2B (cadeia de transferencias ate o
--       fechamento).
--     RESOLUCAO: resolve_date dentro de uma janela de posse do grupo A2B,
--       limites inclusivos; janela sem fim vale ate qualquer instante posterior.
--------------------------------------------------------------------------------
IF OBJECT_ID('tempdb..#P4_Chamado') IS NOT NULL DROP TABLE #P4_Chamado;
SELECT c.*
INTO #P4_Chamado
FROM #P4_Candidato AS c
WHERE (@DataReferencia = N'FECHAMENTO' AND c.encerrou_grupo = 1)
   OR (@DataReferencia = N'RESOLUCAO'
       AND EXISTS (
             SELECT 1
             FROM #P4_Janela AS j
             WHERE j.id = c.id
               AND c.resolve_date_sdm >= j.ini_epoch
               AND (j.fim_epoch IS NULL OR c.resolve_date_sdm <= j.fim_epoch)
       ));
CREATE UNIQUE CLUSTERED INDEX IX_P4_Chamado ON #P4_Chamado (id);

--------------------------------------------------------------------------------
-- [6.3] Data de Encerramento no grupo: ultimo encerramento da atuacao do grupo A2B,
--       como a Data de Encerramento da Decision. Encerramento = evento de status
--       (ST, RE, RO, CL...) com DESTINO 'Em homologacao' (codigo EMHOM) ou SOLN,
--       que a Decision trata como entrada implicita em homologacao. Vale so a
--       ENTRADA: o evento anterior na linha do tempo nao pode ser outro
--       encerramento ('Em homologacao' -> 'Reaberto' nao conta; SOLN depois da
--       homologacao nao e novo encerramento). Posse: mesmo criterio do Inicio.
--       Com reabertura e novo encerramento, vale o ultimo. Sem evento valido,
--       fica NULL (sem substituto por resolve_date, close_date ou atividade).
--------------------------------------------------------------------------------
IF OBJECT_ID('tempdb..#P4_Encerramento') IS NOT NULL DROP TABLE #P4_Encerramento;
SELECT
    x.id,
    MAX(x.system_time) AS encerramento_epoch
INTO #P4_Encerramento
FROM (
    SELECT
        l.id,
        l.system_time,
        z.encerra,
        LAG(z.encerra, 1, 0) OVER (PARTITION BY l.id ORDER BY l.system_time, l.log_id) AS anterior_encerra
    FROM #P4_Log AS l
    JOIN #P4_Chamado AS c
        ON c.id = l.id
    LEFT JOIN dbo.cr_stat AS sd
        ON sd.sym = l.status_para COLLATE DATABASE_DEFAULT
    CROSS APPLY (
        SELECT encerra = CASE WHEN sd.code = 'EMHOM' -- Em homologacao
                                OR l.[type] = 'SOLN' THEN 1 ELSE 0 END
    ) AS z
    WHERE l.status_para IS NOT NULL
       OR l.[type] = 'SOLN'
) AS x
WHERE x.encerra = 1
  AND x.anterior_encerra = 0
  AND EXISTS (
        SELECT 1
        FROM #P4_Movimento AS e
        WHERE e.id = x.id
          AND e.movimento = 'E'
          AND e.momento < x.system_time
          AND NOT EXISTS (
                SELECT 1
                FROM #P4_Movimento AS s
                WHERE s.id = x.id
                  AND s.movimento = 'S'
                  AND s.momento >= e.momento
                  AND s.momento <= x.system_time
          )
  )
GROUP BY x.id;
CREATE UNIQUE CLUSTERED INDEX IX_P4_Encerramento ON #P4_Encerramento (id);

--------------------------------------------------------------------------------
-- [7] Marcos em horario do Brasil, Contagem e parametros.
--------------------------------------------------------------------------------
IF OBJECT_ID('tempdb..#P4_Marco') IS NOT NULL DROP TABLE #P4_Marco;
SELECT
    c.id,
    c.persid,
    c.ref_num,
    c.resumo,
    c.status,
    c.category,
    c.log_agent,
    c.assignee,
    c.affected_rc,
    c.group_id,
    c.tipo,
    c.prioridade,
    pr.Contagem AS contagem,
    DATEADD(HOUR, -@HorasBrasilParaUTC, DATEADD(SECOND, c.abertura_epoch,   @Epoch)) AS abertura,
    DATEADD(HOUR, -@HorasBrasilParaUTC, DATEADD(SECOND, c.entrada_epoch,    @Epoch)) AS entrada,
    DATEADD(HOUR, -@HorasBrasilParaUTC, DATEADD(SECOND, c.inicio_epoch,     @Epoch)) AS inicio,
    DATEADD(HOUR, -@HorasBrasilParaUTC, DATEADD(SECOND, c.resolucao_epoch,  @Epoch)) AS resolucao,
    DATEADD(HOUR, -@HorasBrasilParaUTC, DATEADD(SECOND, c.fechamento_epoch, @Epoch)) AS fechamento,
    DATEADD(HOUR, -@HorasBrasilParaUTC, DATEADD(SECOND, enc.encerramento_epoch, @Epoch)) AS encerramento_grupo,
    pr.MetaRespostaS,
    pr.MetaResolucaoS,
    pr.FatorFAIA,
    pr.FatorFARC
INTO #P4_Marco
FROM #P4_Chamado AS c
LEFT JOIN #P4_Parametros AS pr
    ON pr.Tipo = c.tipo
   AND pr.Prioridade = c.prioridade
LEFT JOIN #P4_Encerramento AS enc
    ON enc.id = c.id;
CREATE UNIQUE CLUSTERED INDEX IX_P4_Marco ON #P4_Marco (id);

--------------------------------------------------------------------------------
-- [8] Dias uteis do Horario TCU (segunda a sexta, fora dos feriados e
--     pontos facultativos do bloco [2]), com a janela das 8h as 20h, cobrindo
--     da abertura ate o ultimo marco (Anexo VII 3.1.13).
--------------------------------------------------------------------------------
DECLARE @DiaMin date = (SELECT MIN(CONVERT(date, abertura)) FROM #P4_Marco);
DECLARE @DiaMax date = (SELECT MAX(CONVERT(date, CASE WHEN resolucao > inicio OR inicio IS NULL THEN resolucao ELSE inicio END)) FROM #P4_Marco);

IF OBJECT_ID('tempdb..#P4_DiaUtil') IS NOT NULL DROP TABLE #P4_DiaUtil;
CREATE TABLE #P4_DiaUtil (
    Dia       date NOT NULL PRIMARY KEY,
    InicioCom datetime2(0) NOT NULL,
    FimCom    datetime2(0) NOT NULL
);
IF @DiaMin IS NOT NULL AND @DiaMax IS NOT NULL
INSERT INTO #P4_DiaUtil (Dia, InicioCom, FimCom)
SELECT
    d.Dia,
    DATEADD(HOUR, @HoraInicioComercial, CONVERT(datetime2(0), d.Dia)),
    DATEADD(HOUR, @HoraFimComercial,    CONVERT(datetime2(0), d.Dia))
FROM (
    SELECT TOP (DATEDIFF(DAY, @DiaMin, @DiaMax) + 1)
        DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1, @DiaMin) AS Dia
    FROM sys.all_columns AS a
    CROSS JOIN sys.all_columns AS b
) AS d
-- 1900-01-01 foi segunda-feira: resto 5 e 6 = sabado e domingo, sem depender
-- de SET DATEFIRST.
WHERE DATEDIFF(DAY, '19000101', d.Dia) % 7 < 5
  AND NOT EXISTS (SELECT 1 FROM #P4_Feriado AS k WHERE k.Data = d.Dia)
  AND NOT EXISTS (SELECT 1 FROM #P4_FeriadoAnual AS k WHERE k.MesDia = RIGHT(CONVERT(char(10), d.Dia, 23), 5));

--------------------------------------------------------------------------------
-- [9] Status ativos e trechos ate os marcos (motor operacional, Decision
--     adaptada a posse do grupo A2B).
--     Linha do tempo de status do chamado: na abertura vale a origem do
--     primeiro evento de status (sem evento, 'Aberto, aguarda atendimento'); cada
--     evento de status (ST, RE, RO, CL...) passa a valer o status de destino ate
--     o proximo, em ordem de system_time e act_log.id. Ativos: 'Em andamento'
--     (FIP), 'Aberto, aguarda atendimento' (OP) e 'Reaberto' (REAB; orientacao
--     do gerente de 2026-10-06: a reabertura corrige um encerramento indevido e
--     o tempo conta). Os demais (Aguarda atendimento, Agendado, Em
--     homologacao...) pausam o Tempo de Atendimento.
--
--     SOLN com evidencia (2026-12-08, regra da Protect4 adaptada): o SDM pode
--     mudar o status no SOLN sem gravar a transicao. O SOLN so entra na linha
--     de status, como passagem para status nao ativo, quando o PROXIMO evento
--     de status prova a mudanca: a ida para 'Reaberto' (o trecho SOLN ->
--     reabertura e periodo resolvido) ou um evento que SAI de um status nao
--     ativo (ex.: ""de 'Agendado' para 'Em andamento'""). SOLN sem nenhum evento
--     de status depois dele tambem pausa: o SDM nao gravou outra transicao ate
--     o fim, entao foi o proprio SOLN que levou a resolucao (caso dos SOLN
--     segundos antes da resolve_date, revisao de 2026-10-05). So o SOLN seguido
--     de evento que sai de status ATIVO (o analista registrou a solucao e
--     continuou trabalhando; o SDM prova que o status nao mudou) deixa de
--     pausar. Ate 2026-12-08 todo SOLN pausava, sem exigir evidencia.
--
--     A mesma linha marca o 'Agendado' (codigo AGENDADO), usado so para
--     descontar o Agendado do Tini (bloco [10]): na abertura, quando a origem
--     do primeiro evento de status e Agendado (chamado que ja chega agendado);
--     em cada evento com destino Agendado; e no SOLN com evidencia cujo
--     proximo evento sai de Agendado.
--------------------------------------------------------------------------------
IF OBJECT_ID('tempdb..#P4_SolnPausa') IS NOT NULL DROP TABLE #P4_SolnPausa;
SELECT
    s.id,
    s.system_time,
    s.log_id,
    CASE WHEN pr.code_de = 'AGENDADO' THEN 1 ELSE 0 END AS agendado
INTO #P4_SolnPausa
FROM #P4_Log AS s
JOIN #P4_Chamado AS c
    ON c.id = s.id
OUTER APPLY (
    SELECT TOP (1) 1 AS existe, sdd.code AS code_de, sdp.code AS code_para
    FROM #P4_Log AS l
    LEFT JOIN dbo.cr_stat AS sdd
        ON sdd.sym = l.status_de COLLATE DATABASE_DEFAULT
    LEFT JOIN dbo.cr_stat AS sdp
        ON sdp.sym = l.status_para COLLATE DATABASE_DEFAULT
    WHERE l.id = s.id
      AND l.status_para IS NOT NULL
      AND (l.system_time > s.system_time
           OR (l.system_time = s.system_time AND l.log_id > s.log_id))
    ORDER BY l.system_time, l.log_id
) AS pr
WHERE s.[type] = 'SOLN'
  AND (   pr.existe IS NULL                                      -- nenhum evento de status depois
       OR pr.code_para = 'REAB'                                  -- reabertura
       OR (pr.code_de IS NOT NULL AND pr.code_de NOT IN ('FIP', 'OP', 'REAB'))); -- sai de status nao ativo

IF OBJECT_ID('tempdb..#P4_StatusLinha') IS NOT NULL DROP TABLE #P4_StatusLinha;
SELECT
    c.id,
    c.abertura_epoch AS momento,
    0 AS ordem,
    CASE WHEN pe.code_de IS NULL OR pe.code_de IN ('FIP', 'OP', 'REAB') THEN 1 ELSE 0 END AS ativo,
    CASE WHEN pe.code_de = 'AGENDADO' THEN 1 ELSE 0 END AS agendado
INTO #P4_StatusLinha
FROM #P4_Chamado AS c
OUTER APPLY (
    SELECT TOP (1) sdd.code AS code_de
    FROM #P4_Log AS l
    LEFT JOIN dbo.cr_stat AS sdd
        ON sdd.sym = l.status_de COLLATE DATABASE_DEFAULT
    WHERE l.id = c.id
      AND l.status_para IS NOT NULL
    ORDER BY l.system_time, l.log_id
) AS pe
UNION ALL
SELECT
    l.id,
    l.system_time,
    l.log_id,
    CASE WHEN sd.code IN ('FIP', 'OP', 'REAB') THEN 1 ELSE 0 END,
    CASE WHEN sd.code = 'AGENDADO' THEN 1 ELSE 0 END
FROM #P4_Log AS l
JOIN #P4_Chamado AS c
    ON c.id = l.id
LEFT JOIN dbo.cr_stat AS sd
    ON sd.sym = l.status_para COLLATE DATABASE_DEFAULT
WHERE l.status_para IS NOT NULL
UNION ALL
-- SOLN com evidencia: sem destino gravado, fica nao ativo ate o proximo evento.
SELECT
    sp.id,
    sp.system_time,
    sp.log_id,
    0,
    sp.agendado
FROM #P4_SolnPausa AS sp;

IF OBJECT_ID('tempdb..#P4_StatusAtivo') IS NOT NULL DROP TABLE #P4_StatusAtivo;
SELECT
    x.id,
    DATEADD(HOUR, -@HorasBrasilParaUTC, DATEADD(SECOND, x.momento, @Epoch)) AS ini,
    DATEADD(HOUR, -@HorasBrasilParaUTC, DATEADD(SECOND, x.proximo, @Epoch)) AS fim -- NULL = ainda ativo
INTO #P4_StatusAtivo
FROM (
    SELECT
        s.id, s.momento, s.ordem, s.ativo,
        LEAD(s.momento) OVER (PARTITION BY s.id ORDER BY s.momento, s.ordem) AS proximo
    FROM #P4_StatusLinha AS s
) AS x
WHERE x.ativo = 1
  AND (x.proximo IS NULL OR x.proximo > x.momento);
CREATE CLUSTERED INDEX IX_P4_StatusAtivo ON #P4_StatusAtivo (id, ini);

-- Trechos da linha de status em 'Agendado' (fim NULL = ainda agendado no
-- ultimo evento lido). Sao disjuntos: saem da mesma linha do tempo.
IF OBJECT_ID('tempdb..#P4_Agendado') IS NOT NULL DROP TABLE #P4_Agendado;
SELECT
    x.id,
    DATEADD(HOUR, -@HorasBrasilParaUTC, DATEADD(SECOND, x.momento, @Epoch)) AS ini,
    DATEADD(HOUR, -@HorasBrasilParaUTC, DATEADD(SECOND, x.proximo, @Epoch)) AS fim
INTO #P4_Agendado
FROM (
    SELECT
        s.id, s.momento, s.ordem, s.agendado,
        LEAD(s.momento) OVER (PARTITION BY s.id ORDER BY s.momento, s.ordem) AS proximo
    FROM #P4_StatusLinha AS s
) AS x
WHERE x.agendado = 1
  AND (x.proximo IS NULL OR x.proximo > x.momento);
CREATE CLUSTERED INDEX IX_P4_Agendado ON #P4_Agendado (id, ini);

-- Trechos de posse ate o marco: R = ate o Inicio (resposta); T = ate a
-- Resolucao (posse total, base do Tempo suspenso); S = ate a Resolucao e so em
-- status ativo (Tempo de Atendimento); A = ate o Inicio e so em 'Agendado'
-- (desconto do Tini, 2026-12-08). A esta contido em R: mesma janela de posse,
-- mesmo limite no Inicio, recortado pelos trechos em Agendado.
IF OBJECT_ID('tempdb..#P4_Trecho') IS NOT NULL DROP TABLE #P4_Trecho;
SELECT
    j.id,
    k.medida,
    j.ini AS a,
    CASE WHEN j.fim IS NULL OR j.fim > k.marco THEN k.marco ELSE j.fim END AS b
INTO #P4_Trecho
FROM #P4_Janela AS j
JOIN #P4_Marco AS m
    ON m.id = j.id
CROSS APPLY (VALUES ('R', m.inicio), ('T', m.resolucao)) AS k (medida, marco)
WHERE k.marco IS NOT NULL
  AND j.ini < k.marco;

INSERT INTO #P4_Trecho (id, medida, a, b)
SELECT
    j.id,
    'S',
    lim.a,
    lim.b
FROM #P4_Janela AS j
JOIN #P4_Marco AS m
    ON m.id = j.id
JOIN #P4_StatusAtivo AS sa
    ON sa.id = j.id
CROSS APPLY (
    SELECT
        a = (SELECT MAX(v) FROM (VALUES (j.ini), (sa.ini)) AS x (v)),
        b = (SELECT MIN(v) FROM (VALUES (j.fim), (sa.fim), (m.resolucao)) AS x (v))
) AS lim
WHERE m.resolucao IS NOT NULL
  AND lim.a < lim.b;

INSERT INTO #P4_Trecho (id, medida, a, b)
SELECT
    j.id,
    'A',
    lim.a,
    lim.b
FROM #P4_Janela AS j
JOIN #P4_Marco AS m
    ON m.id = j.id
JOIN #P4_Agendado AS ag
    ON ag.id = j.id
CROSS APPLY (
    SELECT
        a = (SELECT MAX(v) FROM (VALUES (j.ini), (ag.ini)) AS x (v)),
        b = (SELECT MIN(v) FROM (VALUES (j.fim), (ag.fim), (m.inicio)) AS x (v))
) AS lim
WHERE m.inicio IS NOT NULL
  AND lim.a < lim.b;
CREATE CLUSTERED INDEX IX_P4_Trecho ON #P4_Trecho (id, medida);

--------------------------------------------------------------------------------
-- [10] Tempos em segundos, somados sobre os trechos. Tini = posse ate o
--      Inicio, menos o tempo em 'Agendado' dentro dessa mesma posse (trechos A,
--      2026-12-08: o Agendado nao conta no tempo de resposta, em nenhuma das
--      janelas; o Inicio continua sendo o 1o 'Em andamento', nunca o
--      agendamento). O desconto e medido com o mesmo calendario de cada
--      medida: corrido no Tini e so dentro do Horario TCU nas horas do Horario
--      TCU; fora da posse ou fora do horario o Agendado ja nao contava e nao e
--      descontado de novo. Tsol = posse em status ativo ate a Resolucao; posse
--      total ate a Resolucao para o Tempo Parada Contagem NMS. As horas no
--      Horario TCU sao calculadas nas duas Contagens (informativas na 24x7,
--      cujo excesso e medido sobre o corrido).
--------------------------------------------------------------------------------
IF OBJECT_ID('tempdb..#P4_Tempo') IS NOT NULL DROP TABLE #P4_Tempo;
SELECT
    m.id,
    CASE WHEN m.inicio IS NULL THEN NULL ELSE ISNULL(cor.resp, 0) - ISNULL(cor.agend, 0) END AS tini_s,
    CASE WHEN m.resolucao IS NULL THEN NULL ELSE ISNULL(cor.sol, 0) END AS tsol_s,
    CASE WHEN m.resolucao IS NULL THEN NULL ELSE ISNULL(cor.posse, 0) END AS posse_sol_s,
    CASE WHEN m.inicio IS NULL THEN NULL ELSE ISNULL(com.resp, 0) - ISNULL(com.agend, 0) END AS com_resp_s,
    CASE WHEN m.resolucao IS NULL THEN NULL ELSE ISNULL(com.sol, 0) END AS com_sol_s
INTO #P4_Tempo
FROM #P4_Marco AS m
OUTER APPLY (
    SELECT
        SUM(CASE WHEN t.medida = 'R' THEN DATEDIFF_BIG(SECOND, t.a, t.b) END) AS resp,
        SUM(CASE WHEN t.medida = 'A' THEN DATEDIFF_BIG(SECOND, t.a, t.b) END) AS agend,
        SUM(CASE WHEN t.medida = 'S' THEN DATEDIFF_BIG(SECOND, t.a, t.b) END) AS sol,
        SUM(CASE WHEN t.medida = 'T' THEN DATEDIFF_BIG(SECOND, t.a, t.b) END) AS posse
    FROM #P4_Trecho AS t
    WHERE t.id = m.id
) AS cor
OUTER APPLY (
    SELECT
        SUM(CASE WHEN d.medida = 'R' THEN d.seg END) AS resp,
        SUM(CASE WHEN d.medida = 'A' THEN d.seg END) AS agend,
        SUM(CASE WHEN d.medida = 'S' THEN d.seg END) AS sol
    FROM (
        SELECT
            t.medida,
            DATEDIFF_BIG(SECOND,
                CASE WHEN t.a > u.InicioCom THEN t.a ELSE u.InicioCom END,
                CASE WHEN t.b < u.FimCom    THEN t.b ELSE u.FimCom    END) AS seg
        FROM #P4_Trecho AS t
        JOIN #P4_DiaUtil AS u
            ON u.Dia BETWEEN CONVERT(date, t.a) AND CONVERT(date, t.b)
           AND t.b > u.InicioCom
           AND t.a < u.FimCom
        WHERE t.id = m.id
    ) AS d
) AS com;
CREATE UNIQUE CLUSTERED INDEX IX_P4_Tempo ON #P4_Tempo (id);

--------------------------------------------------------------------------------
-- [11] Calculo numerico, em segundos. Excesso por chamado = Max(T | Meta) -
--      Meta (Anexo VII, Equacoes 1 e 4): Contagem Horario TCU sobre as horas
--      dentro do Horario TCU; 24x7 sobre o tempo corrido. Indice = horas de
--      excesso (6 casas) x fator (Equacoes 2 e 5), em pontos percentuais.
--------------------------------------------------------------------------------
IF OBJECT_ID('tempdb..#P4_Calculo') IS NOT NULL DROP TABLE #P4_Calculo;
SELECT
    m.id,
    t.tini_s,
    t.tsol_s,
    t.com_resp_s,
    t.tini_s - t.com_resp_s AS ncom_resp_s,
    t.com_sol_s,
    t.tsol_s - t.com_sol_s AS ncom_sol_s,
    mt.meta_resp_s,
    mt.meta_sol_s,
    x.exc_resp_s,
    x.exc_sol_s,
    -- Tempo Parada Contagem NMS: tempo de posse ate a Resolucao em status nao
    -- ativo (corrido). Tsol + parada = posse total ate a Resolucao.
    t.posse_sol_s - t.tsol_s AS parada_s,
    -- Tempo total no grupo: posse ate a Resolucao, todas as janelas, em
    -- qualquer status (= tsol_s + parada_s). Informativo.
    t.posse_sol_s,
    CONVERT(decimal(18,6), CONVERT(decimal(18,6), x.exc_sol_s  / 3600.0000000000) * m.FatorFARC) AS indice_farc,
    CONVERT(decimal(18,6), CONVERT(decimal(18,6), x.exc_resp_s / 3600.0000000000) * m.FatorFAIA) AS indice_faia
INTO #P4_Calculo
FROM #P4_Marco AS m
JOIN #P4_Tempo AS t
    ON t.id = m.id
CROSS APPLY (
    SELECT
        meta_resp_s = CONVERT(bigint, m.MetaRespostaS),
        meta_sol_s  = CONVERT(bigint, m.MetaResolucaoS)
) AS mt
CROSS APPLY (
    SELECT
        base_resp = CASE WHEN m.contagem = N'24x7' THEN t.tini_s ELSE t.com_resp_s END,
        base_sol  = CASE WHEN m.contagem = N'24x7' THEN t.tsol_s ELSE t.com_sol_s  END
) AS b
CROSS APPLY (
    SELECT
        exc_resp_s = CASE WHEN mt.meta_resp_s IS NULL OR b.base_resp IS NULL THEN NULL
                          WHEN b.base_resp > mt.meta_resp_s THEN b.base_resp - mt.meta_resp_s
                          ELSE 0 END,
        exc_sol_s  = CASE WHEN mt.meta_sol_s IS NULL OR b.base_sol IS NULL THEN NULL
                          WHEN b.base_sol > mt.meta_sol_s THEN b.base_sol - mt.meta_sol_s
                          ELSE 0 END
) AS x;
CREATE UNIQUE CLUSTERED INDEX IX_P4_Calculo ON #P4_Calculo (id);

--------------------------------------------------------------------------------
-- [12] Linhas finais, no esquema da tabela de apuracao da Decision.
--      As 31 colunas da tabela visivel da Decision (pagina Apuracao do painel
--      Decision, visual fd8c74a2d452a6b57ea3) saem com os MESMOS nomes e na
--      MESMA ordem relativa; os dados sao os da Protect4. Os tres nomes que
--      traziam a palavra Decision foram renomeados por decisao do usuario
--      (2026-12-11): [Data Entrada Grupo Protect4], [Data de Encerramento
--      Protect4] e [Tempo Total Protect4].
--      Colunas acrescentadas (nomes reais da Virtual TI): [Meta Resposta (h)]
--      e [Contagem] depois de [Tempo Primeiro Atendimento]; [Meta Resolucao
--      (h)] depois de [Tempo de Atendimento]. [Contagem] e a ""Cobertura"" da
--      Tabela 1 e vale para FAIA e FARC (mesma chave Tipo + Prioridade).
--      Colunas auxiliares (fim do resultado, nao vao para a tabela visivel):
--      ciclo, fatores, valores numericos em segundos e posse anterior ao
--      inicio da apuracao.
--------------------------------------------------------------------------------
IF OBJECT_ID('tempdb..#P4_Saida') IS NOT NULL DROP TABLE #P4_Saida;
SELECT
    m.ref_num AS [SDM],
    ISNULL(pc.sym, N'N/A') AS [Categoria],
    m.resumo AS [Resumo],
    ic.resource_name AS [Item de Configuração],
    m.tipo AS [Tipo Chamado],
    LTRIM(RTRIM(
        CASE
            WHEN (ISNULL(la.first_name, N'') <> N'' OR ISNULL(la.last_name, N'') <> N'')
                THEN CONCAT(ISNULL(la.first_name, N''), N' ', ISNULL(la.last_name, N''))
            WHEN ISNULL(la.userid, N'') <> N'' THEN la.userid
            ELSE N'N/A'
        END
    )) AS [Responsável Abertura],
    LTRIM(RTRIM(
        CASE
            WHEN (ISNULL(asg.first_name, N'') <> N'' OR ISNULL(asg.last_name, N'') <> N'')
                THEN CONCAT(ISNULL(asg.first_name, N''), N' ', ISNULL(asg.last_name, N''))
            WHEN ISNULL(asg.userid, N'') <> N'' THEN asg.userid
            ELSE N'N/A'
        END
    )) AS [Responsável Atendimento],
    CASE m.prioridade
        WHEN 1 THEN N'1 - Máxima'
        WHEN 2 THEN N'2 - Alta'
        WHEN 3 THEN N'3 - Média'
        WHEN 4 THEN N'4 - Baixa'
        WHEN 5 THEN N'5 - Mínima'
        ELSE N'NãoInformada'
    END AS [Severidade],
    ISNULL(st.sym, N'N/A') AS [Status],
    CASE WHEN EXISTS (
            SELECT 1
            FROM dbo.act_log AS al
            WHERE al.call_req_id = m.persid
              AND (
                    CONVERT(nvarchar(max), ISNULL(al.[type], N''))       COLLATE Latin1_General_CI_AI LIKE N'%reab%'
                 OR CONVERT(nvarchar(max), ISNULL(al.[description], N'')) COLLATE Latin1_General_CI_AI LIKE N'%reabert%'
                 OR CONVERT(nvarchar(max), ISNULL(al.action_desc, N''))   COLLATE Latin1_General_CI_AI LIKE N'%reabert%'
              )
         ) THEN N'Sim' ELSE N'Não' END AS [Indicador Reabertura],
    m.abertura AS [Data de Abertura],
    m.entrada AS [Data Entrada Grupo Protect4],
    m.inicio AS [Data Captura],
    f.tini AS [Tempo Primeiro Atendimento],
    ISNULL(f.meta_resp, N'Sem SLA contratual') AS [Meta Resposta (h)],
    ISNULL(m.contagem, N'Sem SLA contratual') AS [Contagem],
    CASE WHEN m.contagem IS NULL THEN N'Sem SLA contratual'
         WHEN c.exc_resp_s IS NULL THEN N'N/A'
         WHEN c.exc_resp_s > 0 THEN N'Não Atende'
         ELSE N'Atende' END AS [Meta Primeiro Atendimento],
    f.exc_resp AS [Primeiro Atendimento Excedido],
    CASE WHEN c.exc_resp_s IS NULL THEN NULL
         ELSE CONVERT(decimal(18, 2), c.exc_resp_s / 3600.0) END AS [nHR_FAIA],
    CASE WHEN c.exc_resp_s IS NULL THEN NULL
         ELSE CONVERT(decimal(18, 2), (c.exc_resp_s / 3600.0) * m.FatorFAIA) END AS [FAIA],
    m.encerramento_grupo AS [Data de Encerramento Protect4],
    m.resolucao AS [Data Resolução],
    m.fechamento AS [Data de Encerramento Total do Chamado],
    f.total AS [Tempo Total Protect4],
    f.parada AS [Tempo Suspenso],
    f.tsol AS [Tempo de Atendimento],
    ISNULL(f.meta_sol, N'Sem SLA contratual') AS [Meta Resolução (h)],
    CASE WHEN m.contagem IS NULL THEN N'Sem SLA contratual'
         WHEN c.exc_sol_s IS NULL THEN N'N/A'
         WHEN c.exc_sol_s > 0 THEN N'Não Atende'
         ELSE N'Atende' END AS [Meta Atendimento],
    f.exc_sol AS [Tempo Atendimento Excedido],
    CASE WHEN c.exc_sol_s IS NULL THEN NULL
         ELSE CONVERT(decimal(18, 2), c.exc_sol_s / 3600.0) END AS [nHR_FARC],
    CASE WHEN c.exc_sol_s IS NULL THEN NULL
         ELSE CONVERT(decimal(18, 2), (c.exc_sol_s / 3600.0) * m.FatorFARC) END AS [FARC],
    N'-' AS [Acordo Prazo],
    N'-' AS [Acordo Qualidade],
    N'-' AS [Justificativa],
    -- ===================== AUXILIARES (fora da tabela visivel) ===============
    -- Ciclo 25-24 pela data que define o periodo (@DataReferencia).
    cic.inicio AS [Início do Ciclo],
    DATEADD(DAY, -1, cic.fim) AS [Fim do Ciclo],
    CONCAT(CONVERT(char(10), cic.inicio, 103), N' a ', CONVERT(char(10), DATEADD(DAY, -1, cic.fim), 103)) AS [Ciclo],
    CASE WHEN cic.fim > @HojeBrasil THEN N'Em andamento' ELSE N'Encerrado' END AS [Situação do Ciclo],
    -- Competencia financeira (mes-calendario: Edital, Anexo III, 2.2; Termo de
    -- Contrato, 46.3). Visao SEPARADA do ciclo operacional 25-24: o total de uma
    -- competencia so e completo se a situacao for 'Completa'.
    DATEFROMPARTS(YEAR(rf.ref), MONTH(rf.ref), 1) AS [Competência],
    CONCAT(RIGHT(CONCAT(N'0', MONTH(rf.ref)), 2), N'/', YEAR(rf.ref)) AS [Competência (mês)],
    CASE WHEN DATEFROMPARTS(YEAR(rf.ref), MONTH(rf.ref), 1) < CONVERT(date, @InicioApuracaoProtect4)
              THEN N'Parcial: apuração começa em 25/11/2026'
         WHEN DATEFROMPARTS(YEAR(rf.ref), MONTH(rf.ref), 1) < CONVERT(date, @JanelaInicio)
              THEN N'Parcial: início fora do período carregado'
         WHEN DATEADD(MONTH, 1, DATEFROMPARTS(YEAR(rf.ref), MONTH(rf.ref), 1)) > @HojeBrasil
              THEN N'Em andamento'
         WHEN DATEADD(MONTH, 1, DATEFROMPARTS(YEAR(rf.ref), MONTH(rf.ref), 1)) > CONVERT(date, @JanelaFim)
              THEN N'Parcial: fim fora do período carregado'
         ELSE N'Completa' END AS [Situação da Competência],
    m.prioridade AS [Prioridade (número)],
    m.FatorFAIA AS [Fator FAIA],
    m.FatorFARC AS [Fator FARC],
    c.tini_s AS [Tempo Primeiro Atendimento (s)],
    c.meta_resp_s AS [Meta Resposta (s)],
    c.exc_resp_s AS [Primeiro Atendimento Excedido (s)],
    c.tsol_s AS [Tempo de Atendimento (s)],
    c.meta_sol_s AS [Meta Resolução (s)],
    c.exc_sol_s AS [Tempo Atendimento Excedido (s)],
    -- Posse do grupo antes de @InicioApuracaoProtect4 (atendimento iniciado no
    -- periodo do Contrato 34/2020 e encerrado no do 44/2026). Informativo: o
    -- chamado pertence ao ciclo do fechamento; o tempo e o da linha do tempo
    -- inteira do chamado, como na A2B. Ver limitacoes na documentacao.
    CASE WHEN EXISTS (SELECT 1 FROM #P4_Janela AS j WHERE j.id = m.id AND j.ini_epoch < @InicioApuracaoEpoch)
         THEN N'Sim' ELSE N'Não' END AS [Posse antes do início da apuração]
INTO #P4_Saida
FROM #P4_Marco AS m
JOIN #P4_Calculo AS c
    ON c.id = m.id
-- Juncoes pela chave primaria do lado direito: no maximo uma linha cada.
LEFT JOIN dbo.cr_stat AS st
    ON st.code = m.status
LEFT JOIN dbo.prob_ctg AS pc
    ON pc.persid = m.category
LEFT JOIN dbo.ca_contact AS la
    ON la.contact_uuid = m.log_agent
LEFT JOIN dbo.ca_contact AS asg
    ON asg.contact_uuid = m.assignee
LEFT JOIN dbo.ca_owned_resource AS ic
    ON ic.own_resource_uuid = m.affected_rc
CROSS APPLY (
    SELECT ref = CONVERT(date, CASE WHEN @DataReferencia = N'FECHAMENTO' THEN m.fechamento ELSE m.resolucao END)
) AS rf
CROSS APPLY (
    SELECT inicio = CASE WHEN DAY(rf.ref) >= 25
                         THEN DATEFROMPARTS(YEAR(rf.ref), MONTH(rf.ref), 25)
                         ELSE DATEADD(MONTH, -1, DATEFROMPARTS(YEAR(rf.ref), MONTH(rf.ref), 25)) END
) AS ci
CROSS APPLY (SELECT inicio = ci.inicio, fim = DATEADD(MONTH, 1, ci.inicio)) AS cic
-- [h]:mm:ss a partir de segundos inteiros: horas = s / 3600 (sem limite de 24),
-- minutos = (s % 3600) / 60, segundos = s % 60.
CROSS APPLY (
    SELECT
        tini      = CASE WHEN c.tini_s      IS NULL THEN NULL ELSE CONCAT(c.tini_s      / 3600, N':', RIGHT(CONCAT(N'0', c.tini_s      % 3600 / 60), 2), N':', RIGHT(CONCAT(N'0', c.tini_s      % 60), 2)) END,
        tsol      = CASE WHEN c.tsol_s      IS NULL THEN NULL ELSE CONCAT(c.tsol_s      / 3600, N':', RIGHT(CONCAT(N'0', c.tsol_s      % 3600 / 60), 2), N':', RIGHT(CONCAT(N'0', c.tsol_s      % 60), 2)) END,
        meta_resp = CASE WHEN c.meta_resp_s IS NULL THEN NULL ELSE CONCAT(c.meta_resp_s / 3600, N':', RIGHT(CONCAT(N'0', c.meta_resp_s % 3600 / 60), 2), N':', RIGHT(CONCAT(N'0', c.meta_resp_s % 60), 2)) END,
        meta_sol  = CASE WHEN c.meta_sol_s  IS NULL THEN NULL ELSE CONCAT(c.meta_sol_s  / 3600, N':', RIGHT(CONCAT(N'0', c.meta_sol_s  % 3600 / 60), 2), N':', RIGHT(CONCAT(N'0', c.meta_sol_s  % 60), 2)) END,
        exc_resp  = CASE WHEN c.exc_resp_s  IS NULL THEN NULL ELSE CONCAT(c.exc_resp_s  / 3600, N':', RIGHT(CONCAT(N'0', c.exc_resp_s  % 3600 / 60), 2), N':', RIGHT(CONCAT(N'0', c.exc_resp_s  % 60), 2)) END,
        exc_sol   = CASE WHEN c.exc_sol_s   IS NULL THEN NULL ELSE CONCAT(c.exc_sol_s   / 3600, N':', RIGHT(CONCAT(N'0', c.exc_sol_s   % 3600 / 60), 2), N':', RIGHT(CONCAT(N'0', c.exc_sol_s   % 60), 2)) END,
        parada    = CASE WHEN c.parada_s    IS NULL THEN NULL ELSE CONCAT(c.parada_s    / 3600, N':', RIGHT(CONCAT(N'0', c.parada_s    % 3600 / 60), 2), N':', RIGHT(CONCAT(N'0', c.parada_s    % 60), 2)) END,
        total     = CASE WHEN c.posse_sol_s IS NULL THEN NULL ELSE CONCAT(c.posse_sol_s / 3600, N':', RIGHT(CONCAT(N'0', c.posse_sol_s % 3600 / 60), 2), N':', RIGHT(CONCAT(N'0', c.posse_sol_s % 60), 2)) END
) AS f;

-- <<< MOTOR PROTECT4 ----------------------------------------------------------

--------------------------------------------------------------------------------
-- Resultado unico: uma linha por chamado (SDM).
--------------------------------------------------------------------------------
SELECT
    [SDM],
    [Categoria],
    [Resumo],
    [Item de Configuração],
    [Tipo Chamado],
    [Responsável Abertura],
    [Responsável Atendimento],
    [Severidade],
    [Status],
    [Indicador Reabertura],
    [Data de Abertura],
    [Data Entrada Grupo Protect4],
    [Data Captura],
    [Tempo Primeiro Atendimento],
    [Meta Resposta (h)],
    [Contagem],
    [Meta Primeiro Atendimento],
    [Primeiro Atendimento Excedido],
    [nHR_FAIA],
    [FAIA],
    [Data de Encerramento Protect4],
    [Data Resolução],
    [Data de Encerramento Total do Chamado],
    [Tempo Total Protect4],
    [Tempo Suspenso],
    [Tempo de Atendimento],
    [Meta Resolução (h)],
    [Meta Atendimento],
    [Tempo Atendimento Excedido],
    [nHR_FARC],
    [FARC],
    [Acordo Prazo],
    [Acordo Qualidade],
    [Justificativa],
    [Início do Ciclo],
    [Fim do Ciclo],
    [Ciclo],
    [Situação do Ciclo],
    [Competência],
    [Competência (mês)],
    [Situação da Competência],
    [Prioridade (número)],
    [Fator FAIA],
    [Fator FARC],
    [Tempo Primeiro Atendimento (s)],
    [Meta Resposta (s)],
    [Primeiro Atendimento Excedido (s)],
    [Tempo de Atendimento (s)],
    [Meta Resolução (s)],
    [Tempo Atendimento Excedido (s)],
    [Posse antes do início da apuração]
FROM #P4_Saida
ORDER BY [Data de Encerramento Total do Chamado], [SDM];
",
            // ---- Particao (atualizacao incremental) --------------------------
            // RangeStart e RangeEnd sao os parametros do Power BI (DateTime,
            // horario de Brasilia). O Power BI troca os valores a cada particao;
            // no Desktop, valem os valores dos parametros.
            ParticaoInicio = RangeStart,
            ParticaoFim = RangeEnd,
            Consulta = Value.NativeQuery(Sql.Database("bdados-14r", "mdb"), SqlTexto, [Feriados = FeriadosJson, RangeStart = ParticaoInicio, RangeEnd = ParticaoFim], [EnableFolding = false]),
            // O SQL ja filtra pela particao; este filtro, semiaberto e na mesma
            // coluna (data ou data/hora), garante que nenhuma linha fique em duas
            // particoes.
            Resultado = Table.SelectRows(Consulta, each DateTime.From([#"Início do Ciclo"]) >= ParticaoInicio and DateTime.From([#"Início do Ciclo"]) < ParticaoFim)
        in
            Resultado
in
    Fonte