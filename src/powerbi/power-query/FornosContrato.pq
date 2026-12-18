let
    Contratos = Table.SelectRows(#"Contratos Limpeza",each [ID]>0),
    ComSalas = Table.AddColumn(Contratos,"Escopo",(c)=>Table.SelectRows(FaixasSalas,(s)=>s[Sala]=c[Sala])),
    Base = Table.SelectColumns(ComSalas,{"ID","MetrosPorForno_m","Escopo"}),
    SalasExpandidas = Table.ExpandTableColumn(Base,"Escopo",{"Sala","FornoInicial","FornoFinal"},{"Sala","FornoInicial","FornoFinal"}),
    Lista = Table.AddColumn(SalasExpandidas,"Forno",each List.Numbers([FornoInicial],[FornoFinal]-[FornoInicial]+1),type list),
    Fornos = Table.ExpandListColumn(Lista,"Forno"),
    Renomeado = Table.RenameColumns(Fornos,{{"ID","ContratoId"}}),
    ComChave = Table.AddColumn(Renomeado,"ChaveForno",each Text.From([ContratoId],"en-US") & "|" & Text.From([Forno],"en-US"),type text),
    ComPosicao = Table.AddColumn(ComChave,"Posicao",(f)=>f[Forno]-f[FornoInicial]+List.Sum({0} & Table.SelectRows(FaixasSalas,(s)=>s[Sala]=f[Sala] and s[FornoInicial]<f[FornoInicial])[TotalFornos]),Int64.Type),
    Resultado = Table.TransformColumnTypes(Table.SelectColumns(ComPosicao,{"ContratoId","Sala","Forno","ChaveForno","MetrosPorForno_m","Posicao"}),{{"ContratoId",Int64.Type},{"Forno",Int64.Type},{"Sala",type text},{"ChaveForno",type text},{"MetrosPorForno_m",type number}}),
    TiposFinais = Table.TransformColumnTypes(
        Resultado,
        {
            {"ContratoId", Int64.Type},
            {"Sala", type text},
            {"Forno", Int64.Type},
            {"ChaveForno", type text},
            {"MetrosPorForno_m", type number},
            {"Posicao", Int64.Type}
        },
        "pt-BR"
    )
in
    TiposFinais
