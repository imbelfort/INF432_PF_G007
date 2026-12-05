-- ============================================================================
-- 01_crear_bd_esquemas.sql
-- Proyecto: DW_IberiaGrid (IberiaGrid Operaciones S.A.)
-- Descripción: Crea la base de datos, los esquemas (control, bronce, plata, oro)
--              y las tablas de auditoría y control de calidad.
-- ============================================================================

IF DB_ID('DW_IberiaGrid') IS NULL
BEGIN
    CREATE DATABASE DW_IberiaGrid;
END
GO

USE DW_IberiaGrid;
GO

-- Creación de esquemas por capa
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'control') EXEC('CREATE SCHEMA control');
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'bronce')  EXEC('CREATE SCHEMA bronce');
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'plata')   EXEC('CREATE SCHEMA plata');
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'oro')     EXEC('CREATE SCHEMA oro');
GO

-- ============================================================================
-- Tablas del esquema [control]
-- ============================================================================

IF OBJECT_ID('control.bitacora_etl', 'U') IS NULL
BEGIN
    CREATE TABLE control.bitacora_etl (
        id_ejecucion      INT IDENTITY(1,1) PRIMARY KEY,
        capa              VARCHAR(20)   NOT NULL, -- 'Bronce', 'Plata', 'Oro', 'Mineria'
        procedimiento     VARCHAR(120)  NOT NULL,
        fecha_inicio      DATETIME2(3)  NOT NULL DEFAULT SYSDATETIME(),
        fecha_fin         DATETIME2(3)  NULL,
        estado            VARCHAR(20)   NOT NULL, -- 'EN_PROCESO', 'EXITO', 'ERROR'
        filas_leidas      INT           NULL DEFAULT 0,
        filas_insertadas  INT           NULL DEFAULT 0,
        filas_actualizadas INT          NULL DEFAULT 0,
        filas_rechazadas  INT           NULL DEFAULT 0,
        mensaje_error     NVARCHAR(MAX) NULL
    );
END
GO

IF OBJECT_ID('control.filas_invalidas', 'U') IS NULL
BEGIN
    CREATE TABLE control.filas_invalidas (
        id_rechazo        INT IDENTITY(1,1) PRIMARY KEY,
        fecha_registro    DATETIME2(3)  NOT NULL DEFAULT SYSDATETIME(),
        tabla_origen      VARCHAR(100)  NOT NULL,
        motivo_rechazo    VARCHAR(250)  NOT NULL,
        clave_registro    VARCHAR(150)  NULL,
        contenido_crudo   NVARCHAR(MAX) NULL
    );
END
GO

IF COL_LENGTH('control.bitacora_etl', 'filas_deduplicadas') IS NULL
    ALTER TABLE control.bitacora_etl ADD filas_deduplicadas INT NOT NULL DEFAULT 0;
GO
