let
    Fonte = SharePoint.Tables("https://empresa.sharepoint.com/sites/processos",[Implementation="2.0",ViewMode="All"]),
    ItensOrigem = Fonte{[Id="8c028e6a-865f-4760-9e13-aa4e9c896f41"]}[Items],
    PossiveisContrato = {"ContratoId","ContratoLookupId","Contrato#Id","Contrato.Id","Contrato ID","Contrato"},
    Itens = if List.Count(List.Intersect({Table.ColumnNames(ItensOrigem),PossiveisContrato}))>0 then ItensOrigem else
        let
            Site = "https://empresa.sharepoint.com/sites/processos",
            IdLista = "8c028e6a-865f-4760-9e13-aa4e9c896f41",
            CaminhoCampos = "_api/web/lists(guid'" & IdLista & "')/fields",
            CaminhoItens = "_api/web/lists(guid'" & IdLista & "')/items",
            RespostaCampos = Json.Document(Web.Contents(Site,[RelativePath=CaminhoCampos,Query=[#"$select"="Title,InternalName,TypeAsString"],Headers=[Accept="application/json;odata=nometadata"]])),
            CamposAPI = if Record.HasFields(RespostaCampos,"value") then RespostaCampos[value]
                else if Record.HasFields(RespostaCampos,"d") then Record.FieldOrDefault(RespostaCampos[d],"results",{}) else {},
            Candidatos = List.Select(CamposAPI,(c)=>
                let titulo=Text.Lower(Text.From(Record.FieldOrDefault(c,"Title",""))),
                    tipo=Text.From(Record.FieldOrDefault(c,"TypeAsString",""))
                in Text.Contains(titulo,"contrato") and List.Contains({"Lookup","LookupMulti","Number","Integer"},tipo)),
            Campo = List.First(List.Select(Candidatos,each Text.Lower(Text.From(Record.FieldOrDefault(_,"Title","")))="contrato"),List.First(Candidatos,null)),
            NomeInterno = if Campo=null then error Error.Record("Vínculo do contrato não localizado","O SharePoint não retornou o campo do contrato nos metadados da lista de lançamentos.",null) else Text.From(Campo[InternalName]),
            TipoContrato = Text.From(Record.FieldOrDefault(Campo,"TypeAsString","")),
            CampoId = if Text.StartsWith(TipoContrato,"Lookup") then NomeInterno & "Id" else NomeInterno,
            ConsultaInicial = [#"$select"="Id," & CampoId,#"$orderby"="Id asc",#"$top"="2000"],
            LerPagina = (q as record) as record =>
                let
                    Resposta = Json.Document(Web.Contents(Site,[RelativePath=CaminhoItens,Query=q,Headers=[Accept="application/json;odata=nometadata"],Timeout=#duration(0,0,5,0)])),
                    Corpo = if Record.HasFields(Resposta,"d") then Resposta[d] else Resposta,
                    Registros = if Record.HasFields(Corpo,"value") then Corpo[value] else Record.FieldOrDefault(Corpo,"results",{}),
                    Proximo = List.First(List.RemoveNulls(List.Transform({"odata.nextLink","@odata.nextLink","__next"},each Record.FieldOrDefault(Corpo,_,null))),null),
                    NovaConsulta = if Proximo=null then null else Record.Combine({ConsultaInicial,Uri.Parts(Proximo)[Query]})
                in [Registros=Registros,ProximaConsulta=NovaConsulta],
            Paginas = List.Generate(
                ()=>[Pagina=LerPagina(ConsultaInicial)],
                each [Pagina]<>null,
                each [Pagina=if [Pagina][ProximaConsulta]=null then null else LerPagina([Pagina][ProximaConsulta])],
                each [Pagina][Registros]
            ),
            RegistrosContrato = List.Combine(Paginas),
            Vinculos = Table.FromRecords(List.Transform(RegistrosContrato,(r)=>[
                ID=try Int64.From(Record.FieldOrDefault(r,"Id",Record.FieldOrDefault(r,"ID",null))) otherwise null,
                ContratoId=try Int64.From(Record.FieldOrDefault(r,CampoId,null)) otherwise null
            ]),type table [ID=Int64.Type,ContratoId=nullable number]),
            ChaveID = List.First(List.Select({"ID","Id"},each List.Contains(Table.ColumnNames(ItensOrigem),_)),null),
            OrigemComID = if ChaveID=null then error Error.Record("ID ausente","Não foi possível associar os contratos aos lançamentos sem a coluna ID.",null)
                else Table.TransformColumns(ItensOrigem,{{ChaveID,each try Int64.From(_) otherwise null,Int64.Type}}),
            ComVinculo = Table.NestedJoin(OrigemComID,{ChaveID},Vinculos,{"ID"},"_VinculoContratoREST",JoinKind.LeftOuter),
            Resultado = Table.ExpandTableColumn(ComVinculo,"_VinculoContratoREST",{"ContratoId"},{"ContratoId"})
        in Resultado,
    Campos = {
        {"ID",{"ID","Id"}},{"Titulo",{"Title","Título","Titulo"}},{"SalaOrigem",{"Sala","field_2"}},
        {"Turno",{"Turno","field_3"}},{"FornoInicial",{"Forno inicial","field_4"}},{"FornoFinal",{"Forno final","field_5"}},
        {"FornosSalvos",{"Fornos percorridos","field_6"}},{"MetrosSalvos",{"Metros realizados","field_7"}},
        {"MaterialKg",{"Material retirado (kg)","field_8"}},{"Ticket",{"Ticket de pesagem","field_9"}},
        {"Observacoes",{"Observacoes","Observações","field_10"}},{"DataAtividade",{"DataAtividade"}},
        {"ComprimentoForno_m",{"ComprimentoForno_m"}},{"VaoForno_m",{"VaoForno_m"}},{"Meta_m",{"Meta_m"}},
        {"ResponsavelNome",{"ResponsavelNome"}},{"ResponsavelMatricula",{"ResponsavelMatricula"}},{"ResponsavelEmail",{"ResponsavelEmail"}},
        {"Modificado",{"Modified","Modificado"}},{"Criado",{"Created","Criado"}},
        {"ContratoOrigem",{"ContratoId","ContratoLookupId","Contrato#Id","Contrato.Id","Contrato ID","Contrato"}},
        {"Situacao",{"Situacao"}},
        {"TemAnexosOrigem",{"Attachments","Anexos","{HasAttachments}","Tem anexos"}}
    },
    Nomes = Table.ColumnNames(Itens),
    Mapa = List.Transform(Campos,(c)=>{c{0},List.First(List.Select(c{1},(n)=>List.Contains(Nomes,n)),null)}),
    Obrigatorios = {"ID","SalaOrigem","Turno","FornoInicial","FornoFinal","DataAtividade","ContratoOrigem","MaterialKg","MetrosSalvos"},
    Ausentes = List.Transform(List.Select(Mapa,each List.Contains(Obrigatorios,_{0}) and _{1}=null),each _{0}),
    Verificado = if List.Count(Ausentes)>0 then error Error.Record("Colunas de lançamentos ausentes",Text.Combine(Ausentes,", "),Ausentes) else Itens,
    Base = Table.FromRecords(List.Transform(Table.ToRecords(Verificado),(r)=>Record.FromList(List.Transform(Mapa,(m)=>if m{1}=null then null else Record.FieldOrDefault(r,m{1},null)),List.Transform(Mapa,each _{0}))),List.Transform(Campos,each _{0}),MissingField.UseNull),

    Texto = (v as any) as nullable text =>
        if v=null then null
        else if Value.Is(v,type record) then @Texto(Record.FieldOrDefault(v,"Value",Record.FieldOrDefault(v,"value",Record.FieldOrDefault(v,"Title",null))))
        else if Value.Is(v,type list) then if List.Count(v)=1 then @Texto(v{0}) else null
        else if Value.Is(v,type table) then if Table.RowCount(v)=1 then @Texto(Table.First(v)) else null
        else Text.Trim(Text.From(v,"pt-BR")),
    Numero = (v as any) as nullable number =>
        if v=null then null else if Value.Is(v,type number) then v
        else let s=Texto(v) in if s=null or s="" then null else try Number.FromText(s,if Text.Contains(s,",") then "pt-BR" else "en-US") otherwise null,
    Inteiro = (v as any) as nullable number => let n=Numero(v) in if n=null then null else if Number.RoundDown(n)=n then Int64.From(n) else null,
    Data = (v as any) as nullable date =>
        if v=null then null
        else if Value.Is(v,type datetimezone) then Date.From(DateTimeZone.RemoveZone(v))
        else if Value.Is(v,type date) or Value.Is(v,type datetime) then Date.From(v)
        else let s=Texto(v), iso=try Date.FromText(Text.Start(s,10),[Format="yyyy-MM-dd",Culture="en-US"]) otherwise null
        in if iso<>null then iso else try Date.FromText(s,[Culture="pt-BR"]) otherwise null,
    DataHora = (v as any) as nullable datetime => if v=null then null else try DateTime.From(v) otherwise null,
    NormalizarSala = (v as any) as text =>
        let txt=Texto(v), s=if txt=null then "" else Text.Upper(Text.Remove(txt,{" ","-"}))
        in if List.Contains({"2","S2","S02"},s) then "S02"
        else if List.Contains({"3","S3","S03"},s) then "S03"
        else if List.Contains({"4","S4","S04"},s) then "S04"
        else if List.Contains({"5","S5","S05"},s) then "S05"
        else if List.Contains({"5A","S5A","S05A"},s) then "S05"
        else if List.Contains({"5B","S5B","S05B"},s) then "S05"
        else if List.Contains({"6","S6","S06"},s) then "S06"
        else if List.Contains({"7","S7","S07"},s) then "S07" else "Revisar cadastro",

    LookupId = (v as any) as nullable number =>
        if v=null then null
        else if Value.Is(v,type table) then if Table.RowCount(v)=1 then @LookupId(Table.First(v)) else null
        else if Value.Is(v,type list) then if List.Count(v)=1 then @LookupId(v{0}) else null
        else if Value.Is(v,type record) then let k=List.First(List.Select({"lookupId","LookupId","Id","ID","id","ContratoId"},each Record.HasFields(v,_)),null) in if k=null then null else @LookupId(Record.Field(v,k))
        else Inteiro(v),
    Numeros = Table.TransformColumns(Base,List.Transform({"Turno","FornoInicial","FornoFinal","FornosSalvos","MetrosSalvos","MaterialKg","ComprimentoForno_m","VaoForno_m","Meta_m"},each {_,Numero,type nullable number})),
    // estornado no app não entra em conta nenhuma
    SemEstorno = Table.SelectRows(Numeros,each Text.Lower(Text.Trim(Text.From(Texto([Situacao]) ?? ""))) <> "estornado"),
    Textos = Table.TransformColumns(SemEstorno,List.Transform({"Titulo","SalaOrigem","Ticket","Observacoes","ResponsavelNome","ResponsavelMatricula","ResponsavelEmail"},each {_,Texto,type nullable text})),
    Tipos = Table.TransformColumns(Textos,{{"ID",Inteiro,Int64.Type},{"DataAtividade",Data,type nullable date},{"Modificado",DataHora,type nullable datetime},{"Criado",DataHora,type nullable datetime}}),
    IDsValidos = if Table.RowCount(Table.SelectRows(Tipos,each [ID]=null or [ID]<=0))>0 then error "Há lançamento sem ID válido." else if Table.RowCount(Table.Distinct(Tipos,{"ID"}))<>Table.RowCount(Tipos) then error "Há IDs de lançamento duplicados." else Tipos,
    ComData = Table.AddColumn(IDsValidos,"Data",each if [DataAtividade]<>null then [DataAtividade] else let s=[Titulo],iso=try Date.FromText(Text.Start(s,10),[Format="yyyy-MM-dd",Culture="en-US"]) otherwise null,serial=try Number.FromText(s,"en-US") otherwise null in if iso<>null then iso else if serial<>null and serial>30000 and serial<100000 then Date.AddDays(#date(1899,12,30),Number.RoundDown(serial)) else null,type nullable date),
    ComRecuperada = Table.AddColumn(ComData,"DataRecuperada",each [DataAtividade]=null and [Data]<>null,type logical),
    ComId = Table.AddColumn(ComRecuperada,"ContratoIdOrigem",each LookupId([ContratoOrigem]),Int64.Type),
    Juncao = Table.NestedJoin(ComId,{"ContratoIdOrigem"},Table.SelectRows(#"Contratos Limpeza",each [ID]>0),{"ID"},"C",JoinKind.LeftOuter),
    Contrato = Table.ExpandTableColumn(Juncao,"C",{"ID","Contrato","Sala","MetrosPorForno_m","DataInicio","DataFim","ValidacaoContrato"},{"IDContratoEncontrado","Contrato","SalaContrato","MetrosPorForno_m","DataInicioContrato","DataFimContrato","ValidacaoContrato"}),
    Vinculo = Table.AddColumn(Contrato,"VinculoContrato",each if [IDContratoEncontrado]<>null then "Vinculado" else if [ContratoIdOrigem]<>null then "Contrato não encontrado" else if [ContratoOrigem]<>null then "Vínculo não reconhecido" else "Sem contrato",type text),
    ComContratoId = Table.AddColumn(Vinculo,"ContratoId",each if [IDContratoEncontrado]=null then 0 else [IDContratoEncontrado],Int64.Type),
    Rotulo = Table.ReplaceValue(ComContratoId,null,"Sem contrato",Replacer.ReplaceValue,{"Contrato"}),
    SalaBase = Table.AddColumn(Rotulo,"SalaBase",each if [SalaContrato]<>null then [SalaContrato] else NormalizarSala([SalaOrigem]),type text),
    ComLista = Table.AddColumn(SalaBase,"FornosDoTrecho",(l)=>let a=l[FornoInicial],b=l[FornoFinal],s=l[SalaBase],faixas=Table.SelectRows(FaixasSalas,(f)=>f[Sala]=s),fornos=List.Combine(List.Transform(Table.ToRecords(faixas),(f)=>List.Numbers(f[FornoInicial],f[TotalFornos]))) in if a=null or b=null then {} else if Number.RoundDown(a)<>a or Number.RoundDown(b)<>b or not List.Contains(fornos,a) or not List.Contains(fornos,b) then {} else List.Select(fornos,each _>=List.Min({a,b}) and _<=List.Max({a,b})),type list),
    Sala = Table.AddColumn(ComLista,"Sala",each [SalaBase],type text),
    Quantidade = Table.AddColumn(Sala,"FornosCalculados",each if List.IsEmpty([FornosDoTrecho]) then null else List.Count([FornosDoTrecho]),Int64.Type),
    Metros = Table.AddColumn(Quantidade,"MetrosCalculados",each [MetrosSalvos],type nullable number),
    Conferencia = Table.AddColumn(Metros,"Validacao",each Text.Combine(List.RemoveNulls({
        if [VinculoContrato]<>"Vinculado" then [VinculoContrato] else null,
        if [Data]=null then "Data ausente" else if [ContratoId]>0 and [DataInicioContrato]<>null and [DataFimContrato]<>null and ([Data]<[DataInicioContrato] or [Data]>[DataFimContrato]) then "Data fora do contrato" else null,
        if not List.Contains({1,2,3},[Turno]) then "Turno inválido" else null,
        if [FornosCalculados]=null then "Trecho fora da sala ou inválido" else null,
        if [ContratoId]>0 and [ValidacaoContrato]<>"" then [ValidacaoContrato] else null,
        if [MetrosSalvos]=null then "Distância não informada" else if [MetrosSalvos]<0 then "Distância negativa" else null,
        if [MaterialKg]=null then "Material não informado" else if [MaterialKg]<0 then "Material negativo" else null
    }),"; "),type text),
    // o que falta pra ficar certo, mesma regra do app
    OQueFalta = Table.AddColumn(Conferencia,"Conferir",each Text.Combine(List.RemoveNulls({
        if [VinculoContrato]<>"Vinculado" then "Contrato não informado" else null,
        if [Data]=null then "Data não informada" else if [ContratoId]>0 and [DataInicioContrato]<>null and [DataFimContrato]<>null and ([Data]<[DataInicioContrato] or [Data]>[DataFimContrato]) then "Data fora do contrato" else null,
        if not List.Contains({1,2,3},[Turno]) then "Turno não informado" else null,
        if [FornosCalculados]=null then "Fornos fora da sala" else null,
        if [MetrosSalvos]=null or [MetrosSalvos]<0 then "Metros não informados" else null,
        if [MaterialKg]=null or [MaterialKg]<0 then "Peso não informado" else null
    })," · "),type text),
    ComNome = Table.AddColumn(OQueFalta,"Responsavel",each let n=List.Select(Text.Split(Text.Proper(Text.Trim([ResponsavelNome] ?? ""))," "),(x)=>x<>"") in if List.Count(n)>1 then List.First(n) & " " & List.Last(n) else Text.Combine(n," "),type text),
    Trecho = Table.AddColumn(ComNome,"Trecho",each if [FornoInicial]=null or [FornoFinal]=null then null else Text.From([FornoInicial],"pt-BR") & " a " & Text.From([FornoFinal],"pt-BR"),type nullable text),
    Link = Table.AddColumn(Trecho,"LinkItem",each "https://empresa.sharepoint.com/sites/processos/_layouts/15/listform.aspx?PageType=4&ListId=%7B8c028e6a-865f-4760-9e13-aa4e9c896f41%7D&ID=" & Text.From([ID],"en-US"),type text),
    Anexo = Table.AddColumn(Link,"Anexos",each let a=[TemAnexosOrigem] in if a=null then "Ver item" else if Value.Is(a,type table) then (if Table.RowCount(a)>0 then "Ver anexos" else "Sem anexo") else if Value.Is(a,type list) then (if List.Count(a)>0 then "Ver anexos" else "Sem anexo") else if List.Contains({"true","1","sim"},Text.Lower(Text.From(a))) then "Ver anexos" else "Sem anexo",type text),
    Resultado = Table.RemoveColumns(Anexo,{"TemAnexosOrigem","Situacao","ResponsavelMatricula","ResponsavelEmail","DataAtividade","ContratoOrigem","IDContratoEncontrado","SalaBase","FornosDoTrecho","ValidacaoContrato"}),
    TiposFinais = Table.TransformColumnTypes(
        Resultado,
        {
            {"ID", Int64.Type},
            {"Titulo", type text},
            {"SalaOrigem", type text},
            {"Sala", type text},
            {"Turno", type number},
            {"Data", type date},
            {"DataRecuperada", type logical},
            {"FornoInicial", type number},
            {"FornoFinal", type number},
            {"FornosSalvos", type number},
            {"MetrosSalvos", type number},
            {"MaterialKg", type number},
            {"Ticket", type text},
            {"Observacoes", type text},
            {"ComprimentoForno_m", type number},
            {"VaoForno_m", type number},
            {"Meta_m", type number},
            {"ResponsavelNome", type text},
            {"Modificado", type datetime},
            {"Criado", type datetime},
            {"FornosCalculados", Int64.Type},
            {"MetrosCalculados", type number},
            {"Trecho", type text},
            {"Validacao", type text},
            {"Conferir", type text},
            {"Responsavel", type text},
            {"LinkItem", type text},
            {"Anexos", type text},
            {"ContratoId", Int64.Type},
            {"ContratoIdOrigem", Int64.Type},
            {"Contrato", type text},
            {"SalaContrato", type text},
            {"VinculoContrato", type text},
            {"MetrosPorForno_m", type number},
            {"DataInicioContrato", type date},
            {"DataFimContrato", type date}
        },
        "pt-BR"
    )
in
    TiposFinais
