# Gestão de Contratos de Serviço · Power Platform

Acompanhamento dos contratos de limpeza do lanternim (a abertura de ventilação no telhado dos galpões) de uma planta industrial: um app em **Power Apps** pra lançar o que foi limpo e um **Power BI** pra ver se cada contrato fecha no prazo, com os dados em listas do **SharePoint**.

> Versão de portfólio. Nomes, endereços, salas, numeração dos fornos e fontes de dados foram trocados ou removidos, e os dados de exemplo são fictícios. Nas imagens, a marca da empresa, as salas, os números dos contratos e dos fornos e os nomes foram borrados.

**In English:** Tracking of roof vent cleaning contracts at an industrial plant. A Power Apps app records each cleaned stretch with very little typing, and a Power BI report compares the actual and the required pace against each contract's target and deadline. Portfolio version: names, data sources and data were replaced or removed.

![Visão geral do BI](assets/screenshots/01-bi-visao-geral.png)

## O desafio técnico

O desafio foi transformar um contrato em indicador de gestão: a partir da meta em metros e do prazo, o app e o BI calculam onde o contrato devia estar hoje, quanto ele anda por dia e quanto precisa andar pra terminar. Os dois usam a mesma conta, então o número é o mesmo nos dois lados. O outro lado foi o uso: quem lança está na operação, então o app já abre sabendo o contrato, o turno e o próximo forno.

---

## Sumário

