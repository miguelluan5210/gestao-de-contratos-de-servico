let
    ConsultaInicial = [
        #"$select" = "Id,AttachmentFiles/FileName,AttachmentFiles/ServerRelativeUrl",
        #"$expand" = "AttachmentFiles",
        #"$orderby" = "Id asc",
        #"$top" = "2000"
    ],
    LerPagina = (Consulta as record) as record =>
        let
            Resposta = Json.Document(
                Web.Contents(
                    "https://empresa.sharepoint.com/sites/processos",
                    [
                        RelativePath = "_api/web/lists(guid'8c028e6a-865f-4760-9e13-aa4e9c896f41')/items",
                        Query = Consulta,
                        Headers = [Accept = "application/json;odata=nometadata"],
                        Timeout = #duration(0,0,5,0)
                    ]
                )
            ),
            Corpo = if Record.HasFields(Resposta,"d") then Resposta[d] else Resposta,
            Itens =
                if Record.HasFields(Corpo,"value") then Corpo[value]
                else if Record.HasFields(Corpo,"results") then Corpo[results]
                else error Error.Record("Resposta inesperada","O SharePoint não retornou a lista de itens para consultar os anexos.",null),
            ProximoLink = List.First(
                List.RemoveNulls(
                    List.Transform({"odata.nextLink","@odata.nextLink","__next"},each Record.FieldOrDefault(Corpo,_,null))
                ),
                null
            ),
            ProximaConsulta =
                if ProximoLink=null then null
                else Record.Combine({ConsultaInicial,Uri.Parts(ProximoLink)[Query]})
        in
            [Itens=Itens,ProximaConsulta=ProximaConsulta],
    Paginas = List.Generate(
        () => [Pagina=LerPagina(ConsultaInicial)],
        each [Pagina]<>null,
        each [Pagina=if [Pagina][ProximaConsulta]=null then null else LerPagina([Pagina][ProximaConsulta])],
        each [Pagina][Itens]
    ),
    Itens = List.Combine(Paginas),
    ListaAnexos = (Valor as any) as list =>
        if Valor=null then {}
        else if Value.Is(Valor,type list) then Valor
        else if Value.Is(Valor,type record) and Record.HasFields(Valor,"results") then Valor[results]
        else error Error.Record("Anexos não expandidos","O SharePoint não retornou os detalhes dos anexos.",null),
    Registros = List.Combine(
        List.Transform(
            Itens,
            (Item as record) =>
                let
                    IdItem = Record.FieldOrDefault(Item,"Id",Record.FieldOrDefault(Item,"ID",null)),
                    Arquivos = ListaAnexos(Record.FieldOrDefault(Item,"AttachmentFiles",null))
                in
                    List.Transform(
                        Arquivos,
                        (Anexo as record) => [
                            ID=Int64.From(IdItem),
                            Arquivo=Record.FieldOrDefault(Anexo,"FileName",null),
                            Caminho=Record.FieldOrDefault(Anexo,"ServerRelativeUrl",null)
                        ]
                    )
        )
    ),
    Base = Table.FromRecords(Registros,type table [ID=Int64.Type,Arquivo=nullable text,Caminho=nullable text]),
    ComArquivo = Table.SelectRows(Base,each [ID]<>null and [Arquivo]<>null and [Caminho]<>null),
    ComURL = Table.AddColumn(
        ComArquivo,
        "URL",
        each "https://empresa.sharepoint.com/sites/processos" & Text.Combine(List.Transform(Text.Split([Caminho],"/"),each Uri.EscapeDataString(_)),"/"),
        type text
    ),
    ComPrioridade = Table.AddColumn(
        ComURL,
        "Prioridade",
        each if List.Contains({"jpg","jpeg","png","webp","gif","bmp","tif","tiff"},Text.Lower(List.Last(Text.Split([Arquivo],".")))) then 0 else 1,
        Int64.Type
    ),
    Resultado = Table.Distinct(Table.SelectColumns(ComPrioridade,{"ID","Arquivo","URL","Prioridade"}),{"ID","URL"}),
    TiposFinais = Table.TransformColumnTypes(
        Resultado,
        {
            {"ID", Int64.Type},
            {"Arquivo", type text},
            {"URL", type text},
            {"Prioridade", Int64.Type}
        },
        "pt-BR"
    )
in
    TiposFinais
