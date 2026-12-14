// =============================================================================
// Power BI - consulta do relatorio (unica), com feriados do SharePoint
// Fonte SQL: queries/consulta_protect4_registrados_encerrados.sql
//
// GERADO por tools/gerar_powerbi_m.ps1 a partir de queries/consulta_protect4_registrados_encerrados.sql.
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

            // ---- Consulta SQL (queries/consulta_protect4_registrados_encerrados.sql) ----------------------------
            SqlTexto = "USE mdb;
SET NOCOUNT ON;
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

--------------------------------------------------------------------------------
-- Consulta de referencia de VOLUMETRIA - Protect4 (CONTRATO n. 44/2026 SEGEDAM)
--
-- Populacao canonica de chamados REGISTRADOS e ENCERRADOS do painel Protect4.
-- Alimenta as paginas Visao Geral, Movimentacao, Por Tipo e Por Categoria: todas
-- leem estas mesmas linhas; nenhum visual define a propria regra.
-- Fonte da consulta do Power BI powerbi/consulta_protect4_registrados_encerrados_power_bi.m
-- (tools/gerar_powerbi_m.ps1): so o bloco de periodo muda.
--
-- Grupo: o MESMO codigo de fornecedor/grupo da A2B no SDM,
-- 0xCE4FDD26D5053545BF4A11332BB07485 ('Fornecedores - A2B'), por determinacao
-- do usuario. A separacao entre os Contratos 34/2020 (A2B) e 44/2026 e pela
-- ABERTURA ORIGINAL do chamado (call_req.open_date >= @InicioApuracaoProtect4,
-- 25/11/2026 00:00 Brasilia), nunca pelo CNPJ, pelo nome, pela categoria ou
-- pela conta que abriu o chamado. Aberto antes do corte e sempre da A2B, mesmo
-- que entre no grupo, feche, reabra ou volte ao grupo depois.
--
-- Regra geral (sem nenhum tratamento especial do COI: sem roster, sem membros,
-- sem contas tecnicas, sem Task Scheduler/SESUC, Zabbix ou Robo COI, sem filtro
-- por log_agent). Qualquer conta, humana ou tecnica, entra pela mesma regra.
--
--   REGISTRADO  o chamado entrou no grupo pela PRIMEIRA vez: aberto
--               diretamente no grupo (data = abertura) ou transferido para o
--               grupo (data = primeira transferencia de grupo para ele). Uma
--               linha por SDM; reentradas nunca geram novo registro. A data da
--               primeira entrada decide o ciclo (eixo do evento); o contrato e
--               decidido pela abertura original (condicao adicional): chamado
--               aberto antes de @InicioApuracaoProtect4 nunca entra aqui. Quem
--               abre o chamado nao precisa ser do grupo: aberto depois do corte
--               em outro nucleo e transferido para o grupo entra na primeira
--               entrada. Nao depende de o chamado continuar no grupo nem de ter
--               sido encerrado.
--   ENCERRADO   close_date no periodo, status terminal (mesma lista, por
--               codigo, das consultas de apuracao) e grupo NO FECHAMENTO = o
--               grupo A2B (sem transferencia de grupo: nasceu e ficou; com
--               transferencia: a ultima ate o fechamento foi uma entrada no
--               grupo). Ter passado pelo grupo nao basta. Nao exige registro no
--               mesmo ciclo. Uma linha por SDM.
--
-- Tipos: todos os do SDM (Incidente, Solicitacao, Problema...), sem exclusao.
-- A matriz de SLA so cobre Incidente e Solicitacao: isso limita a APURACAO
-- (consulta_protect4_faia_farc.sql), nao a volumetria.
-- Categoria: nome original do SDM; sem categoria = '(Sem categoria)', visivel.
--
-- Ciclo: dia 25 00:00 ate dia 25 do mes seguinte 00:00 (exclusivo), horario de
-- Brasilia (UTC-3). Intervalo semiaberto na data do evento.
--
-- Execute o arquivo INTEIRO. Banco somente leitura: so cria tabelas #.
--------------------------------------------------------------------------------


