let
    Hoje = Date.From(DateTimeZone.SwitchZone(DateTimeZone.FixedUtcNow(),-3)),
    Datas = List.RemoveNulls(Lancamentos[Data] & #"Contratos Limpeza"[DataInicio]),
    Inicio = List.Min(Datas & {Hoje}),
    Fim = List.Max(List.RemoveNulls(Lancamentos[Data]) & {Hoje}),
    Base = Table.FromColumns({List.Dates(Inicio,Duration.Days(Fim-Inicio)+1,#duration(1,0,0,0))},type table [Data=date]),
    Ano = Table.AddColumn(Base,"Ano",each Date.Year([Data]),Int64.Type),
    Mes = Table.AddColumn(Ano,"Mes",each Date.ToText([Data],"MMM/yyyy","pt-BR"),type text),
    Ordem = Table.AddColumn(Mes,"OrdemMes",each Date.Year([Data])*100+Date.Month([Data]),Int64.Type),
    Dia = Table.AddColumn(Ordem,"Dia",each if [Data]=Hoje then "Hoje" else Date.ToText([Data],"dd/MM/yyyy","pt-BR"),type text),
    DiaMes = Table.AddColumn(Dia,"DiaMes",each [Data],type date),
    MesData = Table.AddColumn(DiaMes,"MesData",each Date.StartOfMonth([Data]),type date),
    TiposFinais = Table.TransformColumnTypes(
        MesData,
        {
            {"Data", type date},
            {"Ano", Int64.Type},
            {"Mes", type text},
            {"OrdemMes", Int64.Type},
            {"Dia", type text},
            {"DiaMes", type date},
            {"MesData", type date}
        },
        "pt-BR"
    )
in
    TiposFinais
