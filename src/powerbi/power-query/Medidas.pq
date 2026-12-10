let
    FonteTipada = #table(type table [_Vazio=Int64.Type], {}),
    TiposFinais = Table.TransformColumnTypes(
        FonteTipada,
        {
            {"_Vazio", Int64.Type}
        },
        "pt-BR"
    )
in
    TiposFinais
