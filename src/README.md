# src/ — código anonimizado

Aqui está o código do projeto, tirado direto dos arquivos que uso no trabalho. Troquei por valores genéricos tudo que identifica a empresa: endereços do SharePoint, servidores, bancos, nomes de tabelas, listas e views, e-mails, IDs de listas e conexões, códigos de sala, numeração dos fornos e nomes de fornecedores. A lógica está igual à original.

## Por onde começar

- `powerapps/App.pa.yaml`: `nfContratos`, a conta de cada contrato (onde devia estar hoje, ritmo e próximo forno), e `nfMexe`, quem pode alterar o quê
- `powerapps/scrLancar.pa.yaml`: o lançamento, com validação, efeito no contrato e registro e foto no mesmo envio
- `powerapps/scrInicio.pa.yaml`: a carga em fatias por data e o timer que busca só o que mudou
- `powerbi/medidas.dax`: `Codigo_situacao`, `Ritmo_medio` e `Ritmo_pra_terminar`, que dizem se o contrato fecha no prazo, e `Quadro_fornos`, o desenho com um quadrado por forno
- `powerbi/power-query/Lancamentos.pq`: o vínculo com o contrato e a coluna `Conferir`

## powerapps/

Telas do app em Power Fx (.pa.yaml).

- `App.pa.yaml`: paleta, salas e fornos, permissões, contratos com a conta pronta e listas filtradas
- `scrInicio.pa.yaml`: carregamento, cards, contratos em andamento e últimos lançamentos
- `scrLancar.pa.yaml`: novo lançamento e correção
- `scrLancamentos.pa.yaml`: lista com filtros e busca, detalhe, histórico e estorno
- `scrContratos.pa.yaml`: contratos, cadastro e conclusão
- `scrCadastros.pa.yaml`: usuários e perfis

## powerbi/

Medidas DAX e consultas Power Query.

- `medidas.dax`: todas as medidas
- `power-query/Lancamentos.pq` e `Contratos_Limpeza.pq`: leitura das listas, tratamento e conferência
- `power-query/ExecucaoFornos.pq` e `FornosContrato.pq`: cada trecho aberto em fornos e os fornos de cada contrato
- `power-query/Anexos.pq`: link da foto ou do comprovante
- `power-query/Salas.pq`, `FaixasSalas.pq`, `Calendario.pq` e `Turnos.pq`: dimensões

O código não roda sozinho: depende das listas, do banco e das conexões da empresa, que não estão aqui.