- [O problema](#o-problema)
- [A solução](#a-solução)
- [Como funciona na prática](#como-funciona-na-prática)
- [Arquitetura](#arquitetura)
- [Decisões técnicas](#decisões-técnicas)
- [Tecnologias](#tecnologias)
- [Limitações conhecidas](#limitações-conhecidas)
- [Estrutura do repositório](#estrutura-do-repositório)

## O problema

A limpeza do lanternim é feita por contrato: uma meta em metros lineares por sala, com prazo. Os registros ficavam numa planilha, e isso deixava perguntas sem resposta fácil:

- quanto do contrato já foi limpo e quanto falta?
- no ritmo atual, dá pra terminar no prazo?
- quais fornos já foram limpos e quais faltam?
- os lançamentos estão completos e batem com o contrato?

## A solução

| Peça | Papel |
|---|---|
| **App (Power Apps)** | Só operação: lançar, corrigir e estornar a limpeza, e cuidar dos contratos e dos acessos |
| **SharePoint** | Uma lista de contratos, uma de lançamentos (com anexos) e a lista única de usuários, a mesma dos outros apps |
| **BI (Power BI)** | Só consulta: onde atuar hoje, evolução, fornos e lançamentos |

## Como funciona na prática

1. O usuário entra pelo e-mail corporativo. Todo mundo consulta, quem lança mexe só no que lançou, e só o administrador cuida de contrato e acesso.
2. No **Início**, vê os contratos abaixo do ritmo, o que foi limpo no dia e no mês e o que precisa de conferência. Cada contrato mostra a barra de progresso com a marca de onde devia estar hoje.
3. Em **Lançar**, contrato, data, turno e forno inicial já vêm preenchidos. Falta o forno final, os metros e o peso. Ticket, foto e observação são opcionais, e dá pra salvar e já lançar outro.
4. Antes de salvar, o app mostra o efeito no contrato, de quantos metros pra quantos, e avisa se o trecho já teve limpeza.
5. Em **Lançamentos**, busca por forno, ticket, data ou nome, corrige ou estorna. O histórico mostra quem mudou o quê.
6. No **Power BI**, a gestão vê as salas coloridas pela situação do contrato, o ritmo de cada um, o acumulado contra o esperado e um quadrado por forno, mostrando o que falta.

![Início do app](assets/screenshots/02-app-inicio.png)

No celular, as mesmas telas viram uma coluna só, com o menu no rodapé:

| Início no celular | Lançar no celular |
|---|---|
| ![Início no celular](assets/screenshots/05-app-celular-inicio.png) | ![Lançar no celular](assets/screenshots/06-app-celular-lancar.png) |

No BI, um quadrado por forno mostra o que já foi limpo, e a evolução compara o acumulado com o esperado:

![Fornos no BI](assets/screenshots/03-bi-fornos.png)

![Evolução no BI](assets/screenshots/04-bi-evolucao.png)

## Arquitetura

```mermaid
flowchart LR
    U([Operação]) --> APP[Power Apps<br/>5 telas]
    APP <-->|formulário com anexo · leitura do que mudou| L[(lstLancamentos)]
    APP <-->|contratos| C[(lstContratos)]
    APP <-->|perfil| A[(lstUsuariosApps)]
    F[(BaseFuncionarios)] -->|nome e matrícula| APP
    L --> PQ[Power Query<br/>vínculo, fornos e conferência]
    C --> PQ
    PQ --> BI[Power BI<br/>4 páginas]
    G([Gestão]) --> BI
    BI -->|link| APP
```

## Decisões técnicas

**1. Contrato como base de tudo.** Os lançamentos ficam ligados a um contrato, e a sala vem dele. Assim o progresso, o saldo e o prazo são sempre calculados contra a meta certa. Depois do primeiro lançamento, a sala e a metragem do contrato travam.

**2. Onde devia estar hoje.** A meta é dividida por igual entre o início e o fim do contrato. Comparando com o que foi limpo, sai a situação: no ritmo, abaixo do ritmo ou prazo vencido. Não é previsão de entrega, serve pra ver se está adiantado ou atrasado em relação a um avanço constante.

**3. Menos digitação.** O forno inicial sugerido segue o sentido do último lançamento e pula pra próxima faixa quando a numeração da sala acaba. O turno vem da hora, e o contrato é o último que a pessoa usou.

**4. Registro e foto no mesmo envio.** O lançamento é gravado por um formulário com os campos escondidos e o cartão de anexos visível. A pessoa toca em salvar uma vez só, e o app não precisa controlar dois envios.

**5. Carga em fatias por data.** O app lê os lançamentos em cinco períodos ao mesmo tempo, cada um dentro do limite de 2.000 linhas, com o filtro feito pelo SharePoint. As datas de corte ficam em variáveis globais, porque dentro de um `With` o filtro deixa de ser delegado.

**6. Sincronização só do que mudou.** Um timer de 15 s lê os registros modificados desde a última leitura. Na tela de lançamento ele traz dado novo sem mexer no que já foi digitado, e para quando tem foto anexada.

**7. Nada é apagado.** Excluir virou estornar: o registro sai das contas do app e do BI, mas continua na lista e dá pra desfazer. Cada ação entra no histórico do próprio lançamento, com data e pessoa.

**8. Conferência dos lançamentos.** A mesma regra no app e no BI aponta lançamento sem contrato, sem peso, com data fora do contrato ou com forno de outra sala. O painel lateral do BI mostra quantos tem pra conferir.

**9. Desenhos feitos por medida.** O quadro de ritmo, o mapa de fornos e os nomes em cima da planta são SVG montado em DAX e mostrado no visual de imagem. Com isso dá pra ter um quadrado por forno, centenas numa página, sem visual de terceiros. A sala é escolhida clicando no mapa (Synoptic Panel), com a cor vindo da situação do contrato.

## Tecnologias

| Ferramenta | Como usei |
|---|---|
| **Power Apps** (canvas) | 5 telas responsivas, fórmulas nomeadas, formulário com anexos, carga em paralelo e sincronização por registro modificado |
| **SharePoint Online** | Listas de contratos, lançamentos com anexos e lista única de usuários |
| **Power Query** | Leitura das listas, vínculo com o contrato, abertura de cada trecho em fornos e regras de conferência |
| **Power BI** | 4 páginas, medidas DAX de ritmo, saldo e material, SVG por medida, Synoptic Panel e layout de celular |

## Limitações conhecidas

- O BI só muda na próxima atualização dos dados. O app mostra o progresso na hora, mas o relatório não.
- O perfil no app organiza telas e botões. A segurança de verdade é a permissão da lista no SharePoint.
- O mapa da visão geral depende de uma imagem da planta com as áreas desenhadas no Synoptic Panel. Se o layout mudar, é preciso redesenhar as áreas.
- As faixas de fornos ficam no código do app e do BI, porque a numeração é fixa. Se mudar, precisa alterar nos dois.

## Estrutura do repositório

```
├── README.md
├── src/                      código anonimizado (veja src/README.md)
│   ├── powerapps/            telas do app em Power Fx (.pa.yaml)
│   └── powerbi/              medidas DAX e consultas Power Query
├── assets/screenshots/       telas do app e do BI (borradas)
├── docs/
│   └── modelo-de-dados.md    listas, colunas e modelo do BI
└── examples/
    └── dados_ficticios/      CSVs fictícios no formato das listas
```

Os arquivos originais (o app exportado e o arquivo do Power BI) não estão aqui, porque pertencem à empresa. O código em `src/` foi tirado deles, com conexões, endereços, e-mails e nomes trocados por valores genéricos.

## Autor

**Miguel Santos.** Estudante de Química Industrial e estagiário de Engenharia de Processos na indústria. Trabalho entre processo e dados, com Power Platform, Power BI e SQL.

Transformei a planilha de limpeza no app e no BI: modelo de contratos e lançamentos, validações, permissões, sincronização e indicadores de ritmo e material.

[LinkedIn](https://www.linkedin.com/in/miguellsantos) · [GitHub](https://github.com/miguelluan5210)
