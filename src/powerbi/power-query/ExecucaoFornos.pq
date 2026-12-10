let
    Base = Table.SelectColumns(Table.SelectRows(Lancamentos,each [ContratoId]>0 and [FornosCalculados]<>null),{"ID","ContratoId","Data","FornoInicial","FornoFinal","FornosCalculados","MaterialKg"}),
    Juncao = Table.NestedJoin(Base,{"ContratoId"},FornosContrato,{"ContratoId"},"Escopo",JoinKind.Inner),
    Trecho = Table.AddColumn(Juncao,"Fornos",(l)=>Table.SelectRows(l[Escopo],(f)=>f[Forno]>=List.Min({l[FornoInicial],l[FornoFinal]}) and f[Forno]<=List.Max({l[FornoInicial],l[FornoFinal]})),type table [ContratoId=Int64.Type,Sala=text,Forno=Int64.Type,ChaveForno=text,MetrosPorForno_m=nullable number]),
    Expandido = Table.ExpandTableColumn(Table.RemoveColumns(Trecho,{"Escopo"}),"Fornos",{"Forno","Sala","ChaveForno","MetrosPorForno_m"}),
    Material = Table.AddColumn(Expandido,"MaterialRateado_kg",each if [MaterialKg]=null then null else [MaterialKg]/[FornosCalculados],type nullable number),
    Ordem = Table.AddColumn(Material,"OrdemData",each if [Data]=null then #date(9999,12,31) else [Data],type date),
    Primeiros = Table.Group(Ordem,{"ChaveForno"},{{"PrimeiroID",each Table.First(Table.Sort(_,{{"OrdemData",Order.Ascending},{"ID",Order.Ascending}}))[ID],Int64.Type}}),
    ComPrimeiro = Table.NestedJoin(Ordem,{"ChaveForno"},Primeiros,{"ChaveForno"},"Primeiro",JoinKind.LeftOuter),
    PrimeiroExpandido = Table.ExpandTableColumn(ComPrimeiro,"Primeiro",{"PrimeiroID"}),
    Flag = Table.AddColumn(PrimeiroExpandido,"PrimeiraExecucao",each [ID]=[PrimeiroID],type logical),
    Resultado = Table.TransformColumnTypes(Table.SelectColumns(Flag,{"ID","ContratoId","Forno","Sala","ChaveForno","MetrosPorForno_m","MaterialRateado_kg","PrimeiraExecucao"}),{{"ID",Int64.Type},{"ContratoId",Int64.Type},{"Forno",Int64.Type}}),
    TiposFinais = Table.TransformColumnTypes(
        Resultado,
        {
            {"ID", Int64.Type},
            {"ContratoId", Int64.Type},
            {"Forno", Int64.Type},
            {"Sala", type text},
            {"ChaveForno", type text},
            {"MetrosPorForno_m", type number},
            {"MaterialRateado_kg", type number},
            {"PrimeiraExecucao", type logical}
        },
        "pt-BR"
    )
in
    TiposFinais
