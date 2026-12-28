
-- CRIAÇÃO DE PRIMARY KEY:
USE [DW_Historico_Acessos_Telecom];
GO

ALTER TABLE [dbo].[HIST_ACESSO_TELEC_BRASIL]
ADD CONSTRAINT [PK_HIST_ACESSO]
PRIMARY KEY
(
	[CD_HIST_ACESSO_TELEC_BRASIL],
	[ANO_HISTORICO]
);
GO


-- CRIAÇÃO DOS SEIS FILEGROUPS
USE [master];

ALTER DATABASE [DW_Historico_Acessos_Telecom]
ADD FILEGROUP [FG2000];
GO

ALTER DATABASE [DW_Historico_Acessos_Telecom]
ADD FILEGROUP [FG2001];
GO

ALTER DATABASE [DW_Historico_Acessos_Telecom]
ADD FILEGROUP [FG2002];
GO

ALTER DATABASE [DW_Historico_Acessos_Telecom]
ADD FILEGROUP [FG2003];
GO

ALTER DATABASE [DW_Historico_Acessos_Telecom]
ADD FILEGROUP [FG2004];
GO

ALTER DATABASE [DW_Historico_Acessos_Telecom]
ADD FILEGROUP [FG0019];
GO


--CRIAÇÃO DOS DATA FILES:
USE [master];
GO

ALTER DATABASE [DW_Historico_Acessos_Telecom]
ADD FILE
(
    NAME = N'VD2000',
    FILENAME = N'C:\MSSQL_Data\VD2000.NDF',
    SIZE = 5MB,
    FILEGROWTH = 5MB
)
TO FILEGROUP [FG2000];
GO

ALTER DATABASE [DW_Historico_Acessos_Telecom]
ADD FILE
(
    NAME = N'VD2001',
    FILENAME = N'C:\MSSQL_Data\VD2001.NDF',
    SIZE = 5MB,
    FILEGROWTH = 5MB
)
TO FILEGROUP [FG2001];
GO

ALTER DATABASE [DW_Historico_Acessos_Telecom]
ADD FILE
(
    NAME = N'VD2002',
    FILENAME = N'C:\MSSQL_Data\VD2002.NDF',
    SIZE = 5MB,
    FILEGROWTH = 5MB
)
TO FILEGROUP [FG2002];
GO

ALTER DATABASE [DW_Historico_Acessos_Telecom]
ADD FILE
(
    NAME = N'VD2003',
    FILENAME = N'C:\MSSQL_Data\VD2003.NDF',
    SIZE = 5MB,
    FILEGROWTH = 5MB
)
TO FILEGROUP [FG2003];
GO

ALTER DATABASE [DW_Historico_Acessos_Telecom]
ADD FILE
(
    NAME = N'VD2004',
    FILENAME = N'C:\MSSQL_Data\VD2004.NDF',
    SIZE = 5MB,
    FILEGROWTH = 5MB
)
TO FILEGROUP [FG2004];
GO

ALTER DATABASE [DW_Historico_Acessos_Telecom]
ADD FILE
(
    NAME = N'VD0019',
    FILENAME = N'C:\MSSQL_Data\VD0019.NDF',
    SIZE = 5MB,
    FILEGROWTH = 5MB
)
TO FILEGROUP [FG0019];
GO


--CRIAÇÃO DA PARTITION FUNCTION:
USE [DW_Historico_Acessos_Telecom];
GO

CREATE PARTITION FUNCTION [PF_HIST_ACESSO] (INT)
AS RANGE LEFT
FOR VALUES (2000, 2001, 2002, 2003, 2004);
GO

SELECT
    pf.name AS PartitionFunctionName,
    prv.value AS BoundaryValue
FROM sys.partition_functions AS pf
INNER JOIN sys.partition_range_values AS prv
    ON pf.function_id = prv.function_id
WHERE pf.name = N'PF_HIST_ACESSO';
GO


-- CRIAÇÃO DO PARTITION SHEME:
USE [DW_Historico_Acessos_Telecom];
GO

CREATE PARTITION SCHEME [SH_HIST_ACESSO]
AS PARTITION [PF_HIST_ACESSO]
TO
(
    [FG2000],
    [FG2001],
    [FG2002],
    [FG2003],
    [FG2004],
    [FG0019]
);
GO


-- CONSULTA PARTITION SHEME:
SELECT
    pf.name AS PartitionFunctionName,
    prv.value AS BoundaryValue,
    ps.name AS PartitionSchemeName
FROM sys.partition_functions AS pf
INNER JOIN sys.partition_range_values AS prv
    ON prv.function_id = pf.function_id
INNER JOIN sys.partition_schemes AS ps
    ON ps.function_id = pf.function_id
WHERE ps.name = N'SH_HIST_ACESSO';
GO


