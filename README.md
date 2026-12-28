# Histórico de telecomunicações: ETL e tabela particionada

![SQL Server](https://img.shields.io/badge/SQL%20Server-2019%2B-CC2927?logo=microsoftsqlserver&logoColor=white)
![SSIS](https://img.shields.io/badge/ETL-SSIS-0078D4)
![T-SQL](https://img.shields.io/badge/T--SQL-Particionamento-1E293B)

Pacote **SSIS** que limpa e carrega a série histórica de acessos de telefonia, banda larga e TV por assinatura no Brasil, em uma tabela do **SQL Server** particionada por ano em seis filegroups.

Desenvolvido na graduação em Engenharia de Dados da faculdade **Infnet**.

![Evolução dos acessos por serviço](docs/evolucao_servicos.png)

| 228 | 111 | 6 | 5 |
|:---:|:---:|:---:|:---:|
| linhas no arquivo | linhas anuais carregadas | filegroups | serviços |

## Problema de negócio

Tabelas históricas só crescem. Guardar décadas em um único arquivo deixa a manutenção mais lenta e obriga a tratar dados antigos e recentes da mesma forma. O projeto resolve duas partes:

1. **Carga:** padronizar um CSV que mistura períodos anuais e mensais, com números em formato brasileiro.
2. **Armazenamento:** separar os anos em arquivos físicos diferentes, para poder fazer backup, mover ou arquivar cada faixa sozinha.

## Arquitetura

```mermaid
flowchart LR
    A[CSV<br/>228 linhas] --> B[Extrai o ano]
    B --> C{Data anual?}
    C -->|111 linhas| D[Converte números]
    C -->|117 linhas| X[Descartadas]
    D --> E[(Tabela particionada)]
    E --> F[até 2000]
    E --> G[2001, 2002,<br/>2003 e 2004]
    E --> H[após 2004]
```

**Por que 111 das 228 linhas?** De 1972 a 2004 o arquivo traz um valor por ano (`2004`). De 2005 a 2026, a data vem com mês (`01-2005`). O pacote aceita só datas de quatro dígitos, então carrega apenas o primeiro grupo.

## Como o particionamento funciona

| Etapa | O que faz |
|---|---|
| **Filegroups e arquivos** | Seis grupos, cada um com seu arquivo `.ndf` em disco |
| **Partition function** | Define os limites: 2000, 2001, 2002, 2003 e 2004 |
| **Partition scheme** | Liga cada faixa ao seu filegroup |
| **Chave primária** | Inclui o ano, porque o SQL Server exige a coluna de partição em índices únicos |

Com `RANGE LEFT`, cada limite pertence à faixa da esquerda: o ano 2000 fica junto com os anteriores, e 2001 começa a faixa seguinte. Uma consulta filtrada por ano lê só a partição daquele ano.

## Resultado

![Linhas em cada partição](docs/linhas_por_particao.png)

A consulta ao catálogo do SQL Server confirma a distribuição:

![Consulta a sys.partitions com as linhas de cada filegroup](docs/particoes_resultado.png)

O que a série completa do CSV mostra:

- O **celular** passou o telefone fixo em 2003 e chegou a 280,7 milhões de acessos em 2014. Em 2026, são 219,8 milhões.
- A **banda larga fixa** passou o telefone fixo em 2020 e chegou a 56,6 milhões em 2026.
- A **TV por assinatura** caiu para 7,1 milhões em 2026.

## Limitações

- O banco vai só até 2004: as 117 linhas de 2005 a 2026 ficam no CSV, e a última partição está vazia. O próximo passo é aceitar datas no formato `mm-aaaa` e usar os quatro últimos dígitos como ano.
- A distribuição é desigual: a primeira partição reúne 87 linhas. Com dados desse tamanho, o particionamento é demonstrativo e não traz ganho de velocidade.
- A conversão dos números (vírgula decimal e valores ausentes, gravados como `NULL`) foi corrigida depois da execução mostrada nas imagens. A regra foi conferida nas 111 linhas do CSV, mas o pacote ainda precisa ser executado de novo no SSIS.

## Estrutura do repositório

| Pasta | Conteúdo |
|---|---|
| `ssis/` | Projeto do Integration Services |
| `sql/` | Criação do banco, particionamento e validação |
| `data/` | Arquivo de origem |
| `docs/` | Imagens deste README e o script que gera os gráficos |

## Como executar

**Pré-requisitos:** SQL Server 2019 ou superior e Visual Studio com a extensão do Integration Services.

1. Execute `sql/01_criacao_banco_e_tabela.sql`.
2. Abra `ssis/ETL_Historico_Acessos_Telecom.sln`, ajuste o caminho do CSV na conexão do arquivo e execute o pacote. A tabela é limpa antes de cada carga, então ele pode ser repetido.
3. Crie a pasta `C:\MSSQL_Data` e execute `sql/02_particionamento_filegroups_por_ano.sql`.
4. Confira o resultado com `sql/03_consultas_validacao.sql`.

## Outros projetos

- [ETL de vendas com histórico de alterações (SSIS e SQL Server)](https://github.com/moraescodecase/ssis-etl-dw-vendas-stage-snapshot)
- [Data Warehouse e BI de vendas de ponta a ponta (SSIS, SSAS e SSRS)](https://github.com/moraescodecase/ETL_AdventureWorks_DW)
- [Análise de tráfego nos pedágios federais com Python (ANTT, 2025)](https://github.com/moraescodecase/analise-trafego-pedagio-2025-ANTT)

## Autor

João Paulo Moraes, [@moraescodecase](https://github.com/moraescodecase)
