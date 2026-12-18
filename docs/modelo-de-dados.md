# Modelo de dados

[← Voltar ao README](../README.md)

Três listas no SharePoint. O app também lê a base de funcionários, só pra completar nome e matrícula.

## lstContratos

| Campo | Regra |
|---|---|
| Sala | Área atendida. Trava depois do primeiro lançamento |
| MetrosContratados_m | Meta em metros lineares. Trava junto com a sala |
| DataInicio, PrazoMeses | Vigência |
| DataFim | Calculada pelo início e pela duração |
| QtdFornosSala | Vem da numeração da sala |
| StatusContrato | Em Andamento ou Concluído |

## lstLancamentos

Uma linha por trecho limpo.

| Campo | Regra |
|---|---|
| Contrato | Contrato do lançamento. A sala vem dele |
| DataAtividade | Dentro do período do contrato e nunca no futuro |
| Turno | 1, 2 ou 3 |
| Forno inicial e final | Dentro das faixas da sala |
| Fornos percorridos | Calculado pelo trecho |
| Metros realizados | Com vírgula, sem ponto de milhar |
| Material retirado (kg) | Mesmo formato |
| Ticket de pesagem, Observacoes, anexos | Opcionais |
| ResponsavelNome, ResponsavelMatricula, ResponsavelEmail | Quem lançou. Não muda quando outra pessoa corrige |
| Situacao | Ativo ou Estornado. O estornado não entra em conta nenhuma |
| Historico | Uma linha por ação: data, pessoa e o que fez |

## lstUsuariosApps

Lista única de usuários, a mesma dos outros apps: a pessoa é cadastrada uma vez só e o perfil vale pra todos.

| Coluna | Para que serve |
|---|---|
| `Title`, `Email`, `Matricula` | Quem é. O e-mail é o mesmo do login |
| `Perfil` | ADMIN, LANCADOR ou CONSULTA, igual em todos os apps |
| `Gerência` | Usada pelo app de estoque |
| `Salas` | Salas da pessoa (`0` = todas, ou `2;4`) |
| `Ativo` | Inativo perde a permissão |

Neste app, quem não está na lista ou está inativo só consulta. O lançador altera só o que ele mesmo lançou, e contrato e acesso ficam com o administrador.

## No Power BI

- **Lancamentos** e **Contratos Limpeza:** leitura das listas, com a conferência de cada registro.
- **ExecucaoFornos:** cada trecho aberto em uma linha por forno, pra contar forno limpo e repetido.
- **FornosContrato:** todos os fornos de cada contrato, com a posição no desenho.
- **Salas, FaixasSalas, Calendario e Turnos:** dimensões.

## Dados de exemplo

Em [`examples/dados_ficticios`](../examples/dados_ficticios) tem registros inventados no formato das três listas.