-- REMOÇÃO DA PRIMARY KEY ANTES DA RECRIAÇÃO:
USE [DW_Historico_Acessos_Telecom];
GO

ALTER TABLE [dbo].[HIST_ACESSO_TELEC_BRASIL]
DROP CONSTRAINT [PK_HIST_ACESSO];
GO

-- RECRIAÇÃO DA PRIMARY KEY NO SHEMA:
USE [DW_Historico_Acessos_Telecom];
GO

ALTER TABLE [dbo].[HIST_ACESSO_TELEC_BRASIL]
ADD CONSTRAINT [PK_HIST_ACESSO]
PRIMARY KEY CLUSTERED
(
    [CD_HIST_ACESSO_TELEC_BRASIL] ASC,
    [ANO_HISTORICO] ASC
)
ON [SH_HIST_ACESSO] ([ANO_HISTORICO]);
GO

-- CONSULTA DE PARTIÇÕES:
USE [DW_Historico_Acessos_Telecom];
GO

SELECT
    p.partition_number AS NumeroParticao,
    fg.name AS Filegroup,
    p.rows AS QuantidadeLinhas
FROM sys.partitions AS p
INNER JOIN sys.indexes AS i
    ON i.object_id = p.object_id
   AND i.index_id = p.index_id
INNER JOIN sys.destination_data_spaces AS dds
    ON dds.partition_scheme_id =
       (
           SELECT data_space_id
           FROM sys.partition_schemes
           WHERE name = N'SH_HIST_ACESSO'
       )
   AND dds.destination_id = p.partition_number
INNER JOIN sys.filegroups AS fg
    ON fg.data_space_id = dds.data_space_id
WHERE p.object_id =
      OBJECT_ID(N'dbo.HIST_ACESSO_TELEC_BRASIL')
  AND i.name = N'PK_HIST_ACESSO'
ORDER BY p.partition_number;
GO


--CONFERÊNCIA DA SOMA DAS PARTIÇÕES:
USE [DW_Historico_Acessos_Telecom];
GO

SELECT
    SUM(p.rows) AS TotalLinhasParticionadas
FROM sys.partitions AS p
INNER JOIN sys.indexes AS i
    ON i.object_id = p.object_id
   AND i.index_id = p.index_id
WHERE p.object_id =
      OBJECT_ID(N'dbo.HIST_ACESSO_TELEC_BRASIL')
  AND i.name = N'PK_HIST_ACESSO';
GO

-- CONFERÊNCIA DE DESTINO DO ÍNDICE:
SELECT
    i.name AS NomeIndice,
    i.type_desc AS TipoIndice,
    ds.name AS DataSpace,
    ps.name AS PartitionScheme,
    pf.name AS PartitionFunction
FROM sys.indexes AS i
INNER JOIN sys.data_spaces AS ds
    ON ds.data_space_id = i.data_space_id
LEFT JOIN sys.partition_schemes AS ps
    ON ps.data_space_id = ds.data_space_id
LEFT JOIN sys.partition_functions AS pf
    ON pf.function_id = ps.function_id
WHERE i.object_id =
      OBJECT_ID(N'dbo.HIST_ACESSO_TELEC_BRASIL')
  AND i.name = N'PK_HIST_ACESSO';
GO

-- CONFIRMAÇÃO DE DISTRIBUIÇÃO POR ANO:
SELECT
    ANO_HISTORICO,
    $PARTITION.PF_HIST_ACESSO(ANO_HISTORICO) AS NumeroParticao,
    COUNT(*) AS QuantidadeLinhas
FROM [dbo].[HIST_ACESSO_TELEC_BRASIL]
GROUP BY
    ANO_HISTORICO,
    $PARTITION.PF_HIST_ACESSO(ANO_HISTORICO)
ORDER BY
    ANO_HISTORICO;
GO


-- CONSULTA DE METADADOS EM sys.partitions:
USE [DW_Historico_Acessos_Telecom];
GO

SELECT
    p.partition_number AS NumeroParticao,
    fg.name AS Filegroup,
    p.rows AS QuantidadeLinhas
FROM sys.partitions AS p
INNER JOIN sys.indexes AS i
    ON i.object_id = p.object_id
   AND i.index_id = p.index_id
INNER JOIN sys.destination_data_spaces AS dds
    ON dds.partition_scheme_id =
       (
           SELECT data_space_id
           FROM sys.partition_schemes
           WHERE name = N'SH_HIST_ACESSO'
       )
   AND dds.destination_id = p.partition_number
INNER JOIN sys.filegroups AS fg
    ON fg.data_space_id = dds.data_space_id
WHERE p.object_id =
      OBJECT_ID(N'dbo.HIST_ACESSO_TELEC_BRASIL')
  AND i.name = N'PK_HIST_ACESSO'
ORDER BY p.partition_number;
GO