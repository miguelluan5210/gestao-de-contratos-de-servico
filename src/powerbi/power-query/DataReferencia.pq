let
    Hoje = Date.From(DateTimeZone.SwitchZone(DateTimeZone.FixedUtcNow(),-3)),
    Base = Table.SelectRows(Calendario,each [Data]<=Hoje),
    Resultado = Table.SelectColumns(Base,{"Data","Dia"}),
    TiposFinais = Table.TransformColumnTypes(
        Resultado,
        {
            {"Data", type date},
            {"Dia", type text}
        },
        "pt-BR"
    )
in
    TiposFinais
