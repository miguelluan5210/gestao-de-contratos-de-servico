let
    Fonte = #table(type table [Sala=text,GrupoMapa=text,Ordem=Int64.Type,FornoInicial=Int64.Type,FornoFinal=Int64.Type],{
        {"S02","S02",1,101,232},{"S03","S03",2,301,432},
        {"S04","S04",3,501,632},{"S05","S05",4,701,829},
        {"S05","S05",4,901,1029},{"S06","S06",5,1101,1417},
        {"S07","S07",6,1501,1820}
    }),
    Total = Table.AddColumn(Fonte,"TotalFornos",each [FornoFinal]-[FornoInicial]+1,Int64.Type),
    TiposFinais = Table.TransformColumnTypes(
        Total,
        {
            {"Sala", type text},
            {"GrupoMapa", type text},
            {"Ordem", Int64.Type},
            {"FornoInicial", Int64.Type},
            {"FornoFinal", Int64.Type},
            {"TotalFornos", Int64.Type}
        },
        "pt-BR"
    )
in
    TiposFinais
