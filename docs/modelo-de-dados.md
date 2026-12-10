# Modelo de dados

[← Voltar ao README](../README.md)

## Contratos

| Campo | Regra |
|---|---|
| Sala | Área atendida pelo contrato |
| Total de metros lineares | Meta do contrato |
| Data de início | Início da vigência |
| Duração em meses | Usada pra calcular o término automaticamente |

## Lançamentos

| Campo | Regra |
|---|---|
| Contrato | Contrato a que o lançamento pertence; a sala vem dele |
| Data da atividade | Obrigatória |
| Turno | 1, 2 ou 3 |
| Forno inicial e final | Trecho percorrido, números inteiros maiores que zero |
| Distância limpa (m) | Positiva, com vírgula e até três casas decimais |
| Material retirado (kg) | Positivo, mesmo formato |
| Ticket da balança | Opcional |
| Observações | Opcional |
| Anexos | Opcional |
| Responsável | Usuário que lançou |

## No Power BI

- **Meta, distância e saldo:** meta do contrato, metros lançados e o que falta.
- **Ritmo:** média por dia com limpeza e ritmo necessário até o prazo.
- **Material:** total em kg e t, acumulado e kg por metro.
- **Conferência:** fornos repetidos, registros sem contrato, sem peso e divergências de metros.

## Dados de exemplo

Em [`examples/dados_ficticios`](../examples/dados_ficticios) tem contratos e lançamentos inventados nesse formato.
