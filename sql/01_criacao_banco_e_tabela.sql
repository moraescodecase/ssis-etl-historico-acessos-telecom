IF DB_ID('DW_Historico_Acessos_Telecom') IS NULL
BEGIN
    CREATE DATABASE [DW_Historico_Acessos_Telecom];
END
GO

/*-------------------------------------------------------
-					CRIAÇÃO DE TABELAS				    -
---------------------------------------------------------*/

USE [DW_Historico_Acessos_Telecom]
GO

CREATE TABLE [DBO].[HIST_ACESSO_TELEC_BRASIL](

	[CD_HIST_ACESSO_TELEC_BRASIL] [INT] IDENTITY(1,1) NOT NULL,
	[NM_SERVIÇO] [VARCHAR](50) NULL,
	[NM_TIPO_ACESSO] [VARCHAR](50) NULL,
	[NU_ACESSOS] [INT] NULL,
	[VL_DENSIDADE_100_DOMICÍLIOS] [REAL] NULL,
	[VL_DENSIDADE_100_HABITANTES] [REAL] NULL,
    [VL_DENSIDADE_1000_HABITANTES] [REAL] NULL,
    [ANO_HISTORICO] [INT] NOT NULL

)
GO