-- >>> PERIODO POWER BI --------------------------------------------------------
-- Periodo da consulta do Power BI. Comentado aqui; tools/gerar_powerbi_m.ps1
-- tira o bloco PERIODO REFERENCIA acima e ativa este.
-- VARIANTE DE ARMAZENAMENTO (atualizacao incremental): TODOS os ciclos 25-24
-- desde @InicioApuracaoProtect4 (25/11/2026) ate o ciclo em andamento, sem
-- limite movel. O historico do contrato fica nas tabelas fisicas ocultas do
-- modelo ('Apuracao Particionada' e 'Volumetria Particionada'). A janela de
-- 12 ciclos que o painel MOSTRA nao e mais aplicada aqui: ela vem da tabela
-- Ciclo, e as tabelas calculadas Apuracao e Volumetria filtram o historico
-- por ela. Ver powerbi/powerbi-query.md, ""Retencao"".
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

-- Mesmo marco da consulta de apuracao (ver la a fundamentacao): primeiro ciclo
-- 25-24 integralmente posterior a vigencia maxima do Contrato 34/2020
-- (24/11/2026). Pendente de confirmacao pelo fiscal (inicio efetivo da
-- prestacao dos servicos, Edital Anexo I 5.104).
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
DECLARE @JanelaIniEpoch int = DATEDIFF(SECOND, @Epoch, DATEADD(HOUR, @HorasBrasilParaUTC, @JanelaInicio));
DECLARE @JanelaFimEpoch int = DATEDIFF(SECOND, @Epoch, DATEADD(HOUR, @HorasBrasilParaUTC, @JanelaFim));
DECLARE @InicioApuracaoEpoch int = DATEDIFF(SECOND, @Epoch, DATEADD(HOUR, @HorasBrasilParaUTC, @InicioApuracaoProtect4));

DECLARE @GrupoA2B     varbinary(16) = 0xCE4FDD26D5053545BF4A11332BB07485; -- Fornecedores - A2B
DECLARE @GrupoA2BNome nvarchar(200) =
    (SELECT LTRIM(RTRIM(c.last_name)) FROM dbo.ca_contact AS c WHERE c.contact_uuid = @GrupoA2B);
