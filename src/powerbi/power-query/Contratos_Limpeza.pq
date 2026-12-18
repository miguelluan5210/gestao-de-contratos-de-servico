let
    Fonte = SharePoint.Tables("https://empresa.sharepoint.com/sites/processos",[ApiVersion=15]),
    Itens = Fonte{[Id="9d9634a0-939c-44f8-b918-7ccb910ce302"]}[Items],
    Campos = {{"ID",{"ID","Id"}},{"Titulo",{"Title","Título","Titulo"}},{"Sala",{"Sala"}},
        {"MetrosContratados_m",{"MetrosContratados_m"}},{"DataInicio",{"DataInicio"}},
        {"PrazoMeses",{"PrazoMeses"}},{"DataFim",{"DataFim"}},{"QtdFornosSala",{"QtdFornosSala"}},
        {"StatusContrato",{"StatusContrato"}},{"Modificado",{"Modified","Modificado"}}},
    Nomes = Table.ColumnNames(Itens),
    Mapa = List.Transform(Campos,(c)=>{c{0},List.First(List.Select(c{1},(n)=>List.Contains(Nomes,n)),null)}),
    Obrigatorios = {"ID","Sala","MetrosContratados_m","DataInicio","PrazoMeses","DataFim","QtdFornosSala","StatusContrato"},
    Ausentes = List.Transform(List.Select(Mapa,each List.Contains(Obrigatorios,_{0}) and _{1}=null),each _{0}),
    Verificado = if List.Count(Ausentes)>0 then error Error.Record("Colunas de contratos ausentes",Text.Combine(Ausentes,", "),Ausentes) else Itens,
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

    Tipos = Table.TransformColumns(Base,{{"ID",Inteiro,Int64.Type},{"Titulo",Texto,type nullable text},
        {"Sala",NormalizarSala,type text},{"MetrosContratados_m",Numero,type nullable number},
        {"QtdFornosSala",Numero,type nullable number},{"PrazoMeses",Numero,type nullable number},
        {"DataInicio",Data,type nullable date},{"DataFim",Data,type nullable date},
        {"StatusContrato",Texto,type nullable text},{"Modificado",DataHora,type nullable datetime}}),
    Status = Table.TransformColumns(Tipos,{{"StatusContrato",each if _=null or _="" then "Não informado" else if Text.Lower(_)="em andamento" then "Em andamento" else _,type text}}),
    IDsValidos = if Table.RowCount(Table.SelectRows(Status,each [ID]=null or [ID]<=0))>0 then error "Há contrato sem ID válido." else if Table.RowCount(Table.Distinct(Status,{"ID"}))<>Table.RowCount(Status) then error "Há IDs de contrato duplicados." else Status,
    ComQtd = Table.AddColumn(IDsValidos,"QtdFornosEsperada",(c)=>List.Sum(Table.SelectRows(Salas,(s)=>s[Sala]=c[Sala])[TotalFornos]),Int64.Type),
    ComValidacao = Table.AddColumn(ComQtd,"ValidacaoContrato",each Text.Combine(List.RemoveNulls({
        if [QtdFornosEsperada]=null or [QtdFornosEsperada]<=0 then "Sala inválida" else null,
        if [MetrosContratados_m]=null or [MetrosContratados_m]<=0 then "Metragem inválida" else null,
        if [QtdFornosSala]=null or [QtdFornosSala]<>[QtdFornosEsperada] then "Quantidade de fornos diferente da sala" else null,
        if [DataInicio]=null or [DataFim]=null then "Período incompleto" else if [DataFim]<[DataInicio] then "Período inválido" else null,
        if [PrazoMeses]=null or [PrazoMeses]<=0 then "Prazo inválido" else if Number.RoundDown([PrazoMeses])<>[PrazoMeses] then "Prazo não inteiro" else null
    }),"; "),type text),
    ComMetros = Table.AddColumn(ComValidacao,"MetrosPorForno_m",each if [QtdFornosSala]<>null and [QtdFornosSala]>0 and [QtdFornosSala]=[QtdFornosEsperada] and [MetrosContratados_m]<>null and [MetrosContratados_m]>0 then [MetrosContratados_m]/[QtdFornosSala] else null,type nullable number),
    ComRotulo = Table.AddColumn(ComMetros,"Contrato",each "#" & Text.From([ID],"en-US") & " · " & [Sala] & " · " & (if [DataInicio]=null then "Sem início" else Date.ToText([DataInicio],"dd/MM/yyyy","pt-BR")),type text),
    Curto = Table.AddColumn(ComRotulo,"Rotulo",each [Sala] & (if [DataInicio]=null then "" else " · " & Date.ToText([DataInicio],"MM/yy","pt-BR")),type text),
    Legado = #table(type table [ID=Int64.Type,Titulo=nullable text,Sala=text,MetrosContratados_m=nullable number,DataInicio=nullable date,PrazoMeses=nullable number,DataFim=nullable date,QtdFornosSala=nullable number,StatusContrato=text,Modificado=nullable datetime,QtdFornosEsperada=nullable number,ValidacaoContrato=text,MetrosPorForno_m=nullable number,Contrato=text,Rotulo=text],
        {{0,"Registros sem contrato","Sem contrato",null,null,null,null,null,"Sem contrato",null,null,"",null,"Sem contrato","Sem contrato"}}),
    Resultado = Table.Combine({Curto,Legado}),
    TiposFinais = Table.TransformColumnTypes(
        Resultado,
        {
            {"ID", Int64.Type},
            {"Titulo", type text},
            {"Contrato", type text},
            {"Rotulo", type text},
            {"Sala", type text},
            {"StatusContrato", type text},
            {"DataInicio", type date},
            {"DataFim", type date},
            {"PrazoMeses", type number},
            {"MetrosContratados_m", type number},
            {"QtdFornosSala", type number},
            {"QtdFornosEsperada", Int64.Type},
            {"MetrosPorForno_m", type number},
            {"Modificado", type datetime},
            {"ValidacaoContrato", type text}
        },
        "pt-BR"
    )
in
    TiposFinais
