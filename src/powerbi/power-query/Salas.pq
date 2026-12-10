let
    Agrupado = Table.Group(FaixasSalas,{"Sala","GrupoMapa","Ordem"},{
        {"FornoInicial",each List.Min([FornoInicial]),Int64.Type},
        {"FornoFinal",each List.Max([FornoFinal]),Int64.Type},
        {"TotalFornos",each List.Sum([TotalFornos]),Int64.Type}
    }),
    Ordenado = Table.Sort(Agrupado,{{"Ordem",Order.Ascending}}),
    TiposFinais = Table.TransformColumnTypes(Ordenado,{
        {"Sala",type text},{"GrupoMapa",type text},{"Ordem",Int64.Type},
        {"FornoInicial",Int64.Type},{"FornoFinal",Int64.Type},{"TotalFornos",Int64.Type}
    },"pt-BR")
in
    TiposFinais
