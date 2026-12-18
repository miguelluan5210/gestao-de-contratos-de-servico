let
    FonteTipada = #table(type table [Turno=Int64.Type], {{1},{2},{3}}),
    ComNome = Table.AddColumn(FonteTipada,"Nome",each "Turno " & Text.From([Turno]),type text),
    TiposFinais = Table.TransformColumnTypes(
        ComNome,
        {
            {"Turno", Int64.Type},
            {"Nome", type text}
        },
        "pt-BR"
    )
in
    TiposFinais