DECLARE @PadraoTR nvarchar(400) = N'%Transferir Grupo de %para ''' + @GrupoA2BNome + N'''%';

--------------------------------------------------------------------------------
-- [1] Candidatos: chamados que podem ter um evento (primeira entrada ou
--     fechamento) no periodo. Sem filtro de tipo, conta ou categoria.
--     a) abertos no periodo, com grupo atual A2B ou alguma transferencia para ele;
--     b) alterados no periodo (last_mod_dt), com transferencia para o grupo
--        A2B no periodo (primeira entrada por transferencia);
--     c) fechados no periodo, com grupo atual A2B ou alguma transferencia para ele.
--     Em todos: abertura original (open_date) a partir do corte contratual.
--     A regra de cada populacao e aplicada nos blocos [4] e [5].
--------------------------------------------------------------------------------
IF OBJECT_ID('tempdb..#P4V_Cand') IS NOT NULL DROP TABLE #P4V_Cand;
SELECT r.id, r.persid, r.ref_num, r.[type], r.priority, r.status, r.category,
       r.group_id, r.open_date, r.close_date,
       LTRIM(RTRIM(CONVERT(nvarchar(4000), r.summary))) AS resumo
INTO #P4V_Cand
FROM dbo.call_req AS r
WHERE r.open_date >= @InicioApuracaoEpoch  -- corte contratual pela abertura original
  AND (
        (r.open_date >= @IniEpoch AND r.open_date < @FimEpoch)
     OR (r.close_date >= @IniEpoch AND r.close_date < @FimEpoch)
      )
  AND (    r.group_id = @GrupoA2B
        OR EXISTS (SELECT 1 FROM dbo.act_log AS al
                   WHERE al.call_req_id = r.persid AND al.[type] = 'TR'
                     AND CONVERT(nvarchar(4000), al.[description]) LIKE @PadraoTR))
UNION
SELECT r.id, r.persid, r.ref_num, r.[type], r.priority, r.status, r.category,
       r.group_id, r.open_date, r.close_date,
       LTRIM(RTRIM(CONVERT(nvarchar(4000), r.summary)))
FROM dbo.call_req AS r
WHERE r.last_mod_dt >= @IniEpoch
  AND r.open_date >= @InicioApuracaoEpoch  -- corte contratual pela abertura original
  AND EXISTS (SELECT 1 FROM dbo.act_log AS al
              WHERE al.call_req_id = r.persid AND al.[type] = 'TR'
                AND al.system_time >= @IniEpoch AND al.system_time < @FimEpoch
                AND CONVERT(nvarchar(4000), al.[description]) LIKE @PadraoTR)
OPTION (RECOMPILE);
CREATE UNIQUE CLUSTERED INDEX IX_P4V_Cand ON #P4V_Cand (id);

--------------------------------------------------------------------------------
-- [2] Transferencias de grupo desses chamados, com o mesmo parser das
--     consultas de apuracao: ""Transferir Grupo de 'X' para 'Y'"".
--     Transferencia so de responsavel nao muda o grupo.
--------------------------------------------------------------------------------
IF OBJECT_ID('tempdb..#P4V_TR') IS NOT NULL DROP TABLE #P4V_TR;
SELECT c.id, al.id AS log_id, al.system_time, g.grupo_de, g.grupo_para
INTO #P4V_TR
FROM #P4V_Cand AS c
JOIN dbo.act_log AS al
    ON al.call_req_id = c.persid
   AND al.[type] = 'TR'
CROSS APPLY (SELECT txt = CONVERT(nvarchar(4000), al.[description])) AS t
CROSS APPLY (SELECT pg = CHARINDEX(N'Transferir Grupo de ''', t.txt)) AS pg
CROSS APPLY (SELECT resto = CASE WHEN pg.pg > 0 THEN SUBSTRING(t.txt, pg.pg + 21, 4000) END) AS rg
CROSS APPLY (
    SELECT grupo_de = CASE WHEN CHARINDEX(N'''', rg.resto) > 0
                           THEN LEFT(rg.resto, CHARINDEX(N'''', rg.resto) - 1) END,
           para     = CASE WHEN CHARINDEX(N''' para ''', rg.resto) > 0
                           THEN SUBSTRING(rg.resto, CHARINDEX(N''' para ''', rg.resto) + 8, 4000) END
) AS g0
CROSS APPLY (
    SELECT grupo_de = g0.grupo_de,
           grupo_para = CASE WHEN CHARINDEX(N'''', g0.para) > 0
                             THEN LEFT(g0.para, CHARINDEX(N'''', g0.para) - 1) END
) AS g
WHERE g.grupo_para IS NOT NULL
  AND al.system_time >= c.open_date;
CREATE CLUSTERED INDEX IX_P4V_TR ON #P4V_TR (id, system_time, log_id);

--------------------------------------------------------------------------------
-- [3] Grupo inicial, primeira entrada no grupo, grupo no fechamento e numero
--     de entradas (eventos de movimentacao) no periodo.
--     Grupo inicial = origem da primeira transferencia de grupo; sem
--     transferencia, o grupo atual. Grupo no fechamento: ultima transferencia
--     ate o fechamento (a gravada no mesmo segundo do fechamento conta antes
--     dele, salvo registro CL com act_log.id menor - mesmo criterio da apuracao,
--     aqui com o CL lido do act_log); sem transferencia, o grupo inicial.
--------------------------------------------------------------------------------
IF OBJECT_ID('tempdb..#P4V_Grupo') IS NOT NULL DROP TABLE #P4V_Grupo;
SELECT
    c.id,
    COALESCE(prim.grupo_de, LTRIM(RTRIM(ga.last_name))) AS grupo_inicial,
    LTRIM(RTRIM(ga.last_name)) AS grupo_atual,
    ent.primeira_tr_epoch,
    ult.grupo_para AS grupo_ultima_transferencia_fechamento,
    nent.entradas_periodo
INTO #P4V_Grupo
FROM #P4V_Cand AS c
LEFT JOIN dbo.ca_contact AS ga
    ON ga.contact_uuid = c.group_id
OUTER APPLY (
    SELECT TOP (1) t.grupo_de FROM #P4V_TR AS t WHERE t.id = c.id ORDER BY t.system_time, t.log_id
) AS prim
OUTER APPLY (
    SELECT MIN(t.system_time) AS primeira_tr_epoch
    FROM #P4V_TR AS t
    WHERE t.id = c.id AND t.grupo_para = @GrupoA2BNome AND t.grupo_de <> @GrupoA2BNome
) AS ent
OUTER APPLY (
    SELECT TOP (1) t.grupo_para
    FROM #P4V_TR AS t
    WHERE c.close_date IS NOT NULL
      AND t.id = c.id
      AND t.system_time <= c.close_date
      AND NOT EXISTS (
            SELECT 1 FROM dbo.act_log AS cl
            WHERE cl.call_req_id = c.persid AND cl.[type] = 'CL'
              AND cl.system_time = c.close_date AND t.system_time = c.close_date
              AND cl.id < t.log_id)
    ORDER BY t.system_time DESC, t.log_id DESC
) AS ult
OUTER APPLY (
    SELECT COUNT(*) AS entradas_periodo
    FROM #P4V_TR AS t
    WHERE t.id = c.id AND t.grupo_para = @GrupoA2BNome AND t.grupo_de <> @GrupoA2BNome
      AND t.system_time >= @JanelaIniEpoch AND t.system_time < @JanelaFimEpoch
) AS nent;
CREATE UNIQUE CLUSTERED INDEX IX_P4V_Grupo ON #P4V_Grupo (id);

--------------------------------------------------------------------------------
-- [4] Eventos: REGISTRADO (primeira entrada) e ENCERRADO (fechamento no grupo).
--------------------------------------------------------------------------------
IF OBJECT_ID('tempdb..#P4V_Evento') IS NOT NULL DROP TABLE #P4V_Evento;
SELECT
    c.id,
    N'Registrado' AS populacao,
    pe.entrada_epoch AS evento_epoch,
    CASE WHEN g.grupo_inicial = @GrupoA2BNome THEN N'Aberto no grupo'
         ELSE N'Transferido para o grupo' END AS origem
INTO #P4V_Evento
FROM #P4V_Cand AS c
JOIN #P4V_Grupo AS g
    ON g.id = c.id
CROSS APPLY (
    SELECT entrada_epoch = CASE WHEN g.grupo_inicial = @GrupoA2BNome THEN c.open_date
                                ELSE g.primeira_tr_epoch END
) AS pe
WHERE pe.entrada_epoch >= @IniEpoch
  AND pe.entrada_epoch <  @FimEpoch;

INSERT INTO #P4V_Evento (id, populacao, evento_epoch, origem)
SELECT
    c.id,
    N'Encerrado',
    c.close_date,
    CASE WHEN g.grupo_ultima_transferencia_fechamento IS NULL THEN N'Aberto no grupo'
         ELSE N'Transferido para o grupo' END
FROM #P4V_Cand AS c
JOIN #P4V_Grupo AS g
    ON g.id = c.id
WHERE c.close_date >= @IniEpoch
  AND c.close_date <  @FimEpoch
  AND c.status IN (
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
  AND (   (g.grupo_ultima_transferencia_fechamento IS NULL AND g.grupo_inicial = @GrupoA2BNome)
       OR g.grupo_ultima_transferencia_fechamento = @GrupoA2BNome);
CREATE UNIQUE CLUSTERED INDEX IX_P4V_Evento ON #P4V_Evento (populacao, id);

--------------------------------------------------------------------------------
-- [5] Resultado: uma linha por SDM em cada populacao.
--------------------------------------------------------------------------------
SELECT
    e.populacao AS [População],
    c.ref_num AS [SDM],
    CASE c.[type]
        WHEN 'I' THEN N'Incidente'
        WHEN 'R' THEN N'Solicitação'
        WHEN 'P' THEN N'Problema'
        ELSE CONCAT(N'Outro/Não mapeado: ', ISNULL(CONVERT(nvarchar(10), c.[type]), N'NULO'))
    END AS [Tipo Chamado],
    CASE c.priority
        WHEN 1 THEN N'1 - Máxima'
        WHEN 2 THEN N'2 - Alta'
        WHEN 3 THEN N'3 - Média'
        WHEN 4 THEN N'4 - Baixa'
        WHEN 5 THEN N'5 - Mínima'
        ELSE N'NãoInformada'
    END AS [Severidade],
    c.priority AS [Prioridade (número)],
    ISNULL(st.sym, N'N/A') AS [Status],
    ISNULL(pc.sym, N'(Sem categoria)') AS [Categoria],
    c.resumo AS [Resumo],
    DATEADD(HOUR, -@HorasBrasilParaUTC, DATEADD(SECOND, c.open_date, @Epoch)) AS [Data de Abertura],
    DATEADD(HOUR, -@HorasBrasilParaUTC, DATEADD(SECOND,
        CASE WHEN g.grupo_inicial = @GrupoA2BNome THEN c.open_date ELSE g.primeira_tr_epoch END, @Epoch)) AS [Data Entrada Grupo],
    DATEADD(HOUR, -@HorasBrasilParaUTC, DATEADD(SECOND, c.close_date, @Epoch)) AS [Data de Encerramento Total do Chamado],
    ev.data_evento AS [Data do Evento],
    CONVERT(date, ev.data_evento) AS [Dia do Evento],
    e.origem AS [Origem],
    cic.inicio AS [Início do Ciclo],
    DATEADD(DAY, -1, cic.fim) AS [Fim do Ciclo],
    CONCAT(CONVERT(char(10), cic.inicio, 103), N' a ', CONVERT(char(10), DATEADD(DAY, -1, cic.fim), 103)) AS [Ciclo],
    CASE WHEN cic.fim > @HojeBrasil THEN N'Em andamento' ELSE N'Encerrado' END AS [Situação do Ciclo],
    -- Competencia financeira (mes-calendario: Edital, Anexo III, 2.2; Termo de
    -- Contrato, 46.3). Visao SEPARADA do ciclo operacional 25-24: o total de uma
    -- competencia so e completo se a situacao for 'Completa'.
    DATEFROMPARTS(YEAR(ev.data_evento), MONTH(ev.data_evento), 1) AS [Competência],
    CONCAT(RIGHT(CONCAT(N'0', MONTH(ev.data_evento)), 2), N'/', YEAR(ev.data_evento)) AS [Competência (mês)],
    CASE WHEN DATEFROMPARTS(YEAR(ev.data_evento), MONTH(ev.data_evento), 1) < CONVERT(date, @InicioApuracaoProtect4)
              THEN N'Parcial: apuração começa em 25/11/2026'
         WHEN DATEFROMPARTS(YEAR(ev.data_evento), MONTH(ev.data_evento), 1) < CONVERT(date, @JanelaInicio)
              THEN N'Parcial: início fora do período carregado'
         WHEN DATEADD(MONTH, 1, DATEFROMPARTS(YEAR(ev.data_evento), MONTH(ev.data_evento), 1)) > @HojeBrasil
              THEN N'Em andamento'
         WHEN DATEADD(MONTH, 1, DATEFROMPARTS(YEAR(ev.data_evento), MONTH(ev.data_evento), 1)) > CONVERT(date, @JanelaFim)
              THEN N'Parcial: fim fora do período carregado'
         ELSE N'Completa' END AS [Situação da Competência],
    g.grupo_atual AS [Grupo Atual],
    ISNULL(g.entradas_periodo, 0) AS [Transferências para o grupo no período],
    -- Auxiliar: dia (Brasilia, AAAAMMDD) de cada entrada no grupo por
    -- transferencia, em toda a vida do chamado, separados por '|'. O modelo
    -- usa esta lista para contar as entradas na janela de 12 ciclos do painel,
    -- que pode ser menor que o periodo carregado.
    ISNULL(STUFF((
        SELECT N'|' + CONVERT(nchar(8), CONVERT(date, DATEADD(HOUR, -@HorasBrasilParaUTC, DATEADD(SECOND, t.system_time, @Epoch))), 112)
        FROM #P4V_TR AS t
        WHERE t.id = c.id AND t.grupo_para = @GrupoA2BNome AND t.grupo_de <> @GrupoA2BNome
        ORDER BY t.system_time, t.log_id
        FOR XML PATH(''), TYPE).value('.', 'nvarchar(max)'), 1, 1, N''), N'') AS [Entradas no grupo (dias)],
    1 AS [Chamados]
FROM #P4V_Evento AS e
JOIN #P4V_Cand AS c
    ON c.id = e.id
JOIN #P4V_Grupo AS g
    ON g.id = e.id
LEFT JOIN dbo.cr_stat AS st
    ON st.code = c.status
LEFT JOIN dbo.prob_ctg AS pc
    ON pc.persid = c.category
CROSS APPLY (
    SELECT data_evento = DATEADD(HOUR, -@HorasBrasilParaUTC, DATEADD(SECOND, e.evento_epoch, @Epoch))
) AS ev
CROSS APPLY (
    SELECT inicio = CASE WHEN DAY(ev.data_evento) >= 25
                         THEN DATEFROMPARTS(YEAR(ev.data_evento), MONTH(ev.data_evento), 25)
                         ELSE DATEADD(MONTH, -1, DATEFROMPARTS(YEAR(ev.data_evento), MONTH(ev.data_evento), 25)) END
) AS ci
CROSS APPLY (SELECT inicio = ci.inicio, fim = DATEADD(MONTH, 1, ci.inicio)) AS cic
ORDER BY e.populacao, ev.data_evento, c.ref_num;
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