let
    FonteTipada = #table(type table [Turno=Int64.Type], {{1},{2},{3}}),
    TiposFinais = Table.TransformColumnTypes(
        FonteTipada,
        {
            {"Turno", Int64.Type}
        },
        "pt-BR"
    )
in
    TiposFinais
