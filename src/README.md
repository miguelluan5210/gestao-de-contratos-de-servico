# src/ — código anonimizado

Aqui está o código do projeto, tirado direto dos arquivos que uso no trabalho. Troquei por valores genéricos tudo que identifica a empresa: endereços do SharePoint, servidores, bancos, nomes de tabelas, listas e views, e-mails, IDs de listas e conexões, códigos de sala, numeração dos fornos e nomes de fornecedores. A lógica está igual à original.

## Por onde começar

- `powerbi/medidas.dax`: `Ritmo_m_dia`, `Ritmo_necessario_m_dia` e `Prazo_situacao`, que dizem se o contrato fecha no prazo
- `powerbi/medidas.dax`: `Kg_por_metro` e `Divergencias_metros`, a conferência dos lançamentos
- `powerapps/MainScreen1.pa.yaml`: o lançamento do trecho limpo, com a validação dos fornos por sala

## powerapps/

Telas do app em Power Fx (.pa.yaml).

- `App.pa.yaml`: configuração geral e faixas de fornos por sala
- `MainScreen1.pa.yaml`: lançamento da limpeza
- `scrContratos.pa.yaml`: lista de contratos
- `scrNovoContrato.pa.yaml`: cadastro de contrato

## powerbi/

Medidas e colunas DAX e consultas Power Query.

- `medidas.dax`: todas as medidas, separadas por tabela
- `power-query/`: uma consulta por tabela do modelo, com as fontes e os tratamentos

O código não roda sozinho: depende das listas, do banco e das conexões da empresa, que não estão aqui.
