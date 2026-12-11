# Gestão de Contratos de Serviço · Power Platform

Acompanhamento dos contratos de limpeza do lanternim (a abertura de ventilação no telhado dos galpões) de uma planta industrial. Substituí a planilha usada antes por um app em **Power Apps**, que roda dentro do relatório do **Power BI**, com os dados em listas do **SharePoint**.

> Versão de portfólio. Nomes, endereços e fontes de dados foram trocados ou removidos, e os dados de exemplo são fictícios. Nas imagens, a marca da empresa, a foto aérea da planta, as salas, os contratos e os nomes foram borrados.

**In English:** Tracking of roof vent cleaning contracts at an industrial plant. A Power Apps app embedded in the Power BI report replaced the old spreadsheet, and the report compares the required and the actual pace against each contract's target and deadline. Portfolio version: names, data sources and data were replaced or removed.

![Visão geral](assets/screenshots/01-visao-geral.png)


## O desafio técnico

O desafio foi transformar um contrato em indicador de gestão: a partir da meta em metros e do prazo, o BI calcula o ritmo necessário até o fim e compara com o ritmo real, com uma referência linear no gráfico de evolução. A sala é escolhida clicando no mapa da planta (Synoptic Panel), e medidas de conferência (trecho repetido, sem contrato, sem peso, divergência de metros) apontam erro de lançamento antes de ele virar número.

---

## O problema

A limpeza do lanternim é feita por contrato: uma meta em metros lineares por sala, com prazo. Os registros ficavam numa planilha, e isso deixava perguntas sem resposta fácil:

- quanto do contrato já foi limpo e quanto falta?
- no ritmo atual, dá pra terminar no prazo?
- quanto material está saindo por metro limpo?
- os lançamentos estão consistentes (trecho repetido, peso faltando, metros que não batem)?

## A solução

| Peça | Papel |
|---|---|
| **App (Power Apps)** | Cadastro de contratos e lançamento da limpeza por data, turno e trecho, com anexos |
| **SharePoint** | Listas de contratos e de lançamentos |
| **Power BI** | Visão geral do contrato, análise de ritmo e material e página com o app embutido |

## Como funciona na prática

1. O responsável cadastra o **contrato**: sala, total de metros lineares, data de início e duração em meses. O término é calculado sozinho.
2. A cada limpeza, alguém abre o contrato no app e faz um **novo lançamento**: data, turno, forno inicial e final do trecho, distância efetivamente limpa, material retirado (kg), número do ticket da balança, observações e anexos.
3. O app mostra o progresso do contrato na hora: metros concluídos, percentual e uma barra de progresso.
4. No **Power BI**:
   - **Visão geral:** seleção da sala direto num mapa da planta, metros contratados, distância no período, percentual concluído, saldo a limpar, lançamentos com detalhes e anexos.
   - **Análise:** média por dia com limpeza, ritmo necessário até o prazo, material no período, material por metro, evolução do contrato contra uma referência linear, distância por turno e por dia e material retirado por dia.
   - **Lançar limpeza:** o app embutido no relatório.

| Análise | Lançamento no app |
|---|---|
| ![Análise](assets/screenshots/02-analise.png) | ![Lançamento](assets/screenshots/03-lancamento.png) |

## Decisões técnicas

**1. Contrato como base de tudo.** Os lançamentos ficam ligados a um contrato, e a sala vem dele. Assim o progresso, o saldo e o prazo são sempre calculados contra a meta certa.

**2. Ritmo necessário até o prazo.** O BI divide o saldo em metros pelos dias que faltam até o fim do contrato. Comparando com a média real por dia de limpeza, fica claro se o ritmo atual atende ou não.

**3. Referência linear no gráfico de evolução.** A linha tracejada distribui a meta de forma uniforme ao longo do prazo. Não é previsão de entrega; serve pra ver se o acumulado está adiantado ou atrasado em relação a um avanço constante.

**4. Material por metro.** Com o peso do ticket da balança e a distância limpa, o BI calcula kg por metro. Isso ajuda a identificar trechos mais sujos e a conferir os lançamentos.

**5. Conferência dos lançamentos.** O modelo tem medidas de controle: fornos repetidos, registros sem contrato, registros sem peso e divergências de metros. A ideia é achar erro de lançamento antes de ele virar número no relatório.

**6. Validação no app.** Os campos numéricos aceitam só positivos, com vírgula e até três casas decimais, sem ponto de milhar. O número do forno tem que ser inteiro. Se o usuário sair com alterações não salvas, o app pergunta antes.

**7. Seleção da sala no mapa.** Na visão geral, a sala é escolhida clicando no mapa da planta (visual Synoptic Panel), e o resto da página filtra junto.

## Tecnologias

| Ferramenta | Como usei |
|---|---|
| **Power Apps** (canvas) | Contratos e lançamentos com formulários, anexos, validação com `IsMatch`, aviso de descarte |
| **SharePoint Online** | Listas de contratos e lançamentos, com anexos |
| **Power BI** | 3 páginas, cerca de 50 medidas DAX (meta, saldo, ritmo, referência linear, material e conferência), Synoptic Panel e visual do Power Apps |

## Limitações conhecidas

- Os indicadores do BI só mudam na próxima atualização dos dados. O app mostra o progresso na hora, mas o relatório não.
- O mapa da visão geral depende de uma imagem da planta com as áreas desenhadas no Synoptic Panel. Se o layout mudar, é preciso redesenhar as áreas.
- O ritmo necessário só aparece quando um único contrato está selecionado.

## Estrutura do repositório

```
├── README.md
├── src/                      código anonimizado (veja src/README.md)
│   ├── powerapps/            telas do app em Power Fx (.pa.yaml)
│   └── powerbi/              medidas e colunas DAX e consultas Power Query
├── assets/screenshots/       telas do BI e do app (borradas)
├── docs/
│   └── modelo-de-dados.md    contratos, lançamentos e regras
└── examples/
    └── dados_ficticios/      CSVs fictícios no formato das listas
```

Os arquivos originais (o app exportado e o arquivo do Power BI) não estão aqui, porque pertencem à empresa. O código em `src/` foi tirado deles, com conexões, endereços, e-mails e nomes trocados por valores genéricos.

## Autor

**Miguel Santos.** Estudante de Química Industrial e estagiário de Engenharia de Processos na indústria. Trabalho entre processo e dados, com Power Platform, Power BI e SQL.

Transformei a planilha de limpeza no app e no BI: modelo de contratos e lançamentos, validações, indicadores de ritmo e material e conferência dos registros.

[LinkedIn](https://www.linkedin.com/in/miguellsantos) · [GitHub](https://github.com/miguelluan5210)